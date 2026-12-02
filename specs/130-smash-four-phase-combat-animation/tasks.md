# Tareas: Ciclo de Combate de 4 Fases Estilo Smash Bros

- **Spec**: `specs/130-smash-four-phase-combat-animation/spec.md`
- **Plan**: `specs/130-smash-four-phase-combat-animation/plan.md`

## Tareas
- [x] **T01**: Añadir `attack_1_faf_frame`, `attack_2_faf_frame`, `attack_3_faf_frame` en `melee_combat_config.gd` e implementar `PHASE_*`, `get_attack_phase()` y cancelación en FAF en `melee_combat_core.gd`.
- [x] **T02**: Asegurar `blend = 0.0` al iniciar estados de ataque en `_apply_gltf_animation()` (`godot_character_visual_adapter.gd`) para `Lead-in` instantáneo en el primer frame.
- [x] **T03**: Crear `game/tests/unit/test_smash_four_phase_combat.gd` y validar `.\test.cmd`.
- [x] **T04**: Autorizar en **Blender** los 3 clips (`Durazno_Attack_1/2/3`) con las 4 fases exactas sobre el `Armature` limpio de `durazno_lowpoly.fbx` y mostrarlos al usuario antes de exportar.
- [/] **T05**: Tras aprobación del usuario, exportar `durazno_animations.fbx`, ejecutar `.\test.cmd` y actualizar `docs/contexto_proyecto.md`.
