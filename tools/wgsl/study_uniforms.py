#!/usr/bin/env python3
"""Read the extra uniforms a study's own WebGL preview host supplies.

Every standalone study ships ``<collection>/<stem>.html`` next to its ``lib``
and ``wgsl`` folders. That page is the authority for camera, light, exposure,
seed and family extras. This module parses its literal uniform calls, e.g.::

    gl.uniform3f(gl.getUniformLocation(program, 'uCamPos'), 0, 0.18, 2.55);
    gl.uniform1i(gl.getUniformLocation(program, 'uLightMask'), 7);

Only calls whose location expression is exactly ``gl.getUniformLocation(program,
'<name>')`` and whose arguments are numeric literals are accepted. Calls that
use another program, a named constant, or a computed expression are skipped:
the reader never fabricates a value for a name it could not parse.

``load_extras(collection, stem)`` returns ``{name: float | int | [numbers]}``
with the study's own uniform names (``uCamPos``, ``uLightMask``, ...). A missing
HTML file, or a name the page does not set, is absent from the dict. There are
no third-party dependencies.
"""

from __future__ import annotations

import re
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[2]

_NUMBER = re.compile(r"[+-]?(?:\d+\.\d*|\.\d+|\d+)(?:[eE][+-]?\d+)?")

_CALL = re.compile(
    r"gl\.uniform([1-4])([fi])\s*\(\s*"
    r"gl\.getUniformLocation\s*\(\s*program\s*,\s*"
    r"(['\"])(\w+)\3\s*\)\s*,([^;]*?)\)",
    re.S,
)

_IGNORED = re.compile(r"[\s,]*\Z")


def parse_uniforms(html: str) -> dict:
    """Parse literal uniform calls from one HTML preview page."""
    extras = {}
    for match in _CALL.finditer(html):
        count = int(match.group(1))
        kind = match.group(2)
        name = match.group(4)
        raw = match.group(5)

        numbers = _NUMBER.findall(raw)
        if len(numbers) != count:
            continue
        if not _IGNORED.match(_NUMBER.sub("", raw)):
            continue
        if kind == "i":
            try:
                values = [int(round(float(token))) for token in numbers]
            except ValueError:
                continue
        else:
            values = [float(token) for token in numbers]
        extras[name] = values[0] if count == 1 else values
    return extras


def html_path(collection: str, stem: str, root=None) -> Path:
    base = Path(root) if root is not None else REPO_ROOT
    return base / collection / f"{stem}.html"


def load_extras(collection: str, stem: str, root=None) -> dict:
    """Return the literal uniforms ``<collection>/<stem>.html`` sets.

    Returns ``{}`` when the study has no HTML preview.
    """
    path = html_path(collection, stem, root)
    if not path.is_file():
        return {}
    return parse_uniforms(path.read_text(encoding="utf-8"))


def load_for_source(source_path, root=None) -> dict:
    """Load extras for a ``<collection>/{lib,wgsl}/<stem>.{glsl,wgsl}`` path."""
    path = Path(source_path).resolve()
    collection = path.parent.parent.name
    return load_extras(collection, path.stem, root=root)


if __name__ == "__main__":
    import argparse
    import json

    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("source", help="<collection>/{lib,wgsl}/<stem>.{glsl,wgsl}")
    args = ap.parse_args()
    print(json.dumps(load_for_source(args.source), indent=2, sort_keys=True))
