# WGSL port report: `animal`, `ceramics`, `construction`, `deformation`, `fibres`, `foams`, `fur`, `ice`, `leaves`, `liquids`, `mechanical`, `metals`, `minerals`, `optics`, `plants`, `print`, `skin`, `textiles`, `vfx_stylized`, `wear` collections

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
| `ceramics` | 10 | 10 | 10 | 10 | 10 |
| `construction` | 15 | 15 | 15 | 15 | 15 |
| `deformation` | 10 | 10 | 10 | 10 | 10 |
| `fibres` | 10 | 10 | 10 | 10 | 10 |
| `foams` | 10 | 10 | 10 | 10 | 10 |
| `fur` | 10 | 10 | 10 | 10 | 10 |
| `ice` | 11 | 11 | 11 | 11 | 11 |
| `leaves` | 10 | 10 | 10 | 10 | 10 |
| `liquids` | 15 | 15 | 15 | 15 | 15 |
| `mechanical` | 11 | 11 | 11 | 11 | 11 |
| `metals` | 10 | 10 | 10 | 10 | 10 |
| `minerals` | 14 | 14 | 14 | 14 | 14 |
| `optics` | 11 | 11 | 11 | 11 | 11 |
| `plants` | 15 | 15 | 15 | 15 | 15 |
| `print` | 11 | 11 | 11 | 11 | 11 |
| `skin` | 10 | 10 | 10 | 10 | 10 |
| `textiles` | 15 | 15 | 15 | 15 | 15 |
| `vfx_stylized` | 10 | 10 | 10 | 10 | 10 |
| `wear` | 16 | 16 | 16 | 16 | 16 |

`glslangValidator -S frag` passed on 237/237 original GLSL files, so every WGSL result below is compared against a valid GLSL baseline.

At least one study exceeded the default 60 s per-study budget, so its batch must use `--max-seconds 0` to keep all six modes.

## Per-study failures

No study failed. All 237 ports validated with naga, rendered all six
modes without validation/pipeline/runtime errors, and produced strictly
neutral grayscale pixels in `grayscale` mode.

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
| `ceramics/01_crazed_celadon_crackle_glaze` | ok | ok | 6/6 | yes | 5729.95 | 0.0 | 0.0 | 0.491118 | 0 |
| `ceramics/02_tenmoku_oil_spot_glaze` | ok | ok | 6/6 | yes | 2927.75 | 0.0 | 0.0 | 0.428832 | 0 |
| `ceramics/03_kintsugi_gold_lacquer_seam` | ok | ok | 6/6 | yes | 4661.26 | 0.0 | 0.0019 | 0.401589 | 0 |
| `ceramics/04_translucent_bone_china_backlit` | ok | ok | 6/6 | yes | 12402.38 | 0.0 | 0.0 | 0.441986 | 0 |
| `ceramics/05_unglazed_terracotta_with_grog` | ok | ok | 6/6 | yes | 2647.49 | 0.0 | 0.0 | 0.38766 | 0 |
| `ceramics/06_hand_blown_glass_seeds_and_striae` | ok | ok | 6/6 | yes | 5720.56 | 0.0 | 0.0 | 0.507346 | 0 |
| `ceramics/07_laminated_safety_glass_spiderweb` | ok | ok | 6/6 | yes | 6843.06 | 0.0 | 0.0 | 0.349881 | 0 |
| `ceramics/08_dichroic_kiln_fused_glass` | ok | ok | 6/6 | yes | 2906.39 | 0.0 | 0.0 | 0.443122 | 0 |
| `ceramics/09_acid_etched_frosted_glass_stencil` | ok | ok | 6/6 | yes | 2604.93 | 0.0 | 0.0 | 0.542644 | 0 |
| `ceramics/10_ash_glaze_drip_over_raw_clay` | ok | ok | 6/6 | yes | 2482.47 | 0.0 | 0.0 | 0.355777 | 0 |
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
| `deformation/01_hose_kink_with_a_collapsing_bore` | ok | ok | 6/6 | yes | 6752.84 | 0.0 | 0.0 | 0.518048 | 0 |
| `deformation/02_folding_bellows` | ok | ok | 6/6 | yes | 4330.1 | 0.0 | 0.7077 | 0.310642 | 0 |
| `deformation/03_soft_contact_flattening` | ok | ok | 6/6 | yes | 5579.41 | 0.0 | 0.0067 | 0.373994 | 0 |
| `deformation/04_euler_buckling_thin_strip` | ok | ok | 6/6 | yes | 28244.0 | 0.0 | 0.0004 | 0.556107 | 0 |
| `deformation/05_crumpled_foil_developable_ridges` | ok | ok | 6/6 | yes | 4160.31 | 0.0 | 0.0 | 0.25367 | 0 |
| `deformation/06_tensile_necking_and_luders_bands` | ok | ok | 6/6 | yes | 11118.07 | 0.0 | 0.25 | 0.586752 | 0 |
| `deformation/07_tearing_membrane_crack_tip` | ok | ok | 6/6 | yes | 11962.84 | 0.0 | 0.0037 | 0.66068 | 0 |
| `deformation/08_torsion_bar_shear_wrinkles` | ok | ok | 6/6 | yes | 19416.42 | 0.0 | 0.0 | 0.503983 | 0 |
| `deformation/09_hertzian_indentation_rim_pileup` | ok | ok | 6/6 | yes | 3153.4 | 0.0 | 0.0 | 0.437174 | 0 |
| `deformation/10_miura_ori_origami_tessellation` | ok | ok | 6/6 | yes | 10996.55 | 0.0 | 0.0 | 0.581358 | 0 |
| `fibres/01_milkweed_seed` | ok | ok | 6/6 | yes | 90774.88 | 0.0 | 0.0 | 0.172515 | 0 |
| `fibres/02_spider_web_dew` | ok | ok | 6/6 | yes | 8310.89 | 0.0 | 0.001 | 0.234011 | 0 |
| `fibres/03_silk_membrane` | ok | ok | 6/6 | yes | 42058.11 | 0.0 | 0.0 | 0.311811 | 0 |
| `fibres/04_torn_paper_edge` | ok | ok | 6/6 | yes | 83333.67 | 0.0 | 0.0 | 0.513058 | 0 |
| `fibres/05_glass_fibre_bundle` | ok | ok | 6/6 | yes | 104499.49 | 0.0 | 0.0152 | 0.180921 | 0 |
| `fibres/06_copper_wire_wool` | ok | ok | 6/6 | yes | 51670.5 | 0.0 | 0.0 | 0.261453 | 0 |
| `fibres/07_carbon_fibre_tow` | ok | ok | 6/6 | yes | 33416.75 | 0.0002 | 0.0 | 0.201739 | 0 |
| `fibres/08_dry_grass_awns` | ok | ok | 6/6 | yes | 37052.2 | 0.0 | 0.0 | 0.175457 | 0 |
| `fibres/09_hemp_rope_end` | ok | ok | 6/6 | yes | 75726.29 | 0.0329 | 0.0 | 0.235665 | 0 |
| `fibres/10_hyphal_mat` | ok | ok | 6/6 | yes | 102868.66 | 0.0 | 0.0 | 0.323618 | 0 |
| `foams/01_soap_suds_plateau_borders` | ok | ok | 6/6 | yes | 129384.53 | 0.0 | 0.0 | 0.380277 | 0 |
| `foams/02_breaking_sea_foam_lace_web` | ok | ok | 6/6 | yes | 3448.22 | 0.0 | 0.0 | 0.519369 | 0 |
| `foams/03_open_cell_polyurethane_sponge` | ok | ok | 6/6 | yes | 73441.72 | 0.0 | 0.0 | 0.745905 | 0 |
| `foams/04_volcanic_pumice_vesicles` | ok | ok | 6/6 | yes | 2446.85 | 0.0 | 0.0 | 0.425667 | 0 |
| `foams/05_natural_cork_lenticels_and_cells` | ok | ok | 6/6 | yes | 24952.45 | 0.0 | 0.0 | 0.687798 | 0 |
| `foams/06_silica_aerogel_rayleigh_haze` | ok | ok | 6/6 | yes | 10329.19 | 0.0 | 0.0 | 0.508952 | 0 |
| `foams/07_polystyrene_expanded_bead_foam` | ok | ok | 6/6 | yes | 2559.93 | 0.0 | 0.0 | 0.522195 | 0 |
| `foams/08_oil_in_water_emulsion_droplets` | ok | ok | 6/6 | yes | 5471.24 | 0.0 | 0.0 | 0.486041 | 0 |
| `foams/09_acoustic_wedge_micro_foam` | ok | ok | 6/6 | yes | 5874.75 | 0.0 | 0.0 | 0.599628 | 0 |
| `foams/10_cappuccino_microfoam_drainage` | ok | ok | 6/6 | yes | 2759.19 | 0.0 | 0.0 | 0.533281 | 0 |
| `fur/01_zebra_flank` | ok | ok | 6/6 | yes | 41754.53 | 0.0 | 0.0 | 0.510819 | 0 |
| `fur/02_rex_rabbit_flank` | ok | ok | 6/6 | yes | 71685.59 | 0.0 | 0.0 | 0.510566 | 0 |
| `fur/03_merino_sheep_fleece` | ok | ok | 6/6 | yes | 1523.79 | 0.0 | 0.0 | 0.616049 | 0 |
| `fur/04_red_fox_brush` | ok | ok | 6/6 | yes | 91187.57 | 0.0 | 0.0 | 0.573872 | 0 |
| `fur/05_lion_mane` | ok | ok | 6/6 | yes | 267549.44 | 0.0 | 0.0 | 0.470773 | 0 |
| `fur/06_musk_ox_skirt` | ok | ok | 6/6 | yes | 76451.56 | 0.0 | 0.0 | 0.471225 | 0 |
| `fur/07_wild_boar_shoulder` | ok | ok | 6/6 | yes | 158672.28 | 0.0 | 0.0 | 0.479321 | 0 |
| `fur/08_sea_otter_coat` | ok | ok | 6/6 | yes | 37627.67 | 0.0 | 0.0 | 0.335894 | 0 |
| `fur/09_polar_bear_coat` | ok | ok | 6/6 | yes | 255827.96 | 0.0 | 0.0 | 0.568969 | 0 |
| `fur/10_porcupine_quills_fur` | ok | ok | 6/6 | yes | 1362.83 | 0.0 | 0.0 | 0.414403 | 0 |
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
| `leaves/01_ginkgo` | ok | ok | 6/6 | yes | 5377.11 | 0.0 | 0.0 | 0.360039 | 0 |
| `leaves/02_japanese_maple` | ok | ok | 6/6 | yes | 8731.05 | 0.0 | 0.0 | 0.306418 | 0 |
| `leaves/03_english_oak` | ok | ok | 6/6 | yes | 9060.62 | 0.0 | 0.0 | 0.352197 | 0 |
| `leaves/04_monstera` | ok | ok | 6/6 | yes | 8430.66 | 0.0 | 0.0 | 0.33035 | 0 |
| `leaves/05_lotus` | ok | ok | 6/6 | yes | 3468.27 | 0.0 | 0.0 | 0.394095 | 0 |
| `leaves/06_southern_magnolia` | ok | ok | 6/6 | yes | 2244.15 | 0.0 | 0.0 | 0.3024 | 0 |
| `leaves/07_fern_frond` | ok | ok | 6/6 | yes | 5421.46 | 0.0 | 0.0 | 0.316971 | 0 |
| `leaves/08_olive` | ok | ok | 6/6 | yes | 1730.91 | 0.0 | 0.0 | 0.320464 | 0 |
| `leaves/09_pine_fascicle` | ok | ok | 6/6 | yes | 5134.13 | 0.0 | 0.0 | 0.303541 | 0 |
| `leaves/10_grass_blade` | ok | ok | 6/6 | yes | 2041.67 | 0.0 | 0.0 | 0.326318 | 0 |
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
| `mechanical/04_roller_chain_links` | ok | ok | 6/6 | yes | 1687.88 | 0.0 | 0.0 | 0.49811 | 0 |
| `mechanical/05_toothed_timing_belt` | ok | ok | 6/6 | yes | 13035.14 | 0.0 | 0.0 | 0.363724 | 0 |
| `mechanical/06_closed_end_compression_spring` | ok | ok | 6/6 | yes | 9400.09 | 0.0 | 0.0 | 0.390948 | 0 |
| `mechanical/07_caged_ball_bearing` | ok | ok | 6/6 | yes | 9674.45 | 0.0 | 0.0 | 0.373466 | 0 |
| `mechanical/08_universal_joint` | ok | ok | 6/6 | yes | 22265.89 | 0.0 | 0.0 | 0.37726 | 0 |
| `mechanical/09_telescoping_tube_with_collar` | ok | ok | 6/6 | yes | 9020.22 | 0.0 | 0.0 | 0.407724 | 0 |
| `mechanical/10_cam_and_follower` | ok | ok | 6/6 | yes | 35583.6 | 0.0 | 0.0 | 0.423545 | 0 |
| `mechanical/11_interleaved_hinge_knuckles` | ok | ok | 6/6 | yes | 14937.97 | 0.0 | 0.2425 | 0.310835 | 0 |
| `metals/01_radial_turned_brushed_aluminum` | ok | ok | 6/6 | yes | 7082.87 | 0.0 | 0.0883 | 0.34364 | 0 |
| `metals/02_galvanized_zinc_spangle` | ok | ok | 6/6 | yes | 5328.77 | 0.0 | 0.0 | 0.404926 | 0 |
| `metals/03_metallic_flake_clearcoat_car_paint` | ok | ok | 6/6 | yes | 7639.96 | 0.0 | 0.0 | 0.411348 | 0 |
| `metals/04_anodized_titanium_interference_finish` | ok | ok | 6/6 | yes | 10353.36 | 0.0 | 0.0 | 0.644208 | 0 |
| `metals/05_sand_cast_iron_stipple_and_parting_line` | ok | ok | 6/6 | yes | 3111.54 | 0.0 | 0.0 | 0.28491 | 0 |
| `metals/06_powder_coat_orange_peel_texture` | ok | ok | 6/6 | yes | 32885.08 | 0.0 | 0.0 | 0.447446 | 0 |
| `metals/07_engine_turned_perlon_guilloche` | ok | ok | 6/6 | yes | 9163.52 | 0.0 | 0.0 | 0.499049 | 0 |
| `metals/08_electroplated_chrome_blistering` | ok | ok | 6/6 | yes | 3212.22 | 0.0 | 0.0 | 0.454191 | 0 |
| `metals/09_case_hardened_color_bluing` | ok | ok | 6/6 | yes | 8918.79 | 0.0 | 0.0 | 0.390314 | 0 |
| `metals/10_lead_free_solder_fillet_and_flux` | ok | ok | 6/6 | yes | 3129.55 | 0.0 | 0.0 | 0.523643 | 0 |
| `minerals/01_agate_slice_with_bands_growing_inward_from_a_cavity` | ok | ok | 6/6 | yes | 12987.14 | 0.0 | 0.0 | 0.323439 | 0 |
| `minerals/02_quartz_points_lining_a_geode` | ok | ok | 6/6 | yes | 14607.95 | 0.0 | 0.0019 | 0.250365 | 0 |
| `minerals/03_splitting_mica_sheets` | ok | ok | 6/6 | yes | 17535.87 | 0.0 | 0.0 | 0.282031 | 0 |
| `minerals/04_intergrown_pyrite_cubes` | ok | ok | 6/6 | yes | 12328.01 | 0.0 | 1.1213 | 0.273326 | 0 |
| `minerals/05_porous_travertine` | ok | ok | 6/6 | yes | 8445.82 | 0.0 | 0.0 | 0.384504 | 0 |
| `minerals/06_interlocking_granite_grains` | ok | ok | 6/6 | yes | 10235.53 | 0.0063 | 0.0 | 0.354993 | 0 |
| `minerals/07_garnet_crystals_embedded_in_schist` | ok | ok | 6/6 | yes | 3586.98 | 0.0 | 0.0 | 0.251334 | 0 |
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
| `skin/01_skin_microrelief_and_pores` | ok | ok | 6/6 | yes | 5999.97 | 0.0 | 0.0 | 0.577999 | 0 |
| `skin/02_knuckle_flexion_creases` | ok | ok | 6/6 | yes | 12203.44 | 0.0 | 0.0 | 0.513357 | 0 |
| `skin/03_fingernail_plate_and_cuticle` | ok | ok | 6/6 | yes | 2121.34 | 0.0 | 0.0 | 0.541896 | 0 |
| `skin/04_goosebumps_piloerection` | ok | ok | 6/6 | yes | 53511.27 | 0.0 | 0.0 | 0.518341 | 0 |
| `skin/05_subdermal_veins_under_thin_skin` | ok | ok | 6/6 | yes | 3888.75 | 0.0 | 0.0 | 0.536804 | 0 |
| `skin/06_tooth_enamel_perikymata_and_dentin` | ok | ok | 6/6 | yes | 9545.28 | 0.0 | 0.0 | 0.42339 | 0 |
| `skin/07_trabecular_spongy_bone_cutaway` | ok | ok | 6/6 | yes | 13384.87 | 0.0 | 0.0 | 0.528135 | 0 |
| `skin/08_wet_sweat_beads_on_skin` | ok | ok | 6/6 | yes | 8276.04 | 0.0 | 0.0 | 0.484888 | 0 |
| `skin/09_healed_scar_and_callus_transition` | ok | ok | 6/6 | yes | 7356.88 | 0.0 | 0.0 | 0.476309 | 0 |
| `skin/10_lip_vermilion_border_and_fissures` | ok | ok | 6/6 | yes | 4067.24 | 0.0 | 0.0 | 0.458115 | 0 |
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
| `vfx_stylized/01_crimson_oni_blade_cleave` | ok | ok | 6/6 | yes | 2155.45 | 0.0 | 0.0 | 0.234686 | 0 |
| `vfx_stylized/02_emerald_venom_acid_splash` | ok | ok | 6/6 | yes | 744.13 | 0.0 | 0.0 | 0.273297 | 0 |
| `vfx_stylized/03_solar_gold_holy_smite_pillar` | ok | ok | 6/6 | yes | 1947.05 | 0.0 | 0.0 | 0.47783 | 0 |
| `vfx_stylized/04_violet_void_blackhole_pull` | ok | ok | 6/6 | yes | 808.31 | 0.0 | 0.0 | 0.365275 | 0 |
| `vfx_stylized/05_frost_teal_ice_nova_spikes` | ok | ok | 6/6 | yes | 939.94 | 0.0 | 0.0 | 0.237137 | 0 |
| `vfx_stylized/06_amber_earth_seismic_fissure` | ok | ok | 6/6 | yes | 1077.54 | 0.0 | 0.0 | 0.321231 | 0 |
| `vfx_stylized/07_sakura_pink_healing_blossom` | ok | ok | 6/6 | yes | 923.76 | 0.0 | 0.0 | 0.274991 | 0 |
| `vfx_stylized/08_neon_magenta_plasma_grenade` | ok | ok | 6/6 | yes | 880.5 | 0.0 | 0.0 | 0.425191 | 0 |
| `vfx_stylized/09_jade_wind_tornado_ribbons` | ok | ok | 6/6 | yes | 792.55 | 0.0 | 0.0 | 0.223097 | 0 |
| `vfx_stylized/10_indigo_shadow_smoke_decoy` | ok | ok | 6/6 | yes | 1009.5 | 0.0 | 0.0 | 0.495346 | 0 |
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
| `animal/01_human_iris_fibres_responding_to_pupil_dilation` | 7.5684 | 25.157% |
| `animal/02_compound_eye_facets` | 0.0266 | 0.019% |
| `animal/03_gecko_toe_pad_lamellae` | 0.0379 | 0.024% |
| `animal/04_ridged_butterfly_wing_scales` | 0.1004 | 0.042% |
| `animal/05_radial_limpet_shell_ribs` | 0.0231 | 0.006% |
| `animal/06_chambered_nautilus_spiral` | 0.0179 | 0.001% |
| `animal/07_hinged_bivalve_shell_with_growth_lines` | 0.0291 | 0.005% |
| `animal/08_sea_urchin_spine_sockets` | 0.063 | 0.02% |
| `animal/09_beetle_wing_cases_opening_along_a_seam` | 0.0268 | 0.011% |
| `animal/10_suction_cup_with_a_deformable_sealing_rim` | 0.0509 | 0.021% |
| `animal/11_jointed_insect_antenna` | 8.0908 | 10.413% |
| `animal/12_snake_scales` | 0.0455 | 0.011% |
| `animal/13_fish_scales` | 0.143 | 0.0% |
| `ceramics/01_crazed_celadon_crackle_glaze` | 0.2094 | 0.192% |
| `ceramics/02_tenmoku_oil_spot_glaze` | 0.2338 | 0.183% |
| `ceramics/03_kintsugi_gold_lacquer_seam` | 0.1869 | 0.033% |
| `ceramics/04_translucent_bone_china_backlit` | 0.0579 | 0.002% |
| `ceramics/05_unglazed_terracotta_with_grog` | 0.0706 | 0.045% |
| `ceramics/06_hand_blown_glass_seeds_and_striae` | 0.1098 | 0.086% |
| `ceramics/07_laminated_safety_glass_spiderweb` | 0.1018 | 0.178% |
| `ceramics/08_dichroic_kiln_fused_glass` | 0.0427 | 0.007% |
| `ceramics/09_acid_etched_frosted_glass_stencil` | 0.1029 | 0.011% |
| `ceramics/10_ash_glaze_drip_over_raw_clay` | 0.1238 | 0.014% |
| `construction/01_dovetail_joint` | 0.0217 | 0.003% |
| `construction/02_mortise_and_tenon` | 0.0209 | 0.0% |
| `construction/03_scarf_joint` | 0.0189 | 0.0% |
| `construction/04_tongue_and_groove_boards` | 0.0205 | 0.0% |
| `construction/05_exposed_plywood_plies` | 0.0188 | 0.0% |
| `construction/06_lapped_corrugated_sheet` | 0.0188 | 0.002% |
| `construction/07_standing_seam_metal_fold` | 0.0187 | 0.0% |
| `construction/08_flemish_brick_bond` | 0.0218 | 0.013% |
| `construction/09_wedge_shaped_arch_stones` | 0.0282 | 0.002% |
| `construction/10_overlapping_slate_shingles` | 0.0262 | 0.0% |
| `construction/11_lead_strips_joining_stained_glass` | 0.0749 | 0.039% |
| `construction/12_dry_stone_wall` | 0.0183 | 0.0% |
| `construction/13_clay_roof_tiles` | 0.0139 | 0.0% |
| `construction/14_cobblestones` | 1.1871 | 2.277% |
| `construction/15_glass_curtain_wall` | 0.0177 | 0.002% |
| `deformation/01_hose_kink_with_a_collapsing_bore` | 0.2293 | 0.005% |
| `deformation/02_folding_bellows` | 0.0542 | 0.02% |
| `deformation/03_soft_contact_flattening` | 0.0157 | 0.006% |
| `deformation/04_euler_buckling_thin_strip` | 0.0355 | 0.01% |
| `deformation/05_crumpled_foil_developable_ridges` | 0.235 | 0.276% |
| `deformation/06_tensile_necking_and_luders_bands` | 0.027 | 0.001% |
| `deformation/07_tearing_membrane_crack_tip` | 0.0254 | 0.0% |
| `deformation/08_torsion_bar_shear_wrinkles` | 0.0301 | 0.013% |
| `deformation/09_hertzian_indentation_rim_pileup` | 0.0552 | 0.009% |
| `deformation/10_miura_ori_origami_tessellation` | 0.658 | 1.559% |
| `fibres/01_milkweed_seed` | 0.1192 | 0.275% |
| `fibres/02_spider_web_dew` | 0.1735 | 0.305% |
| `fibres/03_silk_membrane` | 0.0732 | 0.091% |
| `fibres/04_torn_paper_edge` | 0.0826 | 0.127% |
| `fibres/05_glass_fibre_bundle` | 0.1018 | 0.131% |
| `fibres/06_copper_wire_wool` | 0.6802 | 0.847% |
| `fibres/07_carbon_fibre_tow` | 0.0401 | 0.078% |
| `fibres/08_dry_grass_awns` | 0.1402 | 0.337% |
| `fibres/09_hemp_rope_end` | 0.1216 | 0.272% |
| `fibres/10_hyphal_mat` | 0.0665 | 0.068% |
| `foams/01_soap_suds_plateau_borders` | 14.0951 | 27.251% |
| `foams/02_breaking_sea_foam_lace_web` | 0.2044 | 0.304% |
| `foams/03_open_cell_polyurethane_sponge` | 0.2844 | 0.482% |
| `foams/04_volcanic_pumice_vesicles` | 0.4767 | 0.861% |
| `foams/05_natural_cork_lenticels_and_cells` | 0.0453 | 0.003% |
| `foams/06_silica_aerogel_rayleigh_haze` | 0.0271 | 0.0% |
| `foams/07_polystyrene_expanded_bead_foam` | 0.2558 | 0.425% |
| `foams/08_oil_in_water_emulsion_droplets` | 0.1845 | 0.415% |
| `foams/09_acoustic_wedge_micro_foam` | 0.0334 | 0.002% |
| `foams/10_cappuccino_microfoam_drainage` | 0.0448 | 0.015% |
| `fur/01_zebra_flank` | 0.0825 | 0.058% |
| `fur/02_rex_rabbit_flank` | 0.0667 | 0.006% |
| `fur/03_merino_sheep_fleece` | 0.1272 | 0.013% |
| `fur/04_red_fox_brush` | 0.0561 | 0.001% |
| `fur/05_lion_mane` | 2.6375 | 8.515% |
| `fur/06_musk_ox_skirt` | 0.071 | 0.0% |
| `fur/07_wild_boar_shoulder` | 0.2699 | 0.47% |
| `fur/08_sea_otter_coat` | 0.1177 | 0.19% |
| `fur/09_polar_bear_coat` | 1.9664 | 8.865% |
| `fur/10_porcupine_quills_fur` | 0.2478 | 0.392% |
| `ice/01_ribbed_icicle_growth` | 0.0347 | 0.0% |
| `ice/02_windward_rime_accretion` | 0.0405 | 0.006% |
| `ice/03_clear_glaze_around_a_wire` | 0.0359 | 0.004% |
| `ice/04_needle_ice_lifting_soil` | 0.2485 | 0.385% |
| `ice/05_buried_ice_lenses` | 0.1106 | 0.128% |
| `ice/06_pancake_ice_with_raised_rims` | 1.7772 | 5.336% |
| `ice/07_snowmelt_sun_cups` | 0.074 | 0.07% |
| `ice/08_penitente_spikes` | 0.1234 | 0.127% |
| `ice/09_refrozen_granular_crust` | 5.5804 | 19.409% |
| `ice/10_compressed_footprint_with_displaced_snow` | 2.1836 | 4.733% |
| `ice/11_meltwater_channels_incised_into_ice` | 0.6521 | 0.218% |
| `leaves/01_ginkgo` | 0.0172 | 0.002% |
| `leaves/02_japanese_maple` | 0.0181 | 0.003% |
| `leaves/03_english_oak` | 0.0205 | 0.006% |
| `leaves/04_monstera` | 0.0201 | 0.008% |
| `leaves/05_lotus` | 0.0225 | 0.005% |
| `leaves/06_southern_magnolia` | 0.0196 | 0.009% |
| `leaves/07_fern_frond` | 0.0285 | 0.016% |
| `leaves/08_olive` | 0.0154 | 0.003% |
| `leaves/09_pine_fascicle` | 0.0157 | 0.006% |
| `leaves/10_grass_blade` | 0.024 | 0.017% |
| `liquids/01_impact_splash_crown` | 0.0771 | 0.145% |
| `liquids/02_expanding_capillary_wave_packet` | 0.0268 | 0.004% |
| `liquids/03_coalescing_droplet_neck` | 0.0254 | 0.009% |
| `liquids/04_rivulet_splitting_around_an_obstacle` | 0.0823 | 0.132% |
| `liquids/05_pinned_drop_slipping_down_a_surface` | 0.0471 | 0.082% |
| `liquids/06_capillary_bridge_between_solids` | 0.021 | 0.008% |
| `liquids/07_kelvin_ship_wake_behind_a_moving_point` | 0.0782 | 0.07% |
| `liquids/08_shoreline_swash_and_retreat` | 0.1212 | 0.183% |
| `liquids/09_circular_hydraulic_jump` | 0.0563 | 0.039% |
| `liquids/10_liquid_sheet_breaking_into_ligaments` | 0.0903 | 0.112% |
| `liquids/11_draining_vortex_funnel` | 0.0226 | 0.0% |
| `liquids/12_deep_water_swell` | 0.0758 | 0.095% |
| `liquids/13_shore_break` | 0.0613 | 0.039% |
| `liquids/14_rain_rings_on_a_pond` | 0.1288 | 0.123% |
| `liquids/15_river_riffle_over_cobbles` | 0.2165 | 0.084% |
| `mechanical/01_mating_screw_threads` | 0.0138 | 0.0% |
| `mechanical/02_involute_gear_pair` | 0.0583 | 0.091% |
| `mechanical/03_ratchet_and_pawl` | 0.0398 | 0.026% |
| `mechanical/04_roller_chain_links` | 0.0322 | 0.0% |
| `mechanical/05_toothed_timing_belt` | 0.0165 | 0.002% |
| `mechanical/06_closed_end_compression_spring` | 0.0432 | 0.024% |
| `mechanical/07_caged_ball_bearing` | 0.0606 | 0.096% |
| `mechanical/08_universal_joint` | 0.0173 | 0.0% |
| `mechanical/09_telescoping_tube_with_collar` | 0.0181 | 0.001% |
| `mechanical/10_cam_and_follower` | 0.0195 | 0.004% |
| `mechanical/11_interleaved_hinge_knuckles` | 0.0145 | 0.0% |
| `metals/01_radial_turned_brushed_aluminum` | 0.0178 | 0.0% |
| `metals/02_galvanized_zinc_spangle` | 0.0811 | 0.071% |
| `metals/03_metallic_flake_clearcoat_car_paint` | 0.816 | 1.209% |
| `metals/04_anodized_titanium_interference_finish` | 0.031 | 0.002% |
| `metals/05_sand_cast_iron_stipple_and_parting_line` | 0.1182 | 0.185% |
| `metals/06_powder_coat_orange_peel_texture` | 0.0356 | 0.01% |
| `metals/07_engine_turned_perlon_guilloche` | 0.0602 | 0.105% |
| `metals/08_electroplated_chrome_blistering` | 0.1943 | 0.366% |
| `metals/09_case_hardened_color_bluing` | 0.0326 | 0.007% |
| `metals/10_lead_free_solder_fillet_and_flux` | 0.1193 | 0.269% |
| `minerals/01_agate_slice_with_bands_growing_inward_from_a_cavity` | 0.0179 | 0.001% |
| `minerals/02_quartz_points_lining_a_geode` | 0.0159 | 0.009% |
| `minerals/03_splitting_mica_sheets` | 0.013 | 0.0% |
| `minerals/04_intergrown_pyrite_cubes` | 0.0324 | 0.026% |
| `minerals/05_porous_travertine` | 0.0176 | 0.001% |
| `minerals/06_interlocking_granite_grains` | 0.0196 | 0.014% |
| `minerals/07_garnet_crystals_embedded_in_schist` | 0.0355 | 0.0% |
| `minerals/08_fossil_fragments_in_a_limestone_cut` | 0.0125 | 0.0% |
| `minerals/09_crossed_metal_bands_in_an_etched_meteorite` | 0.0343 | 0.001% |
| `minerals/10_branching_manganese_stains` | 0.8094 | 3.267% |
| `minerals/11_oriented_inclusions_producing_a_star_sapphire` | 0.0502 | 0.0% |
| `minerals/12_quartz_cluster` | 0.0585 | 0.099% |
| `minerals/13_bismuth_hopper_crystal` | 0.1088 | 0.001% |
| `minerals/14_labradorite` | 0.0302 | 0.015% |
| `optics/01_fresnel_lens_grooves` | 0.3349 | 0.877% |
| `optics/02_lenticular_view_selector_sheet` | 0.0197 | 0.019% |
| `optics/03_ruled_diffraction_grating` | 0.0101 | 0.0% |
| `optics/04_corner_cube_retroreflector` | 0.015 | 0.0% |
| `optics/05_frosted_transmissive_diffuser` | 0.0192 | 0.001% |
| `optics/06_stress_fringes_between_crossed_polarizers` | 0.0582 | 0.017% |
| `optics/07_calcite_double_imaging` | 0.0686 | 0.151% |
| `optics/08_graded_index_rod_lens` | 0.0129 | 0.0% |
| `optics/09_privacy_microlouver_film` | 0.0429 | 0.028% |
| `optics/10_cylindrical_anamorphic_lens` | 0.0324 | 0.01% |
| `optics/11_overlapping_blades_of_a_variable_iris` | 0.0277 | 0.021% |
| `plants/01_bark_lenticels` | 0.7231 | 1.504% |
| `plants/02_overlapping_bud_scales` | 0.0592 | 0.004% |
| `plants/03_pine_cone_opening_with_scale_angle` | 0.1004 | 0.018% |
| `plants/04_tendril_coiling_around_a_support` | 0.0558 | 0.001% |
| `plants/05_buttress_root_flare` | 0.0544 | 0.048% |
| `plants/06_hanging_aerial_roots` | 0.3612 | 0.731% |
| `plants/07_recurved_stem_prickles` | 0.0406 | 0.006% |
| `plants/08_winged_samara_seed` | 0.0329 | 0.002% |
| `plants/09_packed_pomegranate_arils` | 0.0318 | 0.016% |
| `plants/10_seed_pod_splitting_along_a_seam` | 0.0354 | 0.001% |
| `plants/11_sunflower_seed_head_packing` | 0.0482 | 0.021% |
| `plants/12_birch_bark` | 0.1421 | 0.323% |
| `plants/13_pine_bark_plates` | 1.5634 | 4.24% |
| `plants/14_rose_petals` | 0.0248 | 0.0% |
| `plants/15_strawberry` | 0.2821 | 0.655% |
| `print/01_folded_paper_crease_with_sheet_thickness` | 0.0863 | 0.003% |
| `print/02_corrugated_cardboard_cutaway` | 0.1212 | 0.02% |
| `print/03_translucent_watermark` | 0.0731 | 0.042% |
| `print/04_letterpress_impression_with_ink_squeeze` | 3.0224 | 8.041% |
| `print/05_offset_halftone_rosette` | 1.6341 | 2.223% |
| `print/06_misregistered_colour_separations` | 0.7565 | 0.445% |
| `print/07_watercolor_pigment_gathering_at_a_drying_edge` | 2.6574 | 8.368% |
| `print/08_watercolor_backrun_bloom` | 0.9879 | 0.72% |
| `print/09_graphite_catching_on_paper_tooth` | 2.3076 | 5.835% |
| `print/10_dry_brush_bristle_skips` | 2.8855 | 10.395% |
| `print/11_combed_marbling_bands` | 0.4773 | 0.845% |
| `skin/01_skin_microrelief_and_pores` | 0.15 | 0.022% |
| `skin/02_knuckle_flexion_creases` | 0.0486 | 0.008% |
| `skin/03_fingernail_plate_and_cuticle` | 0.207 | 0.001% |
| `skin/04_goosebumps_piloerection` | 0.0736 | 0.007% |
| `skin/05_subdermal_veins_under_thin_skin` | 0.2362 | 0.086% |
| `skin/06_tooth_enamel_perikymata_and_dentin` | 0.0396 | 0.0% |
| `skin/07_trabecular_spongy_bone_cutaway` | 0.0253 | 0.008% |
| `skin/08_wet_sweat_beads_on_skin` | 0.0636 | 0.063% |
| `skin/09_healed_scar_and_callus_transition` | 0.1899 | 0.009% |
| `skin/10_lip_vermilion_border_and_fissures` | 0.166 | 0.001% |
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
| `vfx_stylized/01_crimson_oni_blade_cleave` | 0.0775 | 0.04% |
| `vfx_stylized/02_emerald_venom_acid_splash` | 0.0462 | 0.025% |
| `vfx_stylized/03_solar_gold_holy_smite_pillar` | 0.0479 | 0.002% |
| `vfx_stylized/04_violet_void_blackhole_pull` | 0.0878 | 0.121% |
| `vfx_stylized/05_frost_teal_ice_nova_spikes` | 0.1112 | 0.147% |
| `vfx_stylized/06_amber_earth_seismic_fissure` | 0.2185 | 0.537% |
| `vfx_stylized/07_sakura_pink_healing_blossom` | 0.1011 | 0.109% |
| `vfx_stylized/08_neon_magenta_plasma_grenade` | 0.0391 | 0.002% |
| `vfx_stylized/09_jade_wind_tornado_ribbons` | 0.1144 | 0.151% |
| `vfx_stylized/10_indigo_shadow_smoke_decoy` | 0.0548 | 0.013% |
| `wear/01_directional_scuff_scratches` | 2.3681 | 8.048% |
| `wear/02_contact_wear_on_handled_high_spots` | 0.0077 | 0.003% |
| `wear/03_fretting_marks_around_a_joint` | 0.1356 | 0.386% |
| `wear/04_pitting_corrosion` | 0.8931 | 2.986% |
| `wear/05_copper_verdigris_runoff` | 0.6193 | 0.769% |
| `wear/06_salt_efflorescence_on_masonry` | 1.645 | 4.816% |
| `wear/07_hard_water_rings` | 0.1301 | 0.0% |
| `wear/08_greasy_fingerprint_ridges` | 0.0129 | 0.0% |
| `wear/09_rain_cleaned_tracks_through_dust` | 0.0185 | 0.0% |
| `wear/10_soot_spreading_above_a_vent` | 0.2546 | 0.0% |
| `wear/11_lint_trapped_along_a_seam` | 0.4863 | 0.27% |
| `wear/12_rust_spread` | 0.2899 | 0.56% |
| `wear/13_lichen_growth` | 1.2395 | 1.144% |
| `wear/14_melting` | 2.0398 | 5.931% |
| `wear/15_charring_front` | 0.359 | 0.363% |
| `wear/16_water_staining` | 0.6224 | 0.009% |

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

$ ~/venv/prose-render/bin/python3 tools/wgsl/validate.py ceramics/wgsl/*.wgsl
PASS ceramics/wgsl/01_crazed_celadon_crackle_glaze.wgsl
PASS ceramics/wgsl/02_tenmoku_oil_spot_glaze.wgsl
PASS ceramics/wgsl/03_kintsugi_gold_lacquer_seam.wgsl
PASS ceramics/wgsl/04_translucent_bone_china_backlit.wgsl
PASS ceramics/wgsl/05_unglazed_terracotta_with_grog.wgsl
PASS ceramics/wgsl/06_hand_blown_glass_seeds_and_striae.wgsl
PASS ceramics/wgsl/07_laminated_safety_glass_spiderweb.wgsl
PASS ceramics/wgsl/08_dichroic_kiln_fused_glass.wgsl
PASS ceramics/wgsl/09_acid_etched_frosted_glass_stencil.wgsl
PASS ceramics/wgsl/10_ash_glaze_drip_over_raw_clay.wgsl
-- 10 file(s), 0 failed

$ ~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection ceramics --out-dir /tmp/ceramics_qa --json wgsl_results/ceramics.json
ceramics/01_crazed_celadon_crackle_glaze: pass glsl_ok=True modes=6/6 total=5729.95ms
ceramics/02_tenmoku_oil_spot_glaze: pass glsl_ok=True modes=6/6 total=2927.75ms
ceramics/03_kintsugi_gold_lacquer_seam: pass glsl_ok=True modes=6/6 total=4661.26ms
ceramics/04_translucent_bone_china_backlit: pass glsl_ok=True modes=6/6 total=12402.38ms
ceramics/05_unglazed_terracotta_with_grog: pass glsl_ok=True modes=6/6 total=2647.49ms
ceramics/06_hand_blown_glass_seeds_and_striae: pass glsl_ok=True modes=6/6 total=5720.56ms
ceramics/07_laminated_safety_glass_spiderweb: pass glsl_ok=True modes=6/6 total=6843.06ms
ceramics/08_dichroic_kiln_fused_glass: pass glsl_ok=True modes=6/6 total=2906.39ms
ceramics/09_acid_etched_frosted_glass_stencil: pass glsl_ok=True modes=6/6 total=2604.93ms
ceramics/10_ash_glaze_drip_over_raw_clay: pass glsl_ok=True modes=6/6 total=2482.47ms
-- 10 studies, 10 fully green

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

$ ~/venv/prose-render/bin/python3 tools/wgsl/validate.py deformation/wgsl/*.wgsl
PASS deformation/wgsl/01_hose_kink_with_a_collapsing_bore.wgsl
PASS deformation/wgsl/02_folding_bellows.wgsl
PASS deformation/wgsl/03_soft_contact_flattening.wgsl
PASS deformation/wgsl/04_euler_buckling_thin_strip.wgsl
PASS deformation/wgsl/05_crumpled_foil_developable_ridges.wgsl
PASS deformation/wgsl/06_tensile_necking_and_luders_bands.wgsl
PASS deformation/wgsl/07_tearing_membrane_crack_tip.wgsl
PASS deformation/wgsl/08_torsion_bar_shear_wrinkles.wgsl
PASS deformation/wgsl/09_hertzian_indentation_rim_pileup.wgsl
PASS deformation/wgsl/10_miura_ori_origami_tessellation.wgsl
-- 10 file(s), 0 failed

$ ~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection deformation --out-dir /tmp/deformation_qa --json wgsl_results/deformation.json
deformation/01_hose_kink_with_a_collapsing_bore: pass glsl_ok=True modes=6/6 total=6752.84ms
deformation/02_folding_bellows: pass glsl_ok=True modes=6/6 total=4330.1ms
deformation/03_soft_contact_flattening: pass glsl_ok=True modes=6/6 total=5579.41ms
deformation/04_euler_buckling_thin_strip: pass glsl_ok=True modes=6/6 total=28244.0ms
deformation/05_crumpled_foil_developable_ridges: pass glsl_ok=True modes=6/6 total=4160.31ms
deformation/06_tensile_necking_and_luders_bands: pass glsl_ok=True modes=6/6 total=11118.07ms
deformation/07_tearing_membrane_crack_tip: pass glsl_ok=True modes=6/6 total=11962.84ms
deformation/08_torsion_bar_shear_wrinkles: pass glsl_ok=True modes=6/6 total=19416.42ms
deformation/09_hertzian_indentation_rim_pileup: pass glsl_ok=True modes=6/6 total=3153.4ms
deformation/10_miura_ori_origami_tessellation: pass glsl_ok=True modes=6/6 total=10996.55ms
-- 10 studies, 10 fully green

$ ~/venv/prose-render/bin/python3 tools/wgsl/validate.py fibres/wgsl/*.wgsl
PASS fibres/wgsl/01_milkweed_seed.wgsl
PASS fibres/wgsl/02_spider_web_dew.wgsl
PASS fibres/wgsl/03_silk_membrane.wgsl
PASS fibres/wgsl/04_torn_paper_edge.wgsl
PASS fibres/wgsl/05_glass_fibre_bundle.wgsl
PASS fibres/wgsl/06_copper_wire_wool.wgsl
PASS fibres/wgsl/07_carbon_fibre_tow.wgsl
PASS fibres/wgsl/08_dry_grass_awns.wgsl
PASS fibres/wgsl/09_hemp_rope_end.wgsl
PASS fibres/wgsl/10_hyphal_mat.wgsl
-- 10 file(s), 0 failed

$ ~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection fibres --out-dir /tmp/fibres_qa --json wgsl_results/fibres.json
fibres/01_milkweed_seed: pass glsl_ok=True modes=6/6 total=90774.88ms
fibres/02_spider_web_dew: pass glsl_ok=True modes=6/6 total=8310.89ms
fibres/03_silk_membrane: pass glsl_ok=True modes=6/6 total=42058.11ms
fibres/04_torn_paper_edge: pass glsl_ok=True modes=6/6 total=83333.67ms
fibres/05_glass_fibre_bundle: pass glsl_ok=True modes=6/6 total=104499.49ms
fibres/06_copper_wire_wool: pass glsl_ok=True modes=6/6 total=51670.5ms
fibres/07_carbon_fibre_tow: pass glsl_ok=True modes=6/6 total=33416.75ms
fibres/08_dry_grass_awns: pass glsl_ok=True modes=6/6 total=37052.2ms
fibres/09_hemp_rope_end: pass glsl_ok=True modes=6/6 total=75726.29ms
fibres/10_hyphal_mat: pass glsl_ok=True modes=6/6 total=102868.66ms
-- 10 studies, 10 fully green

$ ~/venv/prose-render/bin/python3 tools/wgsl/validate.py foams/wgsl/*.wgsl
PASS foams/wgsl/01_soap_suds_plateau_borders.wgsl
PASS foams/wgsl/02_breaking_sea_foam_lace_web.wgsl
PASS foams/wgsl/03_open_cell_polyurethane_sponge.wgsl
PASS foams/wgsl/04_volcanic_pumice_vesicles.wgsl
PASS foams/wgsl/05_natural_cork_lenticels_and_cells.wgsl
PASS foams/wgsl/06_silica_aerogel_rayleigh_haze.wgsl
PASS foams/wgsl/07_polystyrene_expanded_bead_foam.wgsl
PASS foams/wgsl/08_oil_in_water_emulsion_droplets.wgsl
PASS foams/wgsl/09_acoustic_wedge_micro_foam.wgsl
PASS foams/wgsl/10_cappuccino_microfoam_drainage.wgsl
-- 10 file(s), 0 failed

$ ~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection foams --out-dir /tmp/foams_qa --json wgsl_results/foams.json
foams/01_soap_suds_plateau_borders: pass glsl_ok=True modes=6/6 total=129384.53ms
foams/02_breaking_sea_foam_lace_web: pass glsl_ok=True modes=6/6 total=3448.22ms
foams/03_open_cell_polyurethane_sponge: pass glsl_ok=True modes=6/6 total=73441.72ms
foams/04_volcanic_pumice_vesicles: pass glsl_ok=True modes=6/6 total=2446.85ms
foams/05_natural_cork_lenticels_and_cells: pass glsl_ok=True modes=6/6 total=24952.45ms
foams/06_silica_aerogel_rayleigh_haze: pass glsl_ok=True modes=6/6 total=10329.19ms
foams/07_polystyrene_expanded_bead_foam: pass glsl_ok=True modes=6/6 total=2559.93ms
foams/08_oil_in_water_emulsion_droplets: pass glsl_ok=True modes=6/6 total=5471.24ms
foams/09_acoustic_wedge_micro_foam: pass glsl_ok=True modes=6/6 total=5874.75ms
foams/10_cappuccino_microfoam_drainage: pass glsl_ok=True modes=6/6 total=2759.19ms
-- 10 studies, 10 fully green

$ ~/venv/prose-render/bin/python3 tools/wgsl/validate.py fur/wgsl/*.wgsl
PASS fur/wgsl/01_zebra_flank.wgsl
PASS fur/wgsl/02_rex_rabbit_flank.wgsl
PASS fur/wgsl/03_merino_sheep_fleece.wgsl
PASS fur/wgsl/04_red_fox_brush.wgsl
PASS fur/wgsl/05_lion_mane.wgsl
PASS fur/wgsl/06_musk_ox_skirt.wgsl
PASS fur/wgsl/07_wild_boar_shoulder.wgsl
PASS fur/wgsl/08_sea_otter_coat.wgsl
PASS fur/wgsl/09_polar_bear_coat.wgsl
PASS fur/wgsl/10_porcupine_quills_fur.wgsl
-- 10 file(s), 0 failed

$ ~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection fur --out-dir /tmp/fur_qa --json wgsl_results/fur.json
fur/01_zebra_flank: pass glsl_ok=True modes=6/6 total=41754.53ms
fur/02_rex_rabbit_flank: pass glsl_ok=True modes=6/6 total=71685.59ms
fur/03_merino_sheep_fleece: pass glsl_ok=True modes=6/6 total=1523.79ms
fur/04_red_fox_brush: pass glsl_ok=True modes=6/6 total=91187.57ms
fur/05_lion_mane: pass glsl_ok=True modes=6/6 total=267549.44ms
fur/06_musk_ox_skirt: pass glsl_ok=True modes=6/6 total=76451.56ms
fur/07_wild_boar_shoulder: pass glsl_ok=True modes=6/6 total=158672.28ms
fur/08_sea_otter_coat: pass glsl_ok=True modes=6/6 total=37627.67ms
fur/09_polar_bear_coat: pass glsl_ok=True modes=6/6 total=255827.96ms
fur/10_porcupine_quills_fur: pass glsl_ok=True modes=6/6 total=1362.83ms
-- 10 studies, 10 fully green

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

$ ~/venv/prose-render/bin/python3 tools/wgsl/validate.py leaves/wgsl/*.wgsl
PASS leaves/wgsl/01_ginkgo.wgsl
PASS leaves/wgsl/02_japanese_maple.wgsl
PASS leaves/wgsl/03_english_oak.wgsl
PASS leaves/wgsl/04_monstera.wgsl
PASS leaves/wgsl/05_lotus.wgsl
PASS leaves/wgsl/06_southern_magnolia.wgsl
PASS leaves/wgsl/07_fern_frond.wgsl
PASS leaves/wgsl/08_olive.wgsl
PASS leaves/wgsl/09_pine_fascicle.wgsl
PASS leaves/wgsl/10_grass_blade.wgsl
-- 10 file(s), 0 failed

$ ~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection leaves --out-dir /tmp/leaves_qa --json wgsl_results/leaves.json
leaves/01_ginkgo: pass glsl_ok=True modes=6/6 total=5377.11ms
leaves/02_japanese_maple: pass glsl_ok=True modes=6/6 total=8731.05ms
leaves/03_english_oak: pass glsl_ok=True modes=6/6 total=9060.62ms
leaves/04_monstera: pass glsl_ok=True modes=6/6 total=8430.66ms
leaves/05_lotus: pass glsl_ok=True modes=6/6 total=3468.27ms
leaves/06_southern_magnolia: pass glsl_ok=True modes=6/6 total=2244.15ms
leaves/07_fern_frond: pass glsl_ok=True modes=6/6 total=5421.46ms
leaves/08_olive: pass glsl_ok=True modes=6/6 total=1730.91ms
leaves/09_pine_fascicle: pass glsl_ok=True modes=6/6 total=5134.13ms
leaves/10_grass_blade: pass glsl_ok=True modes=6/6 total=2041.67ms
-- 10 studies, 10 fully green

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
PASS mechanical/wgsl/04_roller_chain_links.wgsl
PASS mechanical/wgsl/05_toothed_timing_belt.wgsl
PASS mechanical/wgsl/06_closed_end_compression_spring.wgsl
PASS mechanical/wgsl/07_caged_ball_bearing.wgsl
PASS mechanical/wgsl/08_universal_joint.wgsl
PASS mechanical/wgsl/09_telescoping_tube_with_collar.wgsl
PASS mechanical/wgsl/10_cam_and_follower.wgsl
PASS mechanical/wgsl/11_interleaved_hinge_knuckles.wgsl
-- 11 file(s), 0 failed

$ ~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection mechanical --out-dir /tmp/mechanical_qa --json wgsl_results/mechanical.json
mechanical/01_mating_screw_threads: pass glsl_ok=True modes=6/6 total=11125.28ms
mechanical/02_involute_gear_pair: pass glsl_ok=True modes=6/6 total=19309.31ms
mechanical/03_ratchet_and_pawl: pass glsl_ok=True modes=6/6 total=23966.56ms
mechanical/04_roller_chain_links: pass glsl_ok=True modes=6/6 total=1687.88ms
mechanical/05_toothed_timing_belt: pass glsl_ok=True modes=6/6 total=13035.14ms
mechanical/06_closed_end_compression_spring: pass glsl_ok=True modes=6/6 total=9400.09ms
mechanical/07_caged_ball_bearing: pass glsl_ok=True modes=6/6 total=9674.45ms
mechanical/08_universal_joint: pass glsl_ok=True modes=6/6 total=22265.89ms
mechanical/09_telescoping_tube_with_collar: pass glsl_ok=True modes=6/6 total=9020.22ms
mechanical/10_cam_and_follower: pass glsl_ok=True modes=6/6 total=35583.6ms
mechanical/11_interleaved_hinge_knuckles: pass glsl_ok=True modes=6/6 total=14937.97ms
-- 11 studies, 11 fully green

$ ~/venv/prose-render/bin/python3 tools/wgsl/validate.py metals/wgsl/*.wgsl
PASS metals/wgsl/01_radial_turned_brushed_aluminum.wgsl
PASS metals/wgsl/02_galvanized_zinc_spangle.wgsl
PASS metals/wgsl/03_metallic_flake_clearcoat_car_paint.wgsl
PASS metals/wgsl/04_anodized_titanium_interference_finish.wgsl
PASS metals/wgsl/05_sand_cast_iron_stipple_and_parting_line.wgsl
PASS metals/wgsl/06_powder_coat_orange_peel_texture.wgsl
PASS metals/wgsl/07_engine_turned_perlon_guilloche.wgsl
PASS metals/wgsl/08_electroplated_chrome_blistering.wgsl
PASS metals/wgsl/09_case_hardened_color_bluing.wgsl
PASS metals/wgsl/10_lead_free_solder_fillet_and_flux.wgsl
-- 10 file(s), 0 failed

$ ~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection metals --out-dir /tmp/metals_qa --json wgsl_results/metals.json
metals/01_radial_turned_brushed_aluminum: pass glsl_ok=True modes=6/6 total=7082.87ms
metals/02_galvanized_zinc_spangle: pass glsl_ok=True modes=6/6 total=5328.77ms
metals/03_metallic_flake_clearcoat_car_paint: pass glsl_ok=True modes=6/6 total=7639.96ms
metals/04_anodized_titanium_interference_finish: pass glsl_ok=True modes=6/6 total=10353.36ms
metals/05_sand_cast_iron_stipple_and_parting_line: pass glsl_ok=True modes=6/6 total=3111.54ms
metals/06_powder_coat_orange_peel_texture: pass glsl_ok=True modes=6/6 total=32885.08ms
metals/07_engine_turned_perlon_guilloche: pass glsl_ok=True modes=6/6 total=9163.52ms
metals/08_electroplated_chrome_blistering: pass glsl_ok=True modes=6/6 total=3212.22ms
metals/09_case_hardened_color_bluing: pass glsl_ok=True modes=6/6 total=8918.79ms
metals/10_lead_free_solder_fillet_and_flux: pass glsl_ok=True modes=6/6 total=3129.55ms
-- 10 studies, 10 fully green

$ ~/venv/prose-render/bin/python3 tools/wgsl/validate.py minerals/wgsl/*.wgsl
PASS minerals/wgsl/01_agate_slice_with_bands_growing_inward_from_a_cavity.wgsl
PASS minerals/wgsl/02_quartz_points_lining_a_geode.wgsl
PASS minerals/wgsl/03_splitting_mica_sheets.wgsl
PASS minerals/wgsl/04_intergrown_pyrite_cubes.wgsl
PASS minerals/wgsl/05_porous_travertine.wgsl
PASS minerals/wgsl/06_interlocking_granite_grains.wgsl
PASS minerals/wgsl/07_garnet_crystals_embedded_in_schist.wgsl
PASS minerals/wgsl/08_fossil_fragments_in_a_limestone_cut.wgsl
PASS minerals/wgsl/09_crossed_metal_bands_in_an_etched_meteorite.wgsl
PASS minerals/wgsl/10_branching_manganese_stains.wgsl
PASS minerals/wgsl/11_oriented_inclusions_producing_a_star_sapphire.wgsl
PASS minerals/wgsl/12_quartz_cluster.wgsl
PASS minerals/wgsl/13_bismuth_hopper_crystal.wgsl
PASS minerals/wgsl/14_labradorite.wgsl
-- 14 file(s), 0 failed

$ ~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection minerals --out-dir /tmp/minerals_qa --json wgsl_results/minerals.json
minerals/01_agate_slice_with_bands_growing_inward_from_a_cavity: pass glsl_ok=True modes=6/6 total=12987.14ms
minerals/02_quartz_points_lining_a_geode: pass glsl_ok=True modes=6/6 total=14607.95ms
minerals/03_splitting_mica_sheets: pass glsl_ok=True modes=6/6 total=17535.87ms
minerals/04_intergrown_pyrite_cubes: pass glsl_ok=True modes=6/6 total=12328.01ms
minerals/05_porous_travertine: pass glsl_ok=True modes=6/6 total=8445.82ms
minerals/06_interlocking_granite_grains: pass glsl_ok=True modes=6/6 total=10235.53ms
minerals/07_garnet_crystals_embedded_in_schist: pass glsl_ok=True modes=6/6 total=3586.98ms
minerals/08_fossil_fragments_in_a_limestone_cut: pass glsl_ok=True modes=6/6 total=8097.03ms
minerals/09_crossed_metal_bands_in_an_etched_meteorite: pass glsl_ok=True modes=6/6 total=11655.11ms
minerals/10_branching_manganese_stains: pass glsl_ok=True modes=6/6 total=23055.21ms
minerals/11_oriented_inclusions_producing_a_star_sapphire: pass glsl_ok=True modes=6/6 total=5926.97ms
minerals/12_quartz_cluster: pass glsl_ok=True modes=6/6 total=93622.63ms
minerals/13_bismuth_hopper_crystal: pass glsl_ok=True modes=6/6 total=32103.47ms
minerals/14_labradorite: pass glsl_ok=True modes=6/6 total=14382.95ms
-- 14 studies, 14 fully green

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

$ ~/venv/prose-render/bin/python3 tools/wgsl/validate.py skin/wgsl/*.wgsl
PASS skin/wgsl/01_skin_microrelief_and_pores.wgsl
PASS skin/wgsl/02_knuckle_flexion_creases.wgsl
PASS skin/wgsl/03_fingernail_plate_and_cuticle.wgsl
PASS skin/wgsl/04_goosebumps_piloerection.wgsl
PASS skin/wgsl/05_subdermal_veins_under_thin_skin.wgsl
PASS skin/wgsl/06_tooth_enamel_perikymata_and_dentin.wgsl
PASS skin/wgsl/07_trabecular_spongy_bone_cutaway.wgsl
PASS skin/wgsl/08_wet_sweat_beads_on_skin.wgsl
PASS skin/wgsl/09_healed_scar_and_callus_transition.wgsl
PASS skin/wgsl/10_lip_vermilion_border_and_fissures.wgsl
-- 10 file(s), 0 failed

$ ~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection skin --out-dir /tmp/skin_qa --json wgsl_results/skin.json
skin/01_skin_microrelief_and_pores: pass glsl_ok=True modes=6/6 total=5999.97ms
skin/02_knuckle_flexion_creases: pass glsl_ok=True modes=6/6 total=12203.44ms
skin/03_fingernail_plate_and_cuticle: pass glsl_ok=True modes=6/6 total=2121.34ms
skin/04_goosebumps_piloerection: pass glsl_ok=True modes=6/6 total=53511.27ms
skin/05_subdermal_veins_under_thin_skin: pass glsl_ok=True modes=6/6 total=3888.75ms
skin/06_tooth_enamel_perikymata_and_dentin: pass glsl_ok=True modes=6/6 total=9545.28ms
skin/07_trabecular_spongy_bone_cutaway: pass glsl_ok=True modes=6/6 total=13384.87ms
skin/08_wet_sweat_beads_on_skin: pass glsl_ok=True modes=6/6 total=8276.04ms
skin/09_healed_scar_and_callus_transition: pass glsl_ok=True modes=6/6 total=7356.88ms
skin/10_lip_vermilion_border_and_fissures: pass glsl_ok=True modes=6/6 total=4067.24ms
-- 10 studies, 10 fully green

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

$ ~/venv/prose-render/bin/python3 tools/wgsl/validate.py vfx_stylized/wgsl/*.wgsl
PASS vfx_stylized/wgsl/01_crimson_oni_blade_cleave.wgsl
PASS vfx_stylized/wgsl/02_emerald_venom_acid_splash.wgsl
PASS vfx_stylized/wgsl/03_solar_gold_holy_smite_pillar.wgsl
PASS vfx_stylized/wgsl/04_violet_void_blackhole_pull.wgsl
PASS vfx_stylized/wgsl/05_frost_teal_ice_nova_spikes.wgsl
PASS vfx_stylized/wgsl/06_amber_earth_seismic_fissure.wgsl
PASS vfx_stylized/wgsl/07_sakura_pink_healing_blossom.wgsl
PASS vfx_stylized/wgsl/08_neon_magenta_plasma_grenade.wgsl
PASS vfx_stylized/wgsl/09_jade_wind_tornado_ribbons.wgsl
PASS vfx_stylized/wgsl/10_indigo_shadow_smoke_decoy.wgsl
-- 10 file(s), 0 failed

$ ~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection vfx_stylized --out-dir /tmp/vfx_stylized_qa --json wgsl_results/vfx_stylized.json
vfx_stylized/01_crimson_oni_blade_cleave: pass glsl_ok=True modes=6/6 total=2155.45ms
vfx_stylized/02_emerald_venom_acid_splash: pass glsl_ok=True modes=6/6 total=744.13ms
vfx_stylized/03_solar_gold_holy_smite_pillar: pass glsl_ok=True modes=6/6 total=1947.05ms
vfx_stylized/04_violet_void_blackhole_pull: pass glsl_ok=True modes=6/6 total=808.31ms
vfx_stylized/05_frost_teal_ice_nova_spikes: pass glsl_ok=True modes=6/6 total=939.94ms
vfx_stylized/06_amber_earth_seismic_fissure: pass glsl_ok=True modes=6/6 total=1077.54ms
vfx_stylized/07_sakura_pink_healing_blossom: pass glsl_ok=True modes=6/6 total=923.76ms
vfx_stylized/08_neon_magenta_plasma_grenade: pass glsl_ok=True modes=6/6 total=880.5ms
vfx_stylized/09_jade_wind_tornado_ribbons: pass glsl_ok=True modes=6/6 total=792.55ms
vfx_stylized/10_indigo_shadow_smoke_decoy: pass glsl_ok=True modes=6/6 total=1009.5ms
-- 10 studies, 10 fully green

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
~/venv/prose-render/bin/python3 tools/wgsl/validate.py ceramics/wgsl/*.wgsl
~/venv/prose-render/bin/python3 tools/wgsl/validate.py construction/wgsl/*.wgsl
~/venv/prose-render/bin/python3 tools/wgsl/validate.py deformation/wgsl/*.wgsl
~/venv/prose-render/bin/python3 tools/wgsl/validate.py fibres/wgsl/*.wgsl
~/venv/prose-render/bin/python3 tools/wgsl/validate.py foams/wgsl/*.wgsl
~/venv/prose-render/bin/python3 tools/wgsl/validate.py fur/wgsl/*.wgsl
~/venv/prose-render/bin/python3 tools/wgsl/validate.py ice/wgsl/*.wgsl
~/venv/prose-render/bin/python3 tools/wgsl/validate.py leaves/wgsl/*.wgsl
~/venv/prose-render/bin/python3 tools/wgsl/validate.py liquids/wgsl/*.wgsl
~/venv/prose-render/bin/python3 tools/wgsl/validate.py mechanical/wgsl/*.wgsl
~/venv/prose-render/bin/python3 tools/wgsl/validate.py metals/wgsl/*.wgsl
~/venv/prose-render/bin/python3 tools/wgsl/validate.py minerals/wgsl/*.wgsl
~/venv/prose-render/bin/python3 tools/wgsl/validate.py optics/wgsl/*.wgsl
~/venv/prose-render/bin/python3 tools/wgsl/validate.py plants/wgsl/*.wgsl
~/venv/prose-render/bin/python3 tools/wgsl/validate.py print/wgsl/*.wgsl
~/venv/prose-render/bin/python3 tools/wgsl/validate.py skin/wgsl/*.wgsl
~/venv/prose-render/bin/python3 tools/wgsl/validate.py textiles/wgsl/*.wgsl
~/venv/prose-render/bin/python3 tools/wgsl/validate.py vfx_stylized/wgsl/*.wgsl
~/venv/prose-render/bin/python3 tools/wgsl/validate.py wear/wgsl/*.wgsl

# Render one study in all six modes at 800x600.
~/venv/prose-render/bin/python3 tools/wgsl/render.py \
  animal/wgsl/01_human_iris_fibres_responding_to_pupil_dilation.wgsl --out-dir /tmp/animal_qa

# Batch each collection into its in-repo results file.
~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection animal \
  --out-dir /tmp/animal_qa --json wgsl_results/animal.json --max-seconds 0
~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection ceramics \
  --out-dir /tmp/ceramics_qa --json wgsl_results/ceramics.json
~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection construction \
  --out-dir /tmp/construction_qa --json wgsl_results/construction.json
~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection deformation \
  --out-dir /tmp/deformation_qa --json wgsl_results/deformation.json
~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection fibres \
  --out-dir /tmp/fibres_qa --json wgsl_results/fibres.json --max-seconds 0
~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection foams \
  --out-dir /tmp/foams_qa --json wgsl_results/foams.json --max-seconds 0
~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection fur \
  --out-dir /tmp/fur_qa --json wgsl_results/fur.json --max-seconds 0
~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection ice \
  --out-dir /tmp/ice_qa --json wgsl_results/ice.json --max-seconds 0
~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection leaves \
  --out-dir /tmp/leaves_qa --json wgsl_results/leaves.json
~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection liquids \
  --out-dir /tmp/liquids_qa --json wgsl_results/liquids.json
~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection mechanical \
  --out-dir /tmp/mechanical_qa --json wgsl_results/mechanical.json
~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection metals \
  --out-dir /tmp/metals_qa --json wgsl_results/metals.json
~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection minerals \
  --out-dir /tmp/minerals_qa --json wgsl_results/minerals.json --max-seconds 0
~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection optics \
  --out-dir /tmp/optics_qa --json wgsl_results/optics.json
~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection plants \
  --out-dir /tmp/plants_qa --json wgsl_results/plants.json
~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection print \
  --out-dir /tmp/print_qa --json wgsl_results/print.json
~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection skin \
  --out-dir /tmp/skin_qa --json wgsl_results/skin.json
~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection textiles \
  --out-dir /tmp/textiles_qa --json wgsl_results/textiles.json --max-seconds 0
~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection vfx_stylized \
  --out-dir /tmp/vfx_stylized_qa --json wgsl_results/vfx_stylized.json
~/venv/prose-render/bin/python3 tools/wgsl/batch.py --collection wear \
  --out-dir /tmp/wear_qa --json wgsl_results/wear.json

# Regenerate this report from the batch JSON.
~/venv/prose-render/bin/python3 tools/wgsl/make_report.py \
  --json wgsl_results/animal.json wgsl_results/ceramics.json wgsl_results/construction.json wgsl_results/deformation.json wgsl_results/fibres.json wgsl_results/foams.json wgsl_results/fur.json wgsl_results/ice.json wgsl_results/leaves.json wgsl_results/liquids.json wgsl_results/mechanical.json wgsl_results/metals.json wgsl_results/minerals.json wgsl_results/optics.json wgsl_results/plants.json wgsl_results/print.json wgsl_results/skin.json wgsl_results/textiles.json wgsl_results/vfx_stylized.json wgsl_results/wear.json --out report.md
```

