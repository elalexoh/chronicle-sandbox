# Plan Técnico: Remapeo Dinámico de Pistas y Esqueleto para Durazno (FBX Blender)

- **Spec Asociada**: `specs/100-durazno-fbx-skeleton-track-remapping/spec.md`
- **Fecha**: 2026-11-21

## 1. Arquitectura y Diseño de Solución
Se separa la lógica pura de transformación de rutas/nombres de huesos en una clase `RefCounted` en `game/src/core/visual/` (`SkeletonTrackRemapCore`), dejando en `GodotCharacterVisualAdapter` únicamente la lectura del `Skeleton3D` activo del árbol de escena y la mutación del `Animation` clonado.

### Flujo de Datos
1. `GodotCharacterVisualAdapter._load_external_animations_if_present()` (rama `is_durazno`):
   - Si no existe `mixamo_com` ni `mixamo.com` en `imported_lib`, busca el primer clip válido en `isolated_lib` (descartando `RESET` y `Attack_*`) para asignarlo a `Durazno_Walking` y `Walk`.
2. `GodotCharacterVisualAdapter._inject_cloned_animation()`:
   - Cuando se inyecta una animación para Durazno, obtiene el `Skeleton3D` real del `_model_instance`, su ruta relativa desde `target_ap.get_node_or_null(target_ap.root_node)` y su `PackedStringArray` de nombres de huesos.
   - Para cada pista `t` de `cloned`, llama a `SkeletonTrackRemapCore.build_remapped_track_path(orig_path, skeleton_rel_path, bone_names)` y actualiza `cloned.track_set_path(t, remapped_path)`.

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/visual/skeleton_track_remap_core.gd` | Crear | Lógica pura (`RefCounted`) de remapeo de rutas de `Skeleton3D` y normalización `:` / `_` de huesos. |
| `game/src/adapters/godot_character_visual_adapter.gd` | Modificar | Detección flexible de clip `Walk` en `Durazno_Walking.fbx` e invocación de `SkeletonTrackRemapCore` al clonar clips para Durazno. |
| `game/tests/unit/test_durazno_skeleton_track_remapping.gd` | Crear | Pruebas unitarias puras + prueba de integración con `Durazno_Walking.fbx` y `Durazno_Idle`. |
| `docs/contexto_proyecto.md` | Modificar | Registrar `skeleton_track_remap_core.gd` y `test_durazno_skeleton_track_remapping.gd` en la Matriz Canónica. |

## 3. Contratos, Modelos e Interfaces
```gdscript
class_name SkeletonTrackRemapCore
extends RefCounted

static func resolve_target_bone_name(bone_name: String, available_bones: PackedStringArray) -> String
static func build_remapped_track_path(
	orig_path: String,
	target_skeleton_rel_path: String,
	available_bones: PackedStringArray
) -> String
```

## 4. Estrategia de Pruebas y Mocks (Obligatorio)
- **Pruebas unitarias puras (sin SceneTree)**: Validar `SkeletonTrackRemapCore` con `PackedStringArray` simulado de huesos (`mixamorig_Hips`, `mixamorig:Head`, rutas `Skeleton3D:...` -> `Armature/Skeleton3D:...`, huesos inexistentes).
- **Prueba de integración headless**: Instanciar `GodotCharacterVisualAdapter` con `Durazno_Walking.fbx`, verificar que `Durazno_Idle` y `Durazno_Walking` existen en `_anim_player` y que todas sus pistas principales (`Hips`, `Spine`, `Head`) apuntan al `Skeleton3D` real y resuelven hueso válido.
- **Ejecución**: `.\test.cmd` completo en verde.

## 5. Riesgos y Consideraciones Técnicas
- Las pistas de huesos opcionales de dedos que no existan en el rig (ej. `LeftHandThumb2`) se mantienen apuntando al `Skeleton3D` destino o se dejan seguras sin romper el resto de pistas.
- `_ground_animation_hips_to_idle_feet` debe seguir encontrando la pista de `Hips` independientemente de que su prefijo sea `Skeleton3D:` o `Armature/Skeleton3D:`.
