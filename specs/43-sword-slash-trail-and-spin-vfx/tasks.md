# Tareas: Estela de Espada (Slash Trail), Torbellino 360° y Latigazo Elástico

- **Spec**: `specs/43-sword-slash-trail-and-spin-vfx/spec.md`
- **Plan**: `specs/43-sword-slash-trail-and-spin-vfx/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Preparación, Contratos y Core
- [x] **T01**: Crear `game/src/core/combat_motion_curves.gd` con funciones matemáticas puras `calculate_whip_curve(progress)` y `calculate_slash_alpha(progress)`.
- [x] **T02**: Agregar parámetros de configuración para la estela de espada y el disco de giro en `game/src/core/character_visual_config.gd`.

## Fase 2: Implementación de Adaptadores Visuales
- [x] **T03**: Implementar generadores procedurales de malla para el arco de estela (`_build_slash_arc_mesh`) y el disco torbellino 360° (`_build_spin_disc_mesh`) en `game/src/adapters/godot_character_visual_adapter.gd`.
- [x] **T04**: Integrar la curva de latigazo elástico y la activación/orientación de las estelas (`SlashArc` y `SpinAttackDisc`) en `_apply_combat_weapon_and_slash_pose` para `ATTACK_1`, `ATTACK_2`, `ATTACK_3` y `CHARGE_ATTACK`.

## Fase 3: Pruebas Unitarias y Verificación
- [x] **T05**: Crear batería de pruebas unitarias en `game/tests/unit/test_sword_slash_trail.gd` verificando curvas puras, instanciación de mallas, visibilidad y orientación en cada estado.
- [x] **T06**: Ejecutar suite completa de tests headless mediante `.\test.cmd` garantizando 0 fallos y sin regresiones.
- [x] **T07**: Actualizar la base de conocimiento y la Matriz Canónica en `docs/contexto_proyecto.md`.
