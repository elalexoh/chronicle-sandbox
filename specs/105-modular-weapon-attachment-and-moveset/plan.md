# Plan 105: Arquitectura Modular de Arma con BoneAttachment3D y WeaponVisualProfile

## Arquitectura y Archivos Afectados
1. **Nuevo Core Resource (`game/src/core/combat/weapon_visual_profile.gd`)**:
   - `class_name WeaponVisualProfile extends Resource` (`@tool`).
   - Propiedades `@export` organizadas por `@export_group` con setters reactivos (`emit_changed()`).
   - Método `get_clip_candidates(state_name: String) -> Array[String]` y `static func create_default_sword() -> WeaponVisualProfile`.
2. **Adaptador Visual (`game/src/adapters/godot_character_visual_adapter.gd`)**:
   - Añadir propiedad `weapon_visual_profile: WeaponVisualProfile` (con setter reactivo y reconstrucción segura del arma en el socket).
   - En `_attach_equipment_sockets()`:
     - Purgar `BoneAttachment3D` previos y ocultar mallas de arma embebidas si existieran dentro del FBX del personaje.
     - Para `Skeleton3D` Mixamo, crear `RightHandBoneAttachment` (`mixamorig_RightHand`) -> `RightHandSocket` y `LeftHandBoneAttachment` (`mixamorig_LeftHand`) -> `LeftHandSocket`.
     - Mantener `MixamoRightArmDriver` / `MixamoLeftArmDriver` en `Vector3.ZERO` solo como nodos auxiliares vacíos para fallback `not has_native_anim` y compatibilidad.
   - En `_build_sword_and_shield_meshes()`:
     - Montar `ClavatSwordPivot` en el socket elegido por `weapon_visual_profile.attach_bone_name` e instanciar `weapon_visual_profile.weapon_scene` (o fallback `1C.WEP.gltf`) aplicando `grip_local_position`, `grip_local_rotation_deg` y `grip_local_scale`.
   - En `_resolve_clip_name()`:
     - Consultar primero `weapon_visual_profile.get_clip_candidates(state_name)` (salvo `Durazno_Charge_Walk` cuando `_charge_move_speed > 0.25` si no hay override específico) antes de los candidatos por defecto.
   - En `_apply_combat_weapon_and_slash_pose()` y `_sync_mixamo_hand_socket_to_skeleton()`:
     - Asegurar que cuando `has_native_anim == true` (o en locomoción Mixamo con `BoneAttachment3D`), `_sword_pivot.rotation` se mantenga en `Vector3.ZERO` y no se sobrescriba ni con `pose["sword_rad"]` ni con `_last_sword_rot`.
3. **Controlador del Jugador (`game/src/adapters/godot_player_controller.gd`)**:
   - Exponer `@export var weapon_visual_profile: WeaponVisualProfile` bajo `@export_group("Weapon & Moveset")` y propagarlo al `_visual_adapter` en `_ready()` y en el setter `@tool`.
4. **Tests (`game/tests/unit/`)**:
   - Crear `game/tests/unit/test_modular_weapon_attachment.gd` cubriendo:
     - `WeaponVisualProfile.create_default_sword()` y resolución de `moveset_clips` personalizados.
     - Presencia de `RightHandBoneAttachment` y `LeftHandBoneAttachment` en `Skeleton3D` de Durazno.
     - Reasignación dinámica de `weapon_visual_profile` a mano izquierda (`mixamorig_LeftHand`) sin duplicar mallas ni pivotes.
     - Invariancia de `_sword_pivot.rotation == Vector3.ZERO` en todos los estados nativos (`IDLE`, `WALK`, `CHARGING`, `CHARGE_READY`, `ATTACK_1/2/3`, `JUMP_ATTACK`, `CHARGE_ATTACK`).
   - Actualizar `game/tests/unit/test_combo_attack_pose_and_trail_sync.gd` (`test_durazno_tiene_exactamente_una_espada_sin_duplicados_ni_bone_attachment_viejo`) para validar los 2 `BoneAttachment3D` gestionados en lugar de exigir 0 `BoneAttachment3D`.
5. **Documentación (`docs/contexto_proyecto.md`)**:
   - Actualizar la Matriz Canónica con `weapon_visual_profile.gd` y `test_modular_weapon_attachment.gd`.

## Verificación
- Ejecutar `.\test.cmd` tras los cambios y confirmar 0 fallos.
