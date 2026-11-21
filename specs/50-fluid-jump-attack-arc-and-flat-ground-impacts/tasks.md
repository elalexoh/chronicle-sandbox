# Tareas de Implementación: Arco Fluido de Ataque Aéreo y Desacoplamiento Plano de Impactos en Suelo

- **Spec ID**: `specs/50-fluid-jump-attack-arc-and-flat-ground-impacts`
- **Fecha**: 2026-11-13
- **Fase**: SDD Fase 3 (Tasks)

---

## Tareas

- [x] **T01**: Modificar `GodotPlayerController.step_physics` para preservar la inercia horizontal ($X/Z$) acumulada durante el salto sin frenazo en seco al iniciar el ataque aéreo ni durante hangtime.
- [x] **T02**: Desacoplar `GroundImpactShockwaveMesh` de `_character_root` y anclarlo a `_visual_pivot` con $Y = 0.02\text{m}$ y rotación $X=0, Z=0$ estrictamente horizontal y paralela al plano del suelo.
- [x] **T03**: Desacoplar `GrassTurfParticles` de `_character_root` y anclarlo a `_visual_pivot` a nivel del suelo para eyección vertical uniforme sin inclinación de torso.
- [x] **T04**: Calibrar en `GodotCharacterVisualAdapter.apply_animation_state` la posición y escala plana del disco de impacto durante el Finisher (Golpe 3) y el aterrizaje aéreo.
- [x] **T05**: Crear la suite de pruebas `test_jump_attack_arc_and_flat_impacts.gd`, validar que no haya regresiones y ejecutar `.\test.cmd`.
- [x] **T06**: Actualizar la Matriz Canónica y la Sección 5 en `docs/contexto_proyecto.md` registrando la especificación 50 completada.
