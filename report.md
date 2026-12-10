# WGSL port report: `animal`, `construction`, `ice`, `liquids`, `mechanical`, `minerals`, `optics`, `plants`, `print`, `textiles`, `wear` collections

Generated from the batch JSON by `tools/wgsl/make_report.py`.
The title, collection names, summary rows and study names all come from
the JSON records, so this report is not tied to one collection. Renders,
where present, were produced on this machine with the real naga compiler
and wgpu-py. SwiftShader Chromium renders used for the reference check are
a sanity check, not part of the pass/fail gate.

## Summary

| collection | studies found | ported | WGSL-valid | rendered | green (all 6 modes) |
| --- | ---: | ---: | ---: | ---: | ---: |
| `animal` | 13 | 13 | 13 | 13 | 13 |
| `construction` | 15 | 15 | 15 | 15 | 15 |
| `ice` | 11 | 11 | 11 | 11 | 11 |
| `liquids` | 15 | 15 | 15 | 15 | 15 |
| `mechanical` | 11 | 10 | 10 | 10 | 10 |
| `minerals` | 14 | 13 | 13 | 13 | 13 |
| `optics` | 11 | 11 | 11 | 11 | 11 |
| `plants` | 15 | 15 | 15 | 15 | 15 |
| `print` | 11 | 11 | 11 | 11 | 11 |
| `textiles` | 15 | 15 | 15 | 15 | 15 |
| `wear` | 16 | 16 | 16 | 16 | 16 |

`glslangValidator -S frag` passed on 147/147 original GLSL files, so every WGSL result below is compared against a valid GLSL baseline.

At least one study exceeded the default 60 s per-study budget, so its batch must use `--max-seconds 0` to keep all six modes.

## Per-study failures

| study | stage | exact message | likely cause |
| --- | --- | --- | --- |
| `mechanical/04_roller_chain_links` | port | no mechanical/wgsl/04_roller_chain_links.wgsl | not ported yet |
| `minerals/07_garnet_crystals_embedded_in_schist` | port | no minerals/wgsl/07_garnet_crystals_embedded_in_schist.wgsl | not ported yet |

## Per-study results

| study | GLSL | naga | modes | green | total ms | hero black % | hero clip % | hero mean luma | gray mismatch |
| --- | :---: | :---: | :---: | :---: | ---: | ---: | ---: | ---: | ---: |
| `animal/01_human_iris_fibres_responding_to_pupil_dilation` | ok | ok | 6/6 | yes | 4743.61 | 0.0 | 0.0008 | 0.560919 | 0 |
| `animal/02_compound_eye_facets` | ok | ok | 6/6 | yes | 3545.78 | 0.0 | 0.5854 | 0.276229 | 0 |
| `animal/03_gecko_toe_pad_lamellae` | ok | ok | 6/6 | yes | 56999.19 | 0.0 | 1.2981 | 0.32804 | 0 |
| `animal/04_ridged_butterfly_wing_scales` | ok | ok | 6/6 | yes | 135309.59 | 0.0 | 1.0704 | 0.223708 | 0 |
| `animal/05_radial_limpet_shell_ribs` | ok | ok | 6/6 | yes | 30128.63 | 0.0 | 0.0838 | 0.331939 | 0 |
| `animal/06_chambered_nautilus_spiral` | ok | ok | 6/6 | yes | 12683.07 | 0.0 | 2.8519 | 0.361468 | 0 |
| `animal/07_hinged_bivalve_shell_with_growth_lines` | ok | ok | 6/6 | yes | 26449.42 | 0.0 | 4.4567 | 0.496284 | 0 |
| `animal/08_sea_urchin_spine_sockets` | ok | ok | 6/6 | yes | 23190.73 | 0.0 | 1.3687 | 0.430729 | 0 |
| `animal/09_beetle_wing_cases_opening_along_a_seam` | ok | ok | 6/6 | yes | 80789.09 | 0.0015 | 0.6927 | 0.340257 | 0 |
| `animal/10_suction_cup_with_a_deformable_sealing_rim` | ok | ok | 6/6 | yes | 130146.51 | 0.0 | 7.7779 | 0.376043 | 0 |
| `animal/11_jointed_insect_antenna` | ok | ok | 6/6 | yes | 208473.57 | 10.4 | 0.0 | 0.398514 | 0 |
| `animal/12_snake_scales` | ok | ok | 6/6 | yes | 76707.71 | 0.0 | 0.1031 | 0.309247 | 0 |
| `animal/13_fish_scales` | ok | ok | 6/6 | yes | 4819.78 | 0.0 | 0.2454 | 0.484037 | 0 |
| `construction/01_dovetail_joint` | ok | ok | 6/6 | yes | 8974.69 | 0.0 | 0.0 | 0.465827 | 0 |
| `construction/02_mortise_and_tenon` | ok | ok | 6/6 | yes | 6520.76 | 0.0 | 0.0 | 0.425444 | 0 |
| `construction/03_scarf_joint` | ok | ok | 6/6 | yes | 10279.66 | 0.0 | 0.0 | 0.393803 | 0 |
| `construction/04_tongue_and_groove_boards` | ok | ok | 6/6 | yes | 13067.07 | 0.0 | 0.0 | 0.424925 | 0 |
| `construction/05_exposed_plywood_plies` | ok | ok | 6/6 | yes | 3070.74 | 0.0 | 0.0 | 0.434678 | 0 |
| `construction/06_lapped_corrugated_sheet` | ok | ok | 6/6 | yes | 7220.51 | 0.0 | 0.001 | 0.359763 | 0 |
| `construction/07_standing_seam_metal_fold` | ok | ok | 6/6 | yes | 9358.77 | 0.0 | 0.0 | 0.334544 | 0 |
| `construction/08_flemish_brick_bond` | ok | ok | 6/6 | yes | 12675.06 | 0.0 | 0.0 | 0.412204 | 0 |
| `construction/09_wedge_shaped_arch_stones` | ok | ok | 6/6 | yes | 5964.05 | 0.0 | 0.0 | 0.391101 | 0 |
| `construction/10_overlapping_slate_shingles` | ok | ok | 6/6 | yes | 7892.08 | 0.0008 | 0.0 | 0.302993 | 0 |
| `construction/11_lead_strips_joining_stained_glass` | ok | ok | 6/6 | yes | 4486.6 | 0.0 | 0.0187 | 0.485357 | 0 |
| `construction/12_dry_stone_wall` | ok | ok | 6/6 | yes | 6256.6 | 0.0 | 0.0 | 0.423387 | 0 |
| `construction/13_clay_roof_tiles` | ok | ok | 6/6 | yes | 5254.08 | 0.0 | 0.0 | 0.311546 | 0 |
| `construction/14_cobblestones` | ok | ok | 6/6 | yes | 4357.44 | 0.0 | 0.0 | 0.29513 | 0 |
| `construction/15_glass_curtain_wall` | ok | ok | 6/6 | yes | 4001.84 | 0.0 | 0.0 | 0.367885 | 0 |
| `ice/01_ribbed_icicle_growth` | ok | ok | 6/6 | yes | 6156.76 | 0.0 | 0.8085 | 0.479186 | 0 |
| `ice/02_windward_rime_accretion` | ok | ok | 6/6 | yes | 7142.12 | 0.0 | 0.0 | 0.572755 | 0 |
| `ice/03_clear_glaze_around_a_wire` | ok | ok | 6/6 | yes | 2790.53 | 0.0 | 0.2223 | 0.444086 | 0 |
| `ice/04_needle_ice_lifting_soil` | ok | ok | 6/6 | yes | 18831.74 | 0.0 | 0.0008 | 0.290363 | 0 |
| `ice/05_buried_ice_lenses` | ok | ok | 6/6 | yes | 8512.2 | 0.0 | 0.0006 | 0.265755 | 0 |
| `ice/06_pancake_ice_with_raised_rims` | ok | ok | 6/6 | yes | 5886.1 | 0.0 | 0.0144 | 0.511261 | 0 |
| `ice/07_snowmelt_sun_cups` | ok | ok | 6/6 | yes | 12868.16 | 0.0 | 5.8781 | 0.788988 | 0 |
| `ice/08_penitente_spikes` | ok | ok | 6/6 | yes | 16621.69 | 0.0 | 1.3237 | 0.663412 | 0 |
| `ice/09_refrozen_granular_crust` | ok | ok | 6/6 | yes | 69672.98 | 0.0 | 1.7604 | 0.755346 | 0 |
| `ice/10_compressed_footprint_with_displaced_snow` | ok | ok | 6/6 | yes | 38932.62 | 0.0 | 21.7812 | 0.869327 | 0 |
| `ice/11_meltwater_channels_incised_into_ice` | ok | ok | 6/6 | yes | 18987.87 | 0.0 | 0.0006 | 0.724765 | 0 |
| `liquids/01_impact_splash_crown` | ok | ok | 6/6 | yes | 29129.93 | 0.0 | 0.4615 | 0.324336 | 0 |
| `liquids/02_expanding_capillary_wave_packet` | ok | ok | 6/6 | yes | 6305.8 | 0.0 | 0.0 | 0.447921 | 0 |
| `liquids/03_coalescing_droplet_neck` | ok | ok | 6/6 | yes | 3692.4 | 0.0 | 0.011 | 0.430162 | 0 |
| `liquids/04_rivulet_splitting_around_an_obstacle` | ok | ok | 6/6 | yes | 8555.4 | 0.0 | 0.0265 | 0.422401 | 0 |
| `liquids/05_pinned_drop_slipping_down_a_surface` | ok | ok | 6/6 | yes | 4746.95 | 0.0 | 0.0971 | 0.242998 | 0 |
| `liquids/06_capillary_bridge_between_solids` | ok | ok | 6/6 | yes | 2540.9 | 0.0 | 0.7054 | 0.42682 | 0 |
| `liquids/07_kelvin_ship_wake_behind_a_moving_point` | ok | ok | 6/6 | yes | 6912.85 | 0.0 | 0.0 | 0.395098 | 0 |
| `liquids/08_shoreline_swash_and_retreat` | ok | ok | 6/6 | yes | 7294.48 | 0.0 | 0.0 | 0.514499 | 0 |
| `liquids/09_circular_hydraulic_jump` | ok | ok | 6/6 | yes | 13865.37 | 0.0 | 0.1533 | 0.540556 | 0 |
| `liquids/10_liquid_sheet_breaking_into_ligaments` | ok | ok | 6/6 | yes | 4758.45 | 0.0 | 0.0781 | 0.704075 | 0 |
| `liquids/11_draining_vortex_funnel` | ok | ok | 6/6 | yes | 5910.34 | 0.0 | 0.0029 | 0.513216 | 0 |
| `liquids/12_deep_water_swell` | ok | ok | 6/6 | yes | 3864.89 | 0.0 | 4.6777 | 0.462789 | 0 |
| `liquids/13_shore_break` | ok | ok | 6/6 | yes | 7628.11 | 0.0 | 0.816 | 0.653158 | 0 |
| `liquids/14_rain_rings_on_a_pond` | ok | ok | 6/6 | yes | 6491.2 | 0.0 | 0.0 | 0.291561 | 0 |
| `liquids/15_river_riffle_over_cobbles` | ok | ok | 6/6 | yes | 6102.3 | 0.0 | 1.3023 | 0.344998 | 0 |
| `mechanical/01_mating_screw_threads` | ok | ok | 6/6 | yes | 11125.28 | 0.0 | 0.0 | 0.299424 | 0 |
| `mechanical/02_involute_gear_pair` | ok | ok | 6/6 | yes | 19309.31 | 0.0 | 0.0 | 0.375689 | 0 |
| `mechanical/03_ratchet_and_pawl` | ok | ok | 6/6 | yes | 23966.56 | 0.0 | 0.0 | 0.476198 | 0 |
| `mechanical/04_roller_chain_links` | ok | FAIL | 0/6 | no | 63.2 | ? | ? | ? | ? |
| `mechanical/05_toothed_timing_belt` | ok | ok | 6/6 | yes | 13035.14 | 0.0 | 0.0 | 0.363724 | 0 |
| `mechanical/06_closed_end_compression_spring` | ok | ok | 6/6 | yes | 9400.09 | 0.0 | 0.0 | 0.390948 | 0 |
| `mechanical/07_caged_ball_bearing` | ok | ok | 6/6 | yes | 9674.45 | 0.0 | 0.0 | 0.373466 | 0 |
| `mechanical/08_universal_joint` | ok | ok | 6/6 | yes | 22265.89 | 0.0 | 0.0 | 0.37726 | 0 |
| `mechanical/09_telescoping_tube_with_collar` | ok | ok | 6/6 | yes | 9020.22 | 0.0 | 0.0 | 0.407724 | 0 |
| `mechanical/10_cam_and_follower` | ok | ok | 6/6 | yes | 35583.6 | 0.0 | 0.0 | 0.423545 | 0 |
| `mechanical/11_interleaved_hinge_knuckles` | ok | ok | 6/6 | yes | 14937.97 | 0.0 | 0.2425 | 0.310835 | 0 |
| `minerals/01_agate_slice_with_bands_growing_inward_from_a_cavity` | ok | ok | 6/6 | yes | 12987.14 | 0.0 | 0.0 | 0.323439 | 0 |
| `minerals/02_quartz_points_lining_a_geode` | ok | ok | 6/6 | yes | 14607.95 | 0.0 | 0.0019 | 0.250365 | 0 |
| `minerals/03_splitting_mica_sheets` | ok | ok | 6/6 | yes | 17535.87 | 0.0 | 0.0 | 0.282031 | 0 |
| `minerals/04_intergrown_pyrite_cubes` | ok | ok | 6/6 | yes | 12328.01 | 0.0 | 1.1213 | 0.273326 | 0 |
| `minerals/05_porous_travertine` | ok | ok | 6/6 | yes | 8445.82 | 0.0 | 0.0 | 0.384504 | 0 |
| `minerals/06_interlocking_granite_grains` | ok | ok | 6/6 | yes | 10235.53 | 0.0063 | 0.0 | 0.354993 | 0 |
| `minerals/07_garnet_crystals_embedded_in_schist` | ok | FAIL | 0/6 | no | 59.98 | ? | ? | ? | ? |
| `minerals/08_fossil_fragments_in_a_limestone_cut` | ok | ok | 6/6 | yes | 8097.03 | 0.0 | 0.0 | 0.278467 | 0 |
| `minerals/09_crossed_metal_bands_in_an_etched_meteorite` | ok | ok | 6/6 | yes | 11655.11 | 0.0 | 0.0 | 0.374155 | 0 |
| `minerals/10_branching_manganese_stains` | ok | ok | 6/6 | yes | 23055.21 | 0.0 | 0.0 | 0.510401 | 0 |
| `minerals/11_oriented_inclusions_producing_a_star_sapphire` | ok | ok | 6/6 | yes | 5926.97 | 0.0 | 0.0467 | 0.326469 | 0 |
| `minerals/12_quartz_cluster` | ok | ok | 6/6 | yes | 93622.63 | 0.0 | 0.0 | 0.40628 | 0 |
| `minerals/13_bismuth_hopper_crystal` | ok | ok | 6/6 | yes | 32103.47 | 0.0 | 0.0 | 0.343104 | 0 |
| `minerals/14_labradorite` | ok | ok | 6/6 | yes | 14382.95 | 0.0 | 0.0 | 0.337736 | 0 |
| `optics/01_fresnel_lens_grooves` | ok | ok | 6/6 | yes | 8272.72 | 0.0 | 0.0223 | 0.443622 | 0 |
| `optics/02_lenticular_view_selector_sheet` | ok | ok | 6/6 | yes | 7106.64 | 0.0 | 0.021 | 0.326502 | 0 |
| `optics/03_ruled_diffraction_grating` | ok | ok | 6/6 | yes | 3628.2 | 0.0 | 0.7494 | 0.223918 | 0 |
| `optics/04_corner_cube_retroreflector` | ok | ok | 6/6 | yes | 3152.62 | 0.0 | 1.679 | 0.275574 | 0 |
| `optics/05_frosted_transmissive_diffuser` | ok | ok | 6/6 | yes | 6790.77 | 0.0 | 0.0 | 0.41235 | 0 |
| `optics/06_stress_fringes_between_crossed_polarizers` | ok | ok | 6/6 | yes | 9714.1 | 0.0 | 0.0167 | 0.379972 | 0 |
| `optics/07_calcite_double_imaging` | ok | ok | 6/6 | yes | 5130.5 | 0.0 | 0.0 | 0.534745 | 0 |
| `optics/08_graded_index_rod_lens` | ok | ok | 6/6 | yes | 6461.65 | 0.0 | 0.0271 | 0.299471 | 0 |
| `optics/09_privacy_microlouver_film` | ok | ok | 6/6 | yes | 4282.45 | 0.0 | 0.0 | 0.493133 | 0 |
| `optics/10_cylindrical_anamorphic_lens` | ok | ok | 6/6 | yes | 4347.41 | 0.0 | 0.0 | 0.611051 | 0 |
| `optics/11_overlapping_blades_of_a_variable_iris` | ok | ok | 6/6 | yes | 12093.97 | 0.0 | 0.0008 | 0.429786 | 0 |
| `plants/01_bark_lenticels` | ok | ok | 6/6 | yes | 7418.66 | 0.0 | 0.0015 | 0.357531 | 0 |
| `plants/02_overlapping_bud_scales` | ok | ok | 6/6 | yes | 6452.91 | 0.0 | 0.11 | 0.321668 | 0 |
| `plants/03_pine_cone_opening_with_scale_angle` | ok | ok | 6/6 | yes | 23939.7 | 74.4 | 0.0 | 0.081681 | 0 |
| `plants/04_tendril_coiling_around_a_support` | ok | ok | 6/6 | yes | 38638.19 | 0.0 | 0.0 | 0.377854 | 0 |
| `plants/05_buttress_root_flare` | ok | ok | 6/6 | yes | 15987.24 | 0.0 | 0.0 | 0.275904 | 0 |
| `plants/06_hanging_aerial_roots` | ok | ok | 6/6 | yes | 28957.94 | 0.0 | 0.0 | 0.329792 | 0 |
| `plants/07_recurved_stem_prickles` | ok | ok | 6/6 | yes | 22455.96 | 0.0 | 0.0 | 0.392206 | 0 |
| `plants/08_winged_samara_seed` | ok | ok | 6/6 | yes | 2372.4 | 0.0 | 0.0 | 0.801993 | 0 |
| `plants/09_packed_pomegranate_arils` | ok | ok | 6/6 | yes | 3510.96 | 0.0 | 0.9183 | 0.195922 | 0 |
| `plants/10_seed_pod_splitting_along_a_seam` | ok | ok | 6/6 | yes | 3317.98 | 0.0 | 0.1592 | 0.267405 | 0 |
| `plants/11_sunflower_seed_head_packing` | ok | ok | 6/6 | yes | 4168.86 | 0.0 | 0.3381 | 0.256391 | 0 |
| `plants/12_birch_bark` | ok | ok | 6/6 | yes | 4129.03 | 0.0 | 0.0006 | 0.547389 | 0 |
| `plants/13_pine_bark_plates` | ok | ok | 6/6 | yes | 4740.65 | 0.0 | 0.0 | 0.294626 | 0 |
| `plants/14_rose_petals` | ok | ok | 6/6 | yes | 12766.37 | 0.0 | 0.0 | 0.208354 | 0 |
| `plants/15_strawberry` | ok | ok | 6/6 | yes | 2810.24 | 0.0 | 1.1235 | 0.233841 | 0 |
| `print/01_folded_paper_crease_with_sheet_thickness` | ok | ok | 6/6 | yes | 29036.77 | 0.0 | 0.0 | 0.483255 | 0 |
| `print/02_corrugated_cardboard_cutaway` | ok | ok | 6/6 | yes | 21270.6 | 0.0 | 0.0 | 0.396353 | 0 |
| `print/03_translucent_watermark` | ok | ok | 6/6 | yes | 4195.87 | 0.0 | 0.0 | 0.573359 | 0 |
| `print/04_letterpress_impression_with_ink_squeeze` | ok | ok | 6/6 | yes | 8610.28 | 0.0 | 0.0 | 0.718555 | 0 |
| `print/05_offset_halftone_rosette` | ok | ok | 6/6 | yes | 4654.61 | 0.0 | 0.0 | 0.807565 | 0 |
| `print/06_misregistered_colour_separations` | ok | ok | 6/6 | yes | 4421.11 | 0.0 | 0.0131 | 0.522456 | 0 |
| `print/07_watercolor_pigment_gathering_at_a_drying_edge` | ok | ok | 6/6 | yes | 4229.59 | 0.0 | 1.2594 | 0.64034 | 0 |
| `print/08_watercolor_backrun_bloom` | ok | ok | 6/6 | yes | 7138.01 | 0.0 | 0.0 | 0.257084 | 0 |
| `print/09_graphite_catching_on_paper_tooth` | ok | ok | 6/6 | yes | 4549.08 | 0.0 | 0.314 | 0.820899 | 0 |
| `print/10_dry_brush_bristle_skips` | ok | ok | 6/6 | yes | 4073.72 | 0.0 | 1.341 | 0.743502 | 0 |
| `print/11_combed_marbling_bands` | ok | ok | 6/6 | yes | 3269.45 | 0.0 | 0.0 | 0.269235 | 0 |
| `textiles/01_stockinette_knit_loops` | ok | ok | 6/6 | yes | 85492.27 | 0.0 | 0.0 | 0.307332 | 0 |
| `textiles/02_cable_knit_crossings` | ok | ok | 6/6 | yes | 91637.66 | 0.0 | 0.0185 | 0.44551 | 0 |
| `textiles/03_crochet_chain` | ok | ok | 6/6 | yes | 31908.23 | 0.0 | 0.0 | 0.544523 | 0 |
| `textiles/04_bobbin_lace_junctions` | ok | ok | 6/6 | yes | 23103.51 | 0.0 | 0.1804 | 0.326503 | 0 |
| `textiles/05_terry_cloth_loop_pile` | ok | ok | 6/6 | yes | 16478.92 | 0.0 | 0.0106 | 0.409046 | 0 |
| `textiles/06_satin_stitch_embroidery_following_a_contour` | ok | ok | 6/6 | yes | 3472.22 | 0.0 | 0.4927 | 0.460717 | 0 |
| `textiles/07_zipper_teeth_and_slider` | ok | ok | 6/6 | yes | 4096.48 | 0.0 | 0.019 | 0.273873 | 0 |
| `textiles/08_two_thread_lockstitch_seam` | ok | ok | 6/6 | yes | 15450.68 | 0.0 | 0.2496 | 0.321704 | 0 |
| `textiles/09_quilted_batting_between_stitches` | ok | ok | 6/6 | yes | 3934.66 | 0.0 | 0.0 | 0.356421 | 0 |
| `textiles/10_woven_selvedge` | ok | ok | 6/6 | yes | 3479.26 | 0.0 | 0.0 | 0.355946 | 0 |
| `textiles/11_unraveling_knit_with_a_dropped_stitch` | ok | ok | 6/6 | yes | 57961.28 | 0.0 | 0.0185 | 0.315286 | 0 |
| `textiles/12_velvet` | ok | ok | 6/6 | yes | 4452.58 | 0.0 | 0.1492 | 0.220648 | 0 |
| `textiles/13_corduroy` | ok | ok | 6/6 | yes | 4137.41 | 0.0 | 0.1583 | 0.414535 | 0 |
| `textiles/14_chainmail` | ok | ok | 6/6 | yes | 5432.73 | 0.0 | 0.4617 | 0.336478 | 0 |
| `textiles/15_sequins` | ok | ok | 6/6 | yes | 5138.61 | 0.0 | 0.2431 | 0.255976 | 0 |
| `wear/01_directional_scuff_scratches` | ok | ok | 6/6 | yes | 7026.23 | 0.0 | 0.0 | 0.382153 | 0 |
| `wear/02_contact_wear_on_handled_high_spots` | ok | ok | 6/6 | yes | 4078.9 | 0.0 | 0.2208 | 0.149938 | 0 |
| `wear/03_fretting_marks_around_a_joint` | ok | ok | 6/6 | yes | 3488.48 | 0.0 | 0.0138 | 0.403231 | 0 |
| `wear/04_pitting_corrosion` | ok | ok | 6/6 | yes | 10138.43 | 0.0 | 0.0 | 0.35302 | 0 |
| `wear/05_copper_verdigris_runoff` | ok | ok | 6/6 | yes | 4488.31 | 0.0 | 0.0 | 0.274994 | 0 |
| `wear/06_salt_efflorescence_on_masonry` | ok | ok | 6/6 | yes | 3351.74 | 0.0 | 0.001 | 0.348853 | 0 |
| `wear/07_hard_water_rings` | ok | ok | 6/6 | yes | 4163.41 | 0.0 | 0.0 | 0.203812 | 0 |
| `wear/08_greasy_fingerprint_ridges` | ok | ok | 6/6 | yes | 4156.98 | 0.0 | 0.0 | 0.153518 | 0 |
| `wear/09_rain_cleaned_tracks_through_dust` | ok | ok | 6/6 | yes | 4929.7 | 0.0 | 0.0013 | 0.430506 | 0 |
| `wear/10_soot_spreading_above_a_vent` | ok | ok | 6/6 | yes | 3909.84 | 0.0 | 0.0 | 0.549066 | 0 |
| `wear/11_lint_trapped_along_a_seam` | ok | ok | 6/6 | yes | 6911.19 | 0.0 | 0.0 | 0.190618 | 0 |
| `wear/12_rust_spread` | ok | ok | 6/6 | yes | 4002.52 | 0.0 | 0.0 | 0.301969 | 0 |
| `wear/13_lichen_growth` | ok | ok | 6/6 | yes | 4657.24 | 0.0 | 0.0 | 0.3233 | 0 |
| `wear/14_melting` | ok | ok | 6/6 | yes | 6948.64 | 0.0 | 0.004 | 0.354065 | 0 |
| `wear/15_charring_front` | ok | ok | 6/6 | yes | 5156.43 | 0.0358 | 0.0129 | 0.234468 | 0 |
| `wear/16_water_staining` | ok | ok | 6/6 | yes | 4357.79 | 0.0 | 0.0 | 0.712883 | 0 |

## GLSL reference check (optional sanity check)

The original GLSL was rendered separately and compared with the WGSL hero
render. Low MAE means the port has the same structure, constants and framing.
Higher values can come from renderer differences in screen-space derivatives;
check the low-frequency appearance and mean luminance as well.

| study | MAE (0-255) | pixels > 8/255 |
| --- | ---: | ---: |
| `optics/01_fresnel_lens_grooves` | 0.3349 | 0.88% |
| `optics/02_lenticular_view_selector_sheet` | 0.0197 | 0.019% |
| `optics/03_ruled_diffraction_grating` | 0.0101 | 0.0% |
| `optics/04_corner_cube_retroreflector` | 0.015 | 0.0% |
| `optics/05_frosted_transmissive_diffuser` | 0.0191 | 0.001% |
| `optics/06_stress_fringes_between_crossed_polarizers` | 0.0581 | 0.017% |
| `optics/07_calcite_double_imaging` | 0.0295 | 0.02% |
| `optics/08_graded_index_rod_lens` | 0.0125 | 0.0% |
| `optics/09_privacy_microlouver_film` | 0.0257 | 0.001% |
| `optics/10_cylindrical_anamorphic_lens` | 0.0283 | 0.0% |
| `optics/11_overlapping_blades_of_a_variable_iris` | 0.0303 | 0.029% |
| `textiles/01_stockinette_knit_loops` | 0.7702 | 0.025% |
| `textiles/02_cable_knit_crossings` | 0.7687 | 0.011% |
| `textiles/03_crochet_chain` | 0.7673 | 0.009% |
| `textiles/04_bobbin_lace_junctions` | 0.7662 | 0.008% |
| `textiles/05_terry_cloth_loop_pile` | 0.3965 | 0.468% |
| `textiles/06_satin_stitch_embroidery_following_a_contour` | 0.0671 | 0.0% |
| `textiles/07_zipper_teeth_and_slider` | 0.02 | 0.018% |
| `textiles/08_two_thread_lockstitch_seam` | 0.0285 | 0.002% |
| `textiles/09_quilted_batting_between_stitches` | 0.0591 | 0.002% |
| `textiles/10_woven_selvedge` | 0.0213 | 0.003% |
| `textiles/11_unraveling_knit_with_a_dropped_stitch` | 0.2577 | 0.843% |
| `textiles/12_velvet` | 0.0274 | 0.013% |
| `textiles/13_corduroy` | 0.0337 | 0.011% |
| `textiles/14_chainmail` | 0.1113 | 0.067% |
| `textiles/15_sequins` | 0.0295 | 0.001% |

## Port conventions

The harness contract, the things naga rejects, the orientation/`dpdy` rules
and the full GLSL-to-WGSL translation table live in
[`tools/wgsl/PORTING.md`](tools/wgsl/PORTING.md). The collection-independent
conventions are:

- **Uniforms.** Each port declares the exact `Uniforms` struct and `@group(0) @binding(0)` block. The harness provides `res`, `time`, `open`, `light_mode` and `cam_mode`.
- **Entry point.** `gl_FragCoord` / `fragColor` become the `frag_coord` parameter and the `@location(0) vec4f` return of `fs_main`.
- **Orientation.** WebGPU fragment y runs top-down while GLSL's `gl_FragCoord.y` runs bottom-up, so `sceneCoord` / `viewport` flip y. That also reverses the sign of WGSL `dpdy` relative to GLSL `dFdy`; compensate at the scalar or lighting use site, not by negating a derivative vector (see `PORTING.md`).
- **`mod`.** WGSL `%` is a truncated integer remainder, so ports use `x - y*floor(x/y)` for the GLSL `mod` semantics.
- **`refract`.** WGSL has no `refract`; inline the GLSL formula (`eta*i - (eta*dot(n,i) + sqrt(k))*n`).
- **Matrices.** GLSL `mat2(a,b,c,d)` and `mat3` / `mat4` map to `mat2x2f(a,b,c,d)`, `mat3x3f`, `mat4x4f`; column-major order is unchanged.
- **Mutation.** `inout` parameters become returned values or `ptr<function, T>`.
- **Harness modes.** `light_mode == 1` desaturates the final color to strict `R == G == B`; `cam_mode == 1` scales the scene coordinate by 0.4 (~2.5x macro). These are harness conventions, not changes to the study's physics.
- **No visual approximations** beyond the macro/grayscale harness modes are expected. Tuning constants and loop counts are preserved.

### Ice collection notes (recorded facts, not general rules)

These notes belong to the `ice` port specifically. They are accurate for
that collection and are not claims about other collections.

- **Orientation in the ice ports.** Study 06 negates the scalar
  derivatives in its gradient; studies 09/10/11 negate the lighting dot
  products (and study 10's direct `n.z` term) instead of a derivative
  vector, because negating `dpdy(vec3)` made the V3D pipeline compiler
  take minutes.
- **`mod` and `refract` in ice.** Studies 05 and 10 use
  `x - y*floor(x/y)` for GLSL `mod`; studies 01 and 03 inline the
  exact GLSL `refract` formula.
- **Mutation in ice.** `inout` parameters became returned values
  (`branch`, `filaments`, `deposit`) or `ptr<function, T>` (`clipFace`).
- **`uPressure` in ice.** Study 10 had an optional `uPressure`; it is
  mapped to `u.open` (0 = settled footprint, 1 = deeper loading). The -1
  untouched state is not reachable with the standard uniform block.
- **%clip.** Values above the AGENTS.md 1% guideline are inherited from
  the original ice studies: the SwiftShader GLSL reference clips at a
  similar rate (07 ~5.8%, 08 ~1.3%, 09 ~2.1%, 10 ~20.9%). They were not
  introduced by the port.
- **V3D render-target alignment.** V3D only rendered the full width when
  the target row stride was 256-byte aligned. `render.py` allocates the
  target at a 64-pixel-multiple width, sets the viewport explicitly, and
  crops the readback. Without both fixes an 800px target only drew the
  rightmost ~192px.
- **One-time pipeline compilation.** Uncompiled derivative-heavy shaders
  09/10/11 take roughly 5-10 minutes in the V3D shader compiler (measured
  `create_render_pipeline`: 09 ~322s; the first 10 run ~4.5min; the first
  11 run ~9.5min). Once mesa's shader cache is warm, a full six-mode run
  is 19-72s. The ice batch results are from warm-cache runs, so all six
  modes were rendered; study 09 is slightly over the 60s guideline even
  warm. The final 09-11 run used `--max-seconds 0`; with the default 60s
  budget study 09 would skip its last mode. That exception is the only one.
- **Derivative precision.** V3D and SwiftShader derivative
  implementations differ at high-frequency detail. This is visible in
  the reference MAE of study 09, not as a structural/colour shift.
- **Error scopes.** wgpu-py 0.33.0 hides `GPUDevice.push_error_scope` and
  `pop_error_scope_sync`. `validate.py` uses them when present and
  otherwise relies on the `GPUValidationError` raised by
  `create_shader_module`; both paths go through naga. Invalid shaders
  produce `status=fail` with the full message, never a traceback.

## Recorded tool output

Derived from the JSON records; paths are relative to the repository root.

```text
$ ~/venv/prose-render/bin/python3 tools/wgsl/validate.py animal/wgsl/*.wgsl
PASS animal/wgsl/01_human_iris_fibres_responding_to_pupil_dilation.wgsl
PASS animal/wgsl/02_compound_eye_facets.wgsl
PASS animal/wgsl/03_gecko_toe_pad_lamellae.wgsl
PASS animal/wgsl/04_ridged_butterfly_wing_scales.wgsl
PASS animal/wgsl/05_radial_limpet_shell_ribs.wgsl
PASS animal/wgsl/06_chambered_nautilus_spiral.wgsl
PASS animal/wgsl/07_hinged_bivalve_shell_with_growth_lines.wgsl
PASS animal/wgsl/08_sea_urchin_spine_sockets.wgsl
PASS animal/wgsl/09_beetle_wing_cases_opening_along_a_seam.wgsl
PASS animal/wgsl/10_suction_cup_with_a_deformable_sealing_rim.wgsl
PASS animal/wgsl/11_jointed_insect_antenna.wgsl
PASS animal/wgsl/12_snake_scales.wgsl
PASS animal/wgsl/13_fish_scales.wgsl
-- 13 file(s), 0 failed

$ ~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection animal --out-dir /tmp/animal_qa --json wgsl_results/animal.json
animal/01_human_iris_fibres_responding_to_pupil_dilation: pass glsl_ok=True modes=6/6 total=4743.61ms
animal/02_compound_eye_facets: pass glsl_ok=True modes=6/6 total=3545.78ms
animal/03_gecko_toe_pad_lamellae: pass glsl_ok=True modes=6/6 total=56999.19ms
animal/04_ridged_butterfly_wing_scales: pass glsl_ok=True modes=6/6 total=135309.59ms
animal/05_radial_limpet_shell_ribs: pass glsl_ok=True modes=6/6 total=30128.63ms
animal/06_chambered_nautilus_spiral: pass glsl_ok=True modes=6/6 total=12683.07ms
animal/07_hinged_bivalve_shell_with_growth_lines: pass glsl_ok=True modes=6/6 total=26449.42ms
animal/08_sea_urchin_spine_sockets: pass glsl_ok=True modes=6/6 total=23190.73ms
animal/09_beetle_wing_cases_opening_along_a_seam: pass glsl_ok=True modes=6/6 total=80789.09ms
animal/10_suction_cup_with_a_deformable_sealing_rim: pass glsl_ok=True modes=6/6 total=130146.51ms
animal/11_jointed_insect_antenna: pass glsl_ok=True modes=6/6 total=208473.57ms
animal/12_snake_scales: pass glsl_ok=True modes=6/6 total=76707.71ms
animal/13_fish_scales: pass glsl_ok=True modes=6/6 total=4819.78ms
-- 13 studies, 13 fully green

$ ~/venv/prose-render/bin/python3 tools/wgsl/validate.py construction/wgsl/*.wgsl
PASS construction/wgsl/01_dovetail_joint.wgsl
PASS construction/wgsl/02_mortise_and_tenon.wgsl
PASS construction/wgsl/03_scarf_joint.wgsl
PASS construction/wgsl/04_tongue_and_groove_boards.wgsl
PASS construction/wgsl/05_exposed_plywood_plies.wgsl
PASS construction/wgsl/06_lapped_corrugated_sheet.wgsl
PASS construction/wgsl/07_standing_seam_metal_fold.wgsl
PASS construction/wgsl/08_flemish_brick_bond.wgsl
PASS construction/wgsl/09_wedge_shaped_arch_stones.wgsl
PASS construction/wgsl/10_overlapping_slate_shingles.wgsl
PASS construction/wgsl/11_lead_strips_joining_stained_glass.wgsl
PASS construction/wgsl/12_dry_stone_wall.wgsl
PASS construction/wgsl/13_clay_roof_tiles.wgsl
PASS construction/wgsl/14_cobblestones.wgsl
PASS construction/wgsl/15_glass_curtain_wall.wgsl
-- 15 file(s), 0 failed

$ ~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection construction --out-dir /tmp/construction_qa --json wgsl_results/construction.json
construction/01_dovetail_joint: pass glsl_ok=True modes=6/6 total=8974.69ms
construction/02_mortise_and_tenon: pass glsl_ok=True modes=6/6 total=6520.76ms
construction/03_scarf_joint: pass glsl_ok=True modes=6/6 total=10279.66ms
construction/04_tongue_and_groove_boards: pass glsl_ok=True modes=6/6 total=13067.07ms
construction/05_exposed_plywood_plies: pass glsl_ok=True modes=6/6 total=3070.74ms
construction/06_lapped_corrugated_sheet: pass glsl_ok=True modes=6/6 total=7220.51ms
construction/07_standing_seam_metal_fold: pass glsl_ok=True modes=6/6 total=9358.77ms
construction/08_flemish_brick_bond: pass glsl_ok=True modes=6/6 total=12675.06ms
construction/09_wedge_shaped_arch_stones: pass glsl_ok=True modes=6/6 total=5964.05ms
construction/10_overlapping_slate_shingles: pass glsl_ok=True modes=6/6 total=7892.08ms
construction/11_lead_strips_joining_stained_glass: pass glsl_ok=True modes=6/6 total=4486.6ms
construction/12_dry_stone_wall: pass glsl_ok=True modes=6/6 total=6256.6ms
construction/13_clay_roof_tiles: pass glsl_ok=True modes=6/6 total=5254.08ms
construction/14_cobblestones: pass glsl_ok=True modes=6/6 total=4357.44ms
construction/15_glass_curtain_wall: pass glsl_ok=True modes=6/6 total=4001.84ms
-- 15 studies, 15 fully green

$ ~/venv/prose-render/bin/python3 tools/wgsl/validate.py ice/wgsl/*.wgsl
PASS ice/wgsl/01_ribbed_icicle_growth.wgsl
PASS ice/wgsl/02_windward_rime_accretion.wgsl
PASS ice/wgsl/03_clear_glaze_around_a_wire.wgsl
PASS ice/wgsl/04_needle_ice_lifting_soil.wgsl
PASS ice/wgsl/05_buried_ice_lenses.wgsl
PASS ice/wgsl/06_pancake_ice_with_raised_rims.wgsl
PASS ice/wgsl/07_snowmelt_sun_cups.wgsl
PASS ice/wgsl/08_penitente_spikes.wgsl
PASS ice/wgsl/09_refrozen_granular_crust.wgsl
PASS ice/wgsl/10_compressed_footprint_with_displaced_snow.wgsl
PASS ice/wgsl/11_meltwater_channels_incised_into_ice.wgsl
-- 11 file(s), 0 failed

$ ~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection ice --out-dir /tmp/ice_qa --json wgsl_results/ice.json
ice/01_ribbed_icicle_growth: pass glsl_ok=True modes=6/6 total=6156.76ms
ice/02_windward_rime_accretion: pass glsl_ok=True modes=6/6 total=7142.12ms
ice/03_clear_glaze_around_a_wire: pass glsl_ok=True modes=6/6 total=2790.53ms
ice/04_needle_ice_lifting_soil: pass glsl_ok=True modes=6/6 total=18831.74ms
ice/05_buried_ice_lenses: pass glsl_ok=True modes=6/6 total=8512.2ms
ice/06_pancake_ice_with_raised_rims: pass glsl_ok=True modes=6/6 total=5886.1ms
ice/07_snowmelt_sun_cups: pass glsl_ok=True modes=6/6 total=12868.16ms
ice/08_penitente_spikes: pass glsl_ok=True modes=6/6 total=16621.69ms
ice/09_refrozen_granular_crust: pass glsl_ok=True modes=6/6 total=69672.98ms
ice/10_compressed_footprint_with_displaced_snow: pass glsl_ok=True modes=6/6 total=38932.62ms
ice/11_meltwater_channels_incised_into_ice: pass glsl_ok=True modes=6/6 total=18987.87ms
-- 11 studies, 11 fully green

$ ~/venv/prose-render/bin/python3 tools/wgsl/validate.py liquids/wgsl/*.wgsl
PASS liquids/wgsl/01_impact_splash_crown.wgsl
PASS liquids/wgsl/02_expanding_capillary_wave_packet.wgsl
PASS liquids/wgsl/03_coalescing_droplet_neck.wgsl
PASS liquids/wgsl/04_rivulet_splitting_around_an_obstacle.wgsl
PASS liquids/wgsl/05_pinned_drop_slipping_down_a_surface.wgsl
PASS liquids/wgsl/06_capillary_bridge_between_solids.wgsl
PASS liquids/wgsl/07_kelvin_ship_wake_behind_a_moving_point.wgsl
PASS liquids/wgsl/08_shoreline_swash_and_retreat.wgsl
PASS liquids/wgsl/09_circular_hydraulic_jump.wgsl
PASS liquids/wgsl/10_liquid_sheet_breaking_into_ligaments.wgsl
PASS liquids/wgsl/11_draining_vortex_funnel.wgsl
PASS liquids/wgsl/12_deep_water_swell.wgsl
PASS liquids/wgsl/13_shore_break.wgsl
PASS liquids/wgsl/14_rain_rings_on_a_pond.wgsl
PASS liquids/wgsl/15_river_riffle_over_cobbles.wgsl
-- 15 file(s), 0 failed

$ ~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection liquids --out-dir /tmp/liquids_qa --json wgsl_results/liquids.json
liquids/01_impact_splash_crown: pass glsl_ok=True modes=6/6 total=29129.93ms
liquids/02_expanding_capillary_wave_packet: pass glsl_ok=True modes=6/6 total=6305.8ms
liquids/03_coalescing_droplet_neck: pass glsl_ok=True modes=6/6 total=3692.4ms
liquids/04_rivulet_splitting_around_an_obstacle: pass glsl_ok=True modes=6/6 total=8555.4ms
liquids/05_pinned_drop_slipping_down_a_surface: pass glsl_ok=True modes=6/6 total=4746.95ms
liquids/06_capillary_bridge_between_solids: pass glsl_ok=True modes=6/6 total=2540.9ms
liquids/07_kelvin_ship_wake_behind_a_moving_point: pass glsl_ok=True modes=6/6 total=6912.85ms
liquids/08_shoreline_swash_and_retreat: pass glsl_ok=True modes=6/6 total=7294.48ms
liquids/09_circular_hydraulic_jump: pass glsl_ok=True modes=6/6 total=13865.37ms
liquids/10_liquid_sheet_breaking_into_ligaments: pass glsl_ok=True modes=6/6 total=4758.45ms
liquids/11_draining_vortex_funnel: pass glsl_ok=True modes=6/6 total=5910.34ms
liquids/12_deep_water_swell: pass glsl_ok=True modes=6/6 total=3864.89ms
liquids/13_shore_break: pass glsl_ok=True modes=6/6 total=7628.11ms
liquids/14_rain_rings_on_a_pond: pass glsl_ok=True modes=6/6 total=6491.2ms
liquids/15_river_riffle_over_cobbles: pass glsl_ok=True modes=6/6 total=6102.3ms
-- 15 studies, 15 fully green

$ ~/venv/prose-render/bin/python3 tools/wgsl/validate.py mechanical/wgsl/*.wgsl
PASS mechanical/wgsl/01_mating_screw_threads.wgsl
PASS mechanical/wgsl/02_involute_gear_pair.wgsl
PASS mechanical/wgsl/03_ratchet_and_pawl.wgsl
PASS mechanical/wgsl/05_toothed_timing_belt.wgsl
PASS mechanical/wgsl/06_closed_end_compression_spring.wgsl
PASS mechanical/wgsl/07_caged_ball_bearing.wgsl
PASS mechanical/wgsl/08_universal_joint.wgsl
PASS mechanical/wgsl/09_telescoping_tube_with_collar.wgsl
PASS mechanical/wgsl/10_cam_and_follower.wgsl
PASS mechanical/wgsl/11_interleaved_hinge_knuckles.wgsl
-- 10 file(s), 0 failed

$ ~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection mechanical --out-dir /tmp/mechanical_qa --json wgsl_results/mechanical.json
mechanical/01_mating_screw_threads: pass glsl_ok=True modes=6/6 total=11125.28ms
mechanical/02_involute_gear_pair: pass glsl_ok=True modes=6/6 total=19309.31ms
mechanical/03_ratchet_and_pawl: pass glsl_ok=True modes=6/6 total=23966.56ms
mechanical/04_roller_chain_links: missing glsl_ok=True modes=0/6 total=63.2ms
mechanical/05_toothed_timing_belt: pass glsl_ok=True modes=6/6 total=13035.14ms
mechanical/06_closed_end_compression_spring: pass glsl_ok=True modes=6/6 total=9400.09ms
mechanical/07_caged_ball_bearing: pass glsl_ok=True modes=6/6 total=9674.45ms
mechanical/08_universal_joint: pass glsl_ok=True modes=6/6 total=22265.89ms
mechanical/09_telescoping_tube_with_collar: pass glsl_ok=True modes=6/6 total=9020.22ms
mechanical/10_cam_and_follower: pass glsl_ok=True modes=6/6 total=35583.6ms
mechanical/11_interleaved_hinge_knuckles: pass glsl_ok=True modes=6/6 total=14937.97ms
-- 11 studies, 10 fully green

$ ~/venv/prose-render/bin/python3 tools/wgsl/validate.py minerals/wgsl/*.wgsl
PASS minerals/wgsl/01_agate_slice_with_bands_growing_inward_from_a_cavity.wgsl
PASS minerals/wgsl/02_quartz_points_lining_a_geode.wgsl
PASS minerals/wgsl/03_splitting_mica_sheets.wgsl
PASS minerals/wgsl/04_intergrown_pyrite_cubes.wgsl
PASS minerals/wgsl/05_porous_travertine.wgsl
PASS minerals/wgsl/06_interlocking_granite_grains.wgsl
PASS minerals/wgsl/08_fossil_fragments_in_a_limestone_cut.wgsl
PASS minerals/wgsl/09_crossed_metal_bands_in_an_etched_meteorite.wgsl
PASS minerals/wgsl/10_branching_manganese_stains.wgsl
PASS minerals/wgsl/11_oriented_inclusions_producing_a_star_sapphire.wgsl
PASS minerals/wgsl/12_quartz_cluster.wgsl
PASS minerals/wgsl/13_bismuth_hopper_crystal.wgsl
PASS minerals/wgsl/14_labradorite.wgsl
-- 13 file(s), 0 failed

$ ~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection minerals --out-dir /tmp/minerals_qa --json wgsl_results/minerals.json
minerals/01_agate_slice_with_bands_growing_inward_from_a_cavity: pass glsl_ok=True modes=6/6 total=12987.14ms
minerals/02_quartz_points_lining_a_geode: pass glsl_ok=True modes=6/6 total=14607.95ms
minerals/03_splitting_mica_sheets: pass glsl_ok=True modes=6/6 total=17535.87ms
minerals/04_intergrown_pyrite_cubes: pass glsl_ok=True modes=6/6 total=12328.01ms
minerals/05_porous_travertine: pass glsl_ok=True modes=6/6 total=8445.82ms
minerals/06_interlocking_granite_grains: pass glsl_ok=True modes=6/6 total=10235.53ms
minerals/07_garnet_crystals_embedded_in_schist: missing glsl_ok=True modes=0/6 total=59.98ms
minerals/08_fossil_fragments_in_a_limestone_cut: pass glsl_ok=True modes=6/6 total=8097.03ms
minerals/09_crossed_metal_bands_in_an_etched_meteorite: pass glsl_ok=True modes=6/6 total=11655.11ms
minerals/10_branching_manganese_stains: pass glsl_ok=True modes=6/6 total=23055.21ms
minerals/11_oriented_inclusions_producing_a_star_sapphire: pass glsl_ok=True modes=6/6 total=5926.97ms
minerals/12_quartz_cluster: pass glsl_ok=True modes=6/6 total=93622.63ms
minerals/13_bismuth_hopper_crystal: pass glsl_ok=True modes=6/6 total=32103.47ms
minerals/14_labradorite: pass glsl_ok=True modes=6/6 total=14382.95ms
-- 14 studies, 13 fully green

$ ~/venv/prose-render/bin/python3 tools/wgsl/validate.py optics/wgsl/*.wgsl
PASS optics/wgsl/01_fresnel_lens_grooves.wgsl
PASS optics/wgsl/02_lenticular_view_selector_sheet.wgsl
PASS optics/wgsl/03_ruled_diffraction_grating.wgsl
PASS optics/wgsl/04_corner_cube_retroreflector.wgsl
PASS optics/wgsl/05_frosted_transmissive_diffuser.wgsl
PASS optics/wgsl/06_stress_fringes_between_crossed_polarizers.wgsl
PASS optics/wgsl/07_calcite_double_imaging.wgsl
PASS optics/wgsl/08_graded_index_rod_lens.wgsl
PASS optics/wgsl/09_privacy_microlouver_film.wgsl
PASS optics/wgsl/10_cylindrical_anamorphic_lens.wgsl
PASS optics/wgsl/11_overlapping_blades_of_a_variable_iris.wgsl
-- 11 file(s), 0 failed

$ ~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection optics --out-dir /tmp/optics_qa --json wgsl_results/optics.json
optics/01_fresnel_lens_grooves: pass glsl_ok=True modes=6/6 total=8272.72ms
optics/02_lenticular_view_selector_sheet: pass glsl_ok=True modes=6/6 total=7106.64ms
optics/03_ruled_diffraction_grating: pass glsl_ok=True modes=6/6 total=3628.2ms
optics/04_corner_cube_retroreflector: pass glsl_ok=True modes=6/6 total=3152.62ms
optics/05_frosted_transmissive_diffuser: pass glsl_ok=True modes=6/6 total=6790.77ms
optics/06_stress_fringes_between_crossed_polarizers: pass glsl_ok=True modes=6/6 total=9714.1ms
optics/07_calcite_double_imaging: pass glsl_ok=True modes=6/6 total=5130.5ms
optics/08_graded_index_rod_lens: pass glsl_ok=True modes=6/6 total=6461.65ms
optics/09_privacy_microlouver_film: pass glsl_ok=True modes=6/6 total=4282.45ms
optics/10_cylindrical_anamorphic_lens: pass glsl_ok=True modes=6/6 total=4347.41ms
optics/11_overlapping_blades_of_a_variable_iris: pass glsl_ok=True modes=6/6 total=12093.97ms
-- 11 studies, 11 fully green

$ ~/venv/prose-render/bin/python3 tools/wgsl/validate.py plants/wgsl/*.wgsl
PASS plants/wgsl/01_bark_lenticels.wgsl
PASS plants/wgsl/02_overlapping_bud_scales.wgsl
PASS plants/wgsl/03_pine_cone_opening_with_scale_angle.wgsl
PASS plants/wgsl/04_tendril_coiling_around_a_support.wgsl
PASS plants/wgsl/05_buttress_root_flare.wgsl
PASS plants/wgsl/06_hanging_aerial_roots.wgsl
PASS plants/wgsl/07_recurved_stem_prickles.wgsl
PASS plants/wgsl/08_winged_samara_seed.wgsl
PASS plants/wgsl/09_packed_pomegranate_arils.wgsl
PASS plants/wgsl/10_seed_pod_splitting_along_a_seam.wgsl
PASS plants/wgsl/11_sunflower_seed_head_packing.wgsl
PASS plants/wgsl/12_birch_bark.wgsl
PASS plants/wgsl/13_pine_bark_plates.wgsl
PASS plants/wgsl/14_rose_petals.wgsl
PASS plants/wgsl/15_strawberry.wgsl
-- 15 file(s), 0 failed

$ ~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection plants --out-dir /tmp/plants_qa --json wgsl_results/plants.json
plants/01_bark_lenticels: pass glsl_ok=True modes=6/6 total=7418.66ms
plants/02_overlapping_bud_scales: pass glsl_ok=True modes=6/6 total=6452.91ms
plants/03_pine_cone_opening_with_scale_angle: pass glsl_ok=True modes=6/6 total=23939.7ms
plants/04_tendril_coiling_around_a_support: pass glsl_ok=True modes=6/6 total=38638.19ms
plants/05_buttress_root_flare: pass glsl_ok=True modes=6/6 total=15987.24ms
plants/06_hanging_aerial_roots: pass glsl_ok=True modes=6/6 total=28957.94ms
plants/07_recurved_stem_prickles: pass glsl_ok=True modes=6/6 total=22455.96ms
plants/08_winged_samara_seed: pass glsl_ok=True modes=6/6 total=2372.4ms
plants/09_packed_pomegranate_arils: pass glsl_ok=True modes=6/6 total=3510.96ms
plants/10_seed_pod_splitting_along_a_seam: pass glsl_ok=True modes=6/6 total=3317.98ms
plants/11_sunflower_seed_head_packing: pass glsl_ok=True modes=6/6 total=4168.86ms
plants/12_birch_bark: pass glsl_ok=True modes=6/6 total=4129.03ms
plants/13_pine_bark_plates: pass glsl_ok=True modes=6/6 total=4740.65ms
plants/14_rose_petals: pass glsl_ok=True modes=6/6 total=12766.37ms
plants/15_strawberry: pass glsl_ok=True modes=6/6 total=2810.24ms
-- 15 studies, 15 fully green

$ ~/venv/prose-render/bin/python3 tools/wgsl/validate.py print/wgsl/*.wgsl
PASS print/wgsl/01_folded_paper_crease_with_sheet_thickness.wgsl
PASS print/wgsl/02_corrugated_cardboard_cutaway.wgsl
PASS print/wgsl/03_translucent_watermark.wgsl
PASS print/wgsl/04_letterpress_impression_with_ink_squeeze.wgsl
PASS print/wgsl/05_offset_halftone_rosette.wgsl
PASS print/wgsl/06_misregistered_colour_separations.wgsl
PASS print/wgsl/07_watercolor_pigment_gathering_at_a_drying_edge.wgsl
PASS print/wgsl/08_watercolor_backrun_bloom.wgsl
PASS print/wgsl/09_graphite_catching_on_paper_tooth.wgsl
PASS print/wgsl/10_dry_brush_bristle_skips.wgsl
PASS print/wgsl/11_combed_marbling_bands.wgsl
-- 11 file(s), 0 failed

$ ~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection print --out-dir /tmp/print_qa --json wgsl_results/print.json
print/01_folded_paper_crease_with_sheet_thickness: pass glsl_ok=True modes=6/6 total=29036.77ms
print/02_corrugated_cardboard_cutaway: pass glsl_ok=True modes=6/6 total=21270.6ms
print/03_translucent_watermark: pass glsl_ok=True modes=6/6 total=4195.87ms
print/04_letterpress_impression_with_ink_squeeze: pass glsl_ok=True modes=6/6 total=8610.28ms
print/05_offset_halftone_rosette: pass glsl_ok=True modes=6/6 total=4654.61ms
print/06_misregistered_colour_separations: pass glsl_ok=True modes=6/6 total=4421.11ms
print/07_watercolor_pigment_gathering_at_a_drying_edge: pass glsl_ok=True modes=6/6 total=4229.59ms
print/08_watercolor_backrun_bloom: pass glsl_ok=True modes=6/6 total=7138.01ms
print/09_graphite_catching_on_paper_tooth: pass glsl_ok=True modes=6/6 total=4549.08ms
print/10_dry_brush_bristle_skips: pass glsl_ok=True modes=6/6 total=4073.72ms
print/11_combed_marbling_bands: pass glsl_ok=True modes=6/6 total=3269.45ms
-- 11 studies, 11 fully green

$ ~/venv/prose-render/bin/python3 tools/wgsl/validate.py textiles/wgsl/*.wgsl
PASS textiles/wgsl/01_stockinette_knit_loops.wgsl
PASS textiles/wgsl/02_cable_knit_crossings.wgsl
PASS textiles/wgsl/03_crochet_chain.wgsl
PASS textiles/wgsl/04_bobbin_lace_junctions.wgsl
PASS textiles/wgsl/05_terry_cloth_loop_pile.wgsl
PASS textiles/wgsl/06_satin_stitch_embroidery_following_a_contour.wgsl
PASS textiles/wgsl/07_zipper_teeth_and_slider.wgsl
PASS textiles/wgsl/08_two_thread_lockstitch_seam.wgsl
PASS textiles/wgsl/09_quilted_batting_between_stitches.wgsl
PASS textiles/wgsl/10_woven_selvedge.wgsl
PASS textiles/wgsl/11_unraveling_knit_with_a_dropped_stitch.wgsl
PASS textiles/wgsl/12_velvet.wgsl
PASS textiles/wgsl/13_corduroy.wgsl
PASS textiles/wgsl/14_chainmail.wgsl
PASS textiles/wgsl/15_sequins.wgsl
-- 15 file(s), 0 failed

$ ~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection textiles --out-dir /tmp/textiles_qa --json wgsl_results/textiles.json
textiles/01_stockinette_knit_loops: pass glsl_ok=True modes=6/6 total=85492.27ms
textiles/02_cable_knit_crossings: pass glsl_ok=True modes=6/6 total=91637.66ms
textiles/03_crochet_chain: pass glsl_ok=True modes=6/6 total=31908.23ms
textiles/04_bobbin_lace_junctions: pass glsl_ok=True modes=6/6 total=23103.51ms
textiles/05_terry_cloth_loop_pile: pass glsl_ok=True modes=6/6 total=16478.92ms
textiles/06_satin_stitch_embroidery_following_a_contour: pass glsl_ok=True modes=6/6 total=3472.22ms
textiles/07_zipper_teeth_and_slider: pass glsl_ok=True modes=6/6 total=4096.48ms
textiles/08_two_thread_lockstitch_seam: pass glsl_ok=True modes=6/6 total=15450.68ms
textiles/09_quilted_batting_between_stitches: pass glsl_ok=True modes=6/6 total=3934.66ms
textiles/10_woven_selvedge: pass glsl_ok=True modes=6/6 total=3479.26ms
textiles/11_unraveling_knit_with_a_dropped_stitch: pass glsl_ok=True modes=6/6 total=57961.28ms
textiles/12_velvet: pass glsl_ok=True modes=6/6 total=4452.58ms
textiles/13_corduroy: pass glsl_ok=True modes=6/6 total=4137.41ms
textiles/14_chainmail: pass glsl_ok=True modes=6/6 total=5432.73ms
textiles/15_sequins: pass glsl_ok=True modes=6/6 total=5138.61ms
-- 15 studies, 15 fully green

$ ~/venv/prose-render/bin/python3 tools/wgsl/validate.py wear/wgsl/*.wgsl
PASS wear/wgsl/01_directional_scuff_scratches.wgsl
PASS wear/wgsl/02_contact_wear_on_handled_high_spots.wgsl
PASS wear/wgsl/03_fretting_marks_around_a_joint.wgsl
PASS wear/wgsl/04_pitting_corrosion.wgsl
PASS wear/wgsl/05_copper_verdigris_runoff.wgsl
PASS wear/wgsl/06_salt_efflorescence_on_masonry.wgsl
PASS wear/wgsl/07_hard_water_rings.wgsl
PASS wear/wgsl/08_greasy_fingerprint_ridges.wgsl
PASS wear/wgsl/09_rain_cleaned_tracks_through_dust.wgsl
PASS wear/wgsl/10_soot_spreading_above_a_vent.wgsl
PASS wear/wgsl/11_lint_trapped_along_a_seam.wgsl
PASS wear/wgsl/12_rust_spread.wgsl
PASS wear/wgsl/13_lichen_growth.wgsl
PASS wear/wgsl/14_melting.wgsl
PASS wear/wgsl/15_charring_front.wgsl
PASS wear/wgsl/16_water_staining.wgsl
-- 16 file(s), 0 failed

$ ~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection wear --out-dir /tmp/wear_qa --json wgsl_results/wear.json
wear/01_directional_scuff_scratches: pass glsl_ok=True modes=6/6 total=7026.23ms
wear/02_contact_wear_on_handled_high_spots: pass glsl_ok=True modes=6/6 total=4078.9ms
wear/03_fretting_marks_around_a_joint: pass glsl_ok=True modes=6/6 total=3488.48ms
wear/04_pitting_corrosion: pass glsl_ok=True modes=6/6 total=10138.43ms
wear/05_copper_verdigris_runoff: pass glsl_ok=True modes=6/6 total=4488.31ms
wear/06_salt_efflorescence_on_masonry: pass glsl_ok=True modes=6/6 total=3351.74ms
wear/07_hard_water_rings: pass glsl_ok=True modes=6/6 total=4163.41ms
wear/08_greasy_fingerprint_ridges: pass glsl_ok=True modes=6/6 total=4156.98ms
wear/09_rain_cleaned_tracks_through_dust: pass glsl_ok=True modes=6/6 total=4929.7ms
wear/10_soot_spreading_above_a_vent: pass glsl_ok=True modes=6/6 total=3909.84ms
wear/11_lint_trapped_along_a_seam: pass glsl_ok=True modes=6/6 total=6911.19ms
wear/12_rust_spread: pass glsl_ok=True modes=6/6 total=4002.52ms
wear/13_lichen_growth: pass glsl_ok=True modes=6/6 total=4657.24ms
wear/14_melting: pass glsl_ok=True modes=6/6 total=6948.64ms
wear/15_charring_front: pass glsl_ok=True modes=6/6 total=5156.43ms
wear/16_water_staining: pass glsl_ok=True modes=6/6 total=4357.79ms
-- 16 studies, 16 fully green

```

## How to verify

```sh
# Validate every port with naga (real compiler through wgpu-py).
~/venv/prose-render/bin/python3 tools/wgsl/validate.py animal/wgsl/*.wgsl
~/venv/prose-render/bin/python3 tools/wgsl/validate.py construction/wgsl/*.wgsl
~/venv/prose-render/bin/python3 tools/wgsl/validate.py ice/wgsl/*.wgsl
~/venv/prose-render/bin/python3 tools/wgsl/validate.py liquids/wgsl/*.wgsl
~/venv/prose-render/bin/python3 tools/wgsl/validate.py mechanical/wgsl/*.wgsl
~/venv/prose-render/bin/python3 tools/wgsl/validate.py minerals/wgsl/*.wgsl
~/venv/prose-render/bin/python3 tools/wgsl/validate.py optics/wgsl/*.wgsl
~/venv/prose-render/bin/python3 tools/wgsl/validate.py plants/wgsl/*.wgsl
~/venv/prose-render/bin/python3 tools/wgsl/validate.py print/wgsl/*.wgsl
~/venv/prose-render/bin/python3 tools/wgsl/validate.py textiles/wgsl/*.wgsl
~/venv/prose-render/bin/python3 tools/wgsl/validate.py wear/wgsl/*.wgsl

# Render one study in all six modes at 800x600.
~/venv/prose-render/bin/python3 tools/wgsl/render.py \
  animal/wgsl/01_human_iris_fibres_responding_to_pupil_dilation.wgsl --out-dir /tmp/animal_qa

# Batch each collection into its in-repo results file.
~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection animal \
  --out-dir /tmp/animal_qa --json wgsl_results/animal.json --max-seconds 0
~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection construction \
  --out-dir /tmp/construction_qa --json wgsl_results/construction.json
~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection ice \
  --out-dir /tmp/ice_qa --json wgsl_results/ice.json --max-seconds 0
~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection liquids \
  --out-dir /tmp/liquids_qa --json wgsl_results/liquids.json
~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection mechanical \
  --out-dir /tmp/mechanical_qa --json wgsl_results/mechanical.json
~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection minerals \
  --out-dir /tmp/minerals_qa --json wgsl_results/minerals.json --max-seconds 0
~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection optics \
  --out-dir /tmp/optics_qa --json wgsl_results/optics.json
~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection plants \
  --out-dir /tmp/plants_qa --json wgsl_results/plants.json
~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection print \
  --out-dir /tmp/print_qa --json wgsl_results/print.json
~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection textiles \
  --out-dir /tmp/textiles_qa --json wgsl_results/textiles.json --max-seconds 0
~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection wear \
  --out-dir /tmp/wear_qa --json wgsl_results/wear.json

# Regenerate this report from the batch JSON.
~/venv/prose-render/bin/python3 tools/wgsl/make_report.py \
  --json wgsl_results/animal.json wgsl_results/construction.json wgsl_results/ice.json wgsl_results/liquids.json wgsl_results/mechanical.json wgsl_results/minerals.json wgsl_results/optics.json wgsl_results/plants.json wgsl_results/print.json wgsl_results/textiles.json wgsl_results/wear.json --out report.md
```

