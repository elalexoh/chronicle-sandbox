# Tareas: Fases de Combate (Anticipación, Contacto, Recuperación) y Pulido IK para Durazno

- **Spec**: `specs/204-durazno-combo-phases-and-ik-polish/spec.md`
- **Plan**: `specs/204-durazno-combo-phases-and-ik-polish/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Preparación Gitflow y Núcleo de Fases en Godot
- [ ] **T01**: Crear rama `feature/204-durazno-combo-phases-and-ik-polish` desde `development` mediante `.\gitflow.cmd feature start 204-durazno-combo-phases-and-ik-polish`.
- [ ] **T02**: Crear `game/src/core/combat/combat_animation_phase_core.gd` (`CombatAnimationPhaseCore`) con mapeo determinista de `LEAD_IN`, `ATTACK` y `FOLLOW_THROUGH` y pruebas unitarias iniciales sin dependencias de motor.

## Fase 2: Reconstrucción Blender 60 Hz + Validación IK Anti-Inversión
- [ ] **T03**: Escribir y ejecutar script de reconstrucción en Blender sobre `durazno_animations.blend` para generar los 6 clips v2 autocontenidos (`Attack_1` 28f, `Attack_2` 30f, `Attack_3` 36f con salto real y sin snap `f3`, `Charge_Stance` 24f, `Charge_Attack` 28f directo desde carga, `Dash` 18f con silueta evasiva diferenciada) con flexión anatómica de codos.
- [ ] **T04**: Ejecutar la compuerta de validación IK/biomecánica sobre el 100% de los frames y exportar `game/assets/models/characters/durazno/durazno_combo_v2.glb`, verificando visualmente los frames clave (Anticipación / Contacto / Recuperación) en contact sheet.

## Fase 3: Calibración e Integración en Godot
- [ ] **T05**: Actualizar `game/src/core/combat/melee_combat_config.gd` (`28/30/36/28/18` frames a 60 Hz) e integrar `CombatAnimationPhaseCore` en `game/src/adapters/godot_character_visual_adapter.gd` (`_apply_gltf_animation`, `_get_attack_duration_sec` y metadatos de fase por clip).

## Fase 4: Pruebas, Documentación y Cierre
- [ ] **T06**: Añadir y actualizar pruebas unitarias en `game/tests/unit/test_melee_combat.gd` cubriendo `CombatAnimationPhaseCore`, duraciones v2, salto de `Attack_3`, sincronización de fase y no regresión de `player_character.tscn` / Fae Daggers.
- [ ] **T07**: Ejecutar `.\test.cmd` completo en verde, actualizar `docs/contexto_proyecto.md` (Matriz Canónica), marcar `spec.md`/`tasks.md` completados y cerrar rama con `.\gitflow.cmd feature finish 204-durazno-combo-phases-and-ik-polish`.
