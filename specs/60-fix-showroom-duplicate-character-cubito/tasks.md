# Tareas: Eliminación del Cubito Duplicado en el Showroom de Animaciones

- **ID**: `60-fix-showroom-duplicate-character-cubito`
- **Fase SDD**: Tasks (Fase 3 & 4)
- **Fecha**: 2026-11-15
- **Estado**: Completado

---

## Lista de Tareas Secuenciales

- [x] **Tarea 1**: Hacer idempotente `_build_character_nodes` y `setup` en `godot_player_controller.gd`
  - Reutilizar `CollisionShape3D` y `VisualPivot` si ya existen como hijos.
  - Vaciar cualquier hijo huérfano dentro de `VisualPivot` al reinstanciar.
  - Asignar `character_model_path` a `_visual_config.model_resource_path` antes de construir el rig visual.
  - *Criterio de verificación*: `_player.setup()` llamado múltiples veces no duplica nodos hijos.

- [x] **Tarea 2**: Proteger `_setup_player()` en `animation_showroom_level.gd`
  - Solo invocar `_player.setup()` si `_player.get_locomotion_core() == null`.
  - Aplicar `switch_model` limpiamente al modelo por defecto.
  - *Criterio de verificación*: `ShowroomPlayer` contiene solo un `VisualPivot` con un solo modelo activo.

- [x] **Tarea 3**: Añadir test de no-duplicación en `test_animation_showroom.gd`
  - Validar que `ShowroomPlayer` tiene exactamente un `VisualPivot`.
  - Validar que bajo `VisualPivot` no coexisten `KenneyCharacterGLB` y `DuraznoCharacter` a la vez.
  - *Criterio de verificación*: `.\test.cmd` pasa al 100% (285/285).

- [x] **Tarea 4**: Actualizar la base de conocimiento en `docs/contexto_proyecto.md`
  - Documentar la resolución de duplicación de avatares en `ShowroomPlayer` y actualizar la matriz canónica y el historial de specs.
  - *Criterio de verificación*: Documentación actualizada sin búsquedas dinámicas.
