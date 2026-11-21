# Tareas: Aislamiento Estricto de Caminata e Integración de Idle para Durazno

- **ID**: `61-durazno-idle-and-combat-animation-isolation`
- **Fase SDD**: Tasks (Fase 3 & 4)
- **Fecha**: 2026-11-15
- **Estado**: Completado

---

## Lista de Tareas Secuenciales

- [x] **Tarea 1**: Actualizar ruta de Idle y fallbacks en `character_visual_config.gd`
  - Apuntar `durazno_idle_animation_path` a `"res://assets/models/characters/durazno/Durazno_Breathing_Idle.fbx"`.
  - Asegurar método de resolución `get_durazno_idle_path()` con fallback a `Durazno_Idle.fbx`.
  - *Criterio de verificación*: La ruta canónica apunta al archivo existente.

- [x] **Tarea 2**: Cargar e inyectar `Durazno_Breathing_Idle.fbx` en `godot_character_visual_adapter.gd`
  - En `_load_external_animations_if_present()`, inyectar `"Durazno_Idle"` e `"Idle"` con `LOOP_LINEAR`.
  - Aislar y purgar `"mixamo_com"` para que no se use como comodín genérico.
  - *Criterio de verificación*: `_anim_player` de Durazno contiene `"Durazno_Idle"` e `"Idle"`.

- [x] **Tarea 3**: Refactorizar `_resolve_clip_name` y blindar estados de combate/magia contra caminata
  - Garantizar que los candidatos de `STATE_CHARGING`, `STATE_CHARGE_READY`, `STATE_CASTING_STANCE`, combos melee, etc., caigan en `Durazno_Idle` / `Idle` y jamás en clips de marcha.
  - Erradicar el fallback global `return list[0]` que provocaba fugas de caminata.
  - Asegurar que el rebote vertical $Y$ solo actúe en `STATE_WALK` y `STATE_RUN`.
  - *Criterio de verificación*: `_resolve_clip_name(STATE_CHARGING)` no devuelve clips de marcha.

- [x] **Tarea 4**: Implementar suite de pruebas exhaustiva en `test_durazno_walking_animation.gd`
  - Probar resolución de clip en `STATE_IDLE`, `STATE_WALK`, `STATE_CHARGING`, `STATE_CASTING_STANCE` y combos de ataque.
  - Verificar que el desplazamiento $Y$ es cero en reposo, carga y combate.
  - Ejecutar `.\test.cmd` y confirmar que todos los tests pasen (286/286).

- [x] **Tarea 5**: Actualizar la base de conocimiento en `docs/contexto_proyecto.md`
  - Documentar la especificación 61 y mantener la matriz canónica y roadmap actualizados.
  - *Criterio de verificación*: Documentación actualizada sin búsquedas dinámicas.
