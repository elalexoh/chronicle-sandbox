# Tareas de Implementación: Pulido de Combate, Transiciones Suaves, Líneas Cinéticas y Ataque Aéreo en Picada

- **Spec ID**: `specs/47-combat-polish-and-aerial-slam`
- **Fecha**: 2026-11-13
- **Fase**: SDD Fase 3 (Tasks) - Completado

---

## Tareas

- [x] **T01**: Extender `MeleeCombatConfig` con parámetros deterministas de picada aérea y aterrizaje (`jump_attack_plunge_speed_fx32`, `jump_attack_forward_step_fx32`, `jump_attack_landing_recovery_frames`).
- [x] **T02**: Implementar la máquina de estados de dos fases (`Plunge` y `Landing Recovery`) para `STATE_JUMP_ATTACK` en `MeleeCombatCore`.
- [x] **T03**: Integrar en `GodotPlayerController` la inyección de velocidad vertical y avance frontal durante la picada aérea.
- [x] **T04**: Rediseñar cinemática de `ATTACK_2` en `GodotCharacterVisualAdapter` como revés horizontal limpio de izquierda a derecha con reorientación de `SlashArcMesh`.
- [x] **T05**: Implementar amortiguación inercial hacia IDLE (`_recovery_blend_frames` de 5 frames) en `GodotCharacterVisualAdapter` para eliminar chasquidos de pose.
- [x] **T06**: Ajustar rotaciones límite de `ATTACK_3` para garantizar que la punta de la espada se mantenga sobre $Y \ge 0.02\text{m}$ y añadir destello de impacto contra el suelo.
- [x] **T07**: Crear e integrar la malla procedural `SpeedLinesMesh` con sombreado aditivo y sincronización con las fases de corte.
- [x] **T08**: Crear la suite de pruebas `test_combat_polish_and_aerial_slam.gd`, ejecutar `.\test.cmd` y actualizar la Matriz Canónica en `docs/contexto_proyecto.md`.