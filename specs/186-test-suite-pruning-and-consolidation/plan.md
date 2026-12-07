# Plan Técnico: Poda y Consolidación de la Batería de Pruebas (`186-test-suite-pruning-and-consolidation`)

## 1. Estrategia por Lotes

### Lote 1: Eliminación de Suites de Sandboxes y Experimentales (21 archivos)
Eliminar archivos de `game/tests/unit/`:
- Painted Valley: `test_painted_grass.gd`, `test_painted_post_process.gd`, `test_painted_sandbox_scene.gd`, `test_painted_shaders.gd`, `test_painted_sky.gd`, `test_painted_strokes.gd`
- Compilador / Roguelike experimental: `test_spell_compiler.gd`, `test_magic_arena_roguelike.gd`, `test_horde_ai_and_xp_roguelike.gd`
- Showrooms / Prototipos / Legacy: `test_animation_showroom.gd`, `test_showroom_universal_parity.gd`, `test_room_durazno_level.gd`, `test_poc_sandbox.gd`, `test_hub_town_prototype.gd`, `test_village_diorama_level.gd`, `test_toon_hatching_sandbox.gd`, `test_ghibli_clouds_comparison.gd`, `test_forest_splat_sandbox.gd`, `test_boot_selector.gd`, `test_arena_environment.gd`, `test_game_bootstrap.gd`

### Lote 2: Eliminación de Micro-tests Visuales, Shaders, Animación y Clima (~61 archivos)
- **Animación / Combate Visual / Durazno (29 archivos):**
  `test_attack_3_vertical_chop_alignment.gd`, `test_character_space_arm_arc.gd`, `test_combo_attack_pose_and_trail_sync.gd`, `test_combo_step_precision.gd`, `test_charge_attack_animation_and_vfx.gd`, `test_charge_attack_hitbox_guard.gd`, `test_combat_animation_sync.gd`, `test_combat_balance_and_hangtime.gd`, `test_combat_cadence_and_psx_weapon.gd`, `test_combat_polish_and_aerial_slam.gd`, `test_durazno_blender_animations_import.gd`, `test_durazno_combat_juice_and_animations.gd`, `test_durazno_full_animation_lifecycle.gd`, `test_durazno_model_first_parity.gd`, `test_durazno_painterly_shader.gd`, `test_durazno_skeleton_track_remapping.gd`, `test_durazno_transitions_and_landing.gd`, `test_durazno_walking_animation.gd`, `test_friendly_vs_combat_stance.gd`, `test_jump_attack_arc_and_flat_impacts.gd`, `test_jump_attack_landing_feedback.gd`, `test_jump_attack_slash_arc.gd`, `test_smash_four_phase_combat.gd`, `test_surface_impact_reactions.gd`, `test_sword_first_combat_kinematics.gd`, `test_sword_slash_trail.gd`, `test_modular_weapon_attachment.gd`, `test_character_occlusion_silhouette.gd`, `test_character_visual.gd`
- **Terreno, Árboles, Clima y VFX (32 archivos):**
  `test_alamo_trees_canopy.gd`, `test_sakura_tree_canopy.gd`, `test_tree_canopy_density_controls.gd`, `test_tree_foliage_style_controls.gd`, `test_meadow_props_import.gd`, `test_meadow_prop_foliage_style_controls.gd`, `test_cozy_toon_grass_polish.gd`, `test_dirt_road_texture_and_foliage_erase.gd`, `test_dry_grass_color_bleed.gd`, `test_dry_grass_patches.gd`, `test_flower_foliage_brush.gd`, `test_foliage_brush_multimesh_parity.gd`, `test_forest_colorimetry.gd`, `test_grass_wind_gust_effects.gd`, `test_ground_grass_color_parity.gd`, `test_muted_terrain_palette.gd`, `test_soft_terrain_splat_transitions.gd`, `test_sun_and_colorimetry_controls.gd`, `test_cloud_shadows.gd`, `test_wind_controller.gd`, `test_godot_sky.gd`, `test_directional_shadows_stability.gd`, `test_anime_impact_frame.gd`, `test_crisp_hud_spell_label.gd`, `test_magic_glyph_visibility.gd`, `test_magic_grass_interaction.gd`, `test_retro_vfx_sprite_3d.gd`, `test_volumetric_spell_burst.gd`, `test_vfx_cylinder_and_noise_pack_assets.gd`, `test_chronicle_prop.gd`, `test_chronicle_prop_scene.gd`, `test_seven_arcane_spells.gd`

### Lote 3: Consolidación y Poda de Suites Solapadas (~27 archivos → ~4 archivos conservados/actualizados)
- **Bosque:** Reducir `test_forest_level.gd` (eliminar la suite pesada de 32 referencias `.tscn` ya que `test_unified_ui_control_profile_and_all_levels_audit.gd` y `test_editor_first_scenes_audit.gd` validan el nivel).
- **Tutorial:** Eliminar `test_tutorial_input_and_combat.gd`, `test_tutorial_level.gd`, `test_tutorial_main_scene.gd`, `test_all_tutorial_stages_cyclops.gd`; conservar `test_tutorial_stages.gd`.
- **Salto/Collider:** Eliminar `test_metric_jump_and_collider_sync.gd` y `test_jump_collider_and_landing_sync.gd` (cubiertos por `test_player_locomotion.gd`).
- **Cámara:** Eliminar `test_follow_camera_adapter.gd`, `test_follow_camera_config.gd`, `test_dpad_camera_shortcuts.gd`, `test_orbit_inspection_camera.gd`; conservar `test_follow_camera.gd` y `test_contextual_camera.gd`.
- **Menús / Auditorías / Terreno Brush:** Eliminar `test_unified_control_profiles_and_menus.gd`, `test_unified_menu_fixes_and_cyclops.gd`, `test_config_menu_layout.gd`, `test_responsive_ui.gd`, `test_global_session_parity.gd`, `test_15fps_and_player2_toggle.gd`, `test_adapter_coverage_and_editor_exports.gd`, `test_player_inspector_audit.gd`, `test_universal_player_scene.gd`, `test_playable_characters_standardization.gd`, `test_cyclops_geometry_editor_friendly.gd`, `test_return_crystal_portal.gd`, `test_performance_monitor.gd`, `test_terrain_brush_core.gd`, `test_foliage_brush_core.gd`, `test_terrain_color_presets.gd`.
  *(Nota: `test_clavat_equipment.gd` no existe en `game/tests/unit/`, aunque figuraba en la matriz; se corregirá en `docs/contexto_proyecto.md`).*

### Lote 4: Actualización de Documentación y Verificación Final
- Actualizar la Matriz Canónica en `docs/contexto_proyecto.md` para reflejar únicamente los tests vigentes.
- Ejecutar `.\test.cmd` y verificar 0 fallos, tiempo reducido y reducción de fugas.

## 2. Verificación
- Comando: `.\test.cmd`
- Criterio de éxito: código de salida `0`, `0` fallidos, sin `Parse Error` ni `SCRIPT ERROR`.
