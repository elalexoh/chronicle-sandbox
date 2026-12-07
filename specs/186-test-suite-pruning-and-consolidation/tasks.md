# Tareas: Poda y Consolidación de la Batería de Pruebas (`186-test-suite-pruning-and-consolidation`)

- [x] **T-01**: Eliminar las 21 suites de sandboxes, prototipos y experimentos (`painted_*`, `spell_compiler`, `roguelike`, `showroom`, `poc_sandbox`, `hub_town_prototype`, `village_diorama`, `boot_selector`, `arena_environment`, `game_bootstrap`, etc.).
- [x] **T-02**: Eliminar los 29 micro-tests de animación, poses, shaders de personaje y combate visual.
- [x] **T-03**: Eliminar los 32 micro-tests de terreno, árboles, foliaje, clima, cielo y VFX puntuales.
- [x] **T-04**: Eliminar las 27 suites solapadas de `forest_level`, `tutorial`, salto/collider, cámara, menús/auditorías y terreno brush, conservando las suites principales (`test_player_locomotion.gd`, `test_follow_camera.gd`, `test_contextual_camera.gd`, `test_tutorial_stages.gd`, `test_universal_level_bootstrap.gd`, `test_unified_ui_control_profile_and_all_levels_audit.gd`, `test_editor_first_scenes_audit.gd`, etc.).
- [x] **T-05**: Actualizar la Matriz Canónica de `docs/contexto_proyecto.md` para que todas las referencias a tests coincidan con los archivos vigentes.
- [x] **T-06**: Ejecutar `.\test.cmd` y verificar 0 fallos, ausencia de errores headless y reducción drástica de volumen/fugas.
