# Tareas de Implementación: Rebalanceo de Impulso de Combate, Ataque Aéreo con Hangtime, Chispas Retro y Retiro de SpeedLines

- **Spec ID**: `specs/48-combat-balance-aerial-hangtime-and-sparks`
- **Fecha**: 2026-11-13
- **Fase**: SDD Fase 3 (Tasks)

---

## Tareas

- [x] **T01**: Rebalancear en `MeleeCombatConfig` los impulsos frontales de combo (`attack_2_step_fx32 = 450`, `attack_3_step_fx32 = 950`, `attack_3_step_frames = 12`) y configurar el hangtime y descenso suave del ataque aéreo (`jump_attack_hangtime_frames = 5`, `jump_attack_plunge_speed_fx32 = 330`, `jump_attack_forward_step_fx32 = 170`).
- [x] **T02**: Implementar la lógica de Hangtime en `MeleeCombatCore` (`is_jump_attack_hangtime()`, retención de impulso durante hangtime y posterior descenso).
- [x] **T03**: Integrar en `GodotPlayerController` la suspensión de velocidad (`velocity = Vector3.ZERO`) durante el hangtime del ataque aéreo.
- [x] **T04**: Remover completamente `SpeedLinesMesh` y sus referencias en `GodotCharacterVisualAdapter` y actualizar tests existentes.
- [x] **T05**: Implementar el sistema de Chispas Retro Direccionales (`CPUParticles3D` con material aditivo) en `GodotCharacterVisualAdapter` proyectadas en la dirección del tajo.
- [x] **T06**: Calibrar la pose de hangtime del ataque aéreo en `GodotCharacterVisualAdapter` (espada alzada en anticipación durante $t < 0.25$ y descenso suave posterior).
- [x] **T07**: Integrar la micro-sacudida de impacto (Screen Shake) en el impacto de suelo del Golpe 3 y aterrizaje aéreo.
- [x] **T08**: Crear la suite de pruebas `test_combat_balance_and_hangtime.gd`, ejecutar `.\test.cmd` y actualizar `docs/contexto_proyecto.md`.