#!/usr/bin/env python3
"""Validate WGSL files with the real naga compiler through wgpu-py.

Usage:
    python3 tools/wgsl/validate.py <file.wgsl> [more.wgsl ...]

Prints PASS/FAIL per file (and the full naga message for failures), exits 1 if
any file failed. One wgpu device is created for the process and reused.

Note on error scopes: wgpu-py 0.33.0 hides GPUDevice.push_error_scope /
pop_error_scope_sync (see its codegen_report.md), so we use them when the
installed build exposes them and otherwise rely on the GPUValidationError that
create_shader_module raises. Both paths go through naga.
"""

from __future__ import annotations

import argparse
import os
import sys

import wgpu

_DEVICE = None


def request_device():
    """Create a brand-new device (not cached).

    batch.py uses one of these per study: reusing a single device across many
    studies leaked GPU state between them on V3D and produced wrong per-mode
    verdicts (identical luma in every mode, non-neutral grayscale on shaders
    that are actually fine). A fresh device per study isolates them.
    """
    adapter = wgpu.gpu.request_adapter_sync(power_preference="high-performance")
    return adapter.request_device_sync()


def get_device():
    """Create/reuse one device for the whole process."""
    global _DEVICE
    if _DEVICE is None:
        _DEVICE = request_device()
    return _DEVICE


def _pop_error_scope(device):
    pop = getattr(device, "pop_error_scope_sync", None)
    if pop is None:
        pop = getattr(device, "pop_error_scope", None)
    return pop() if pop is not None else None


def validate_source(wgsl: str, device=None):
    """Return (ok: bool, message: str) for a WGSL source string."""
    device = device or get_device()
    push = getattr(device, "push_error_scope", None)
    pop = getattr(device, "pop_error_scope_sync", None) or getattr(
        device, "pop_error_scope", None
    )

    if push is not None and pop is not None:
        device.push_error_scope(wgpu.ErrorFilter.validation)
        try:
            device.create_shader_module(code=wgsl)
        except Exception as exc:  # pragma: no cover - depends on build
            try:
                _pop_error_scope(device)
            except Exception:
                pass
            return False, str(exc)
        err = _pop_error_scope(device)
        if err is not None:
            return False, str(err)
        return True, ""

    # Fallback for wgpu-py builds that hide the error-scope API: naga still
    # validates eagerly, and invalid modules raise GPUValidationError here.
    try:
        device.create_shader_module(code=wgsl)
        return True, ""
    except Exception as exc:
        return False, str(exc)


def validate_file(path: str, device=None):
    with open(path, "r", encoding="utf-8") as fh:
        return validate_source(fh.read(), device=device)


def main(argv):
    ap = argparse.ArgumentParser(
        prog="validate.py",
        description="Validate WGSL files with naga through wgpu-py.",
    )
    ap.add_argument("files", nargs="*", metavar="file.wgsl")
    args = ap.parse_args(argv[1:])
    paths = args.files
    if not paths:
        ap.print_usage(sys.stderr)
        return 2

    existing = [p for p in paths if os.path.isfile(p)]
    device = get_device() if existing else None
    failed = 0
    for path in paths:
        if not os.path.isfile(path):
            print(f"FAIL {path}: no such file")
            failed += 1
            continue
        ok, msg = validate_file(path, device=device)
        print(f"{'PASS' if ok else 'FAIL'} {path}")
        if not ok:
            failed += 1
            print(msg)
    print(f"-- {len(paths)} file(s), {failed} failed")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
