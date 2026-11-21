# Tareas: Sistema Integral de Animaciones de Durazno

- **ID**: `62-durazno-complete-animation-system`
- **Fase SDD**: Tasks (Fase 3)
- **Fecha**: 2026-11-15

---

## Lista Secuencial de Tareas

- [x] **Tarea 1**: Actualizar `character_visual_config.gd` con umbrales de caminata/carrera y ruta de salto Mixamo.
- [x] **Tarea 2**: Modificar `CharacterVisualCore._resolve_target_state()` para diferenciar `STATE_WALK` y `STATE_RUN`.
- [x] **Tarea 3**: En `godot_character_visual_adapter.gd`, inyectar animación de salto (`Jumping.fbx`) y reproducir dinámicamente en `AnimationPlayer` con `speed_scale` fluido.
- [x] **Tarea 4**: En `animation_showroom_level.gd`, reasignar pausa a `[P]` y habilitar movimiento horizontal libre por defecto.
- [x] **Tarea 5**: Crear suite de pruebas exhaustiva en `test_durazno_full_animation_lifecycle.gd` validando reposo, caminata, carrera, salto, combate y físicas en vivo.
- [x] **Tarea 6**: Ejecutar `.\test.cmd`, verificar 100% aprobado y actualizar documentación en `docs/contexto_proyecto.md`.
