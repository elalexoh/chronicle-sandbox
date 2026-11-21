# Spec 105: Arquitectura Modular de Arma con BoneAttachment3D y WeaponVisualProfile

## Contexto
Actualmente, la espada de personajes con esqueleto Mixamo/FBX (`Durazno`) se posiciona copiando únicamente la posición de `mixamorig_RightHand` a un driver procedural (`MixamoRightArmDriver`) y aplicando rotaciones residuales sobre `_sword_pivot.rotation` en distintos estados de combate. Esto provoca desincronizaciones y rotaciones aleatorias de la espada al transicionar entre estados, y dificulta escalar a múltiples tipos de armas con sus propios movesets.

## Requerimientos Funcionales
1. **Recurso Modular `WeaponVisualProfile` (`Resource`, `@tool`)**:
   - Debe exponer en el Inspector:
     - `weapon_id: String`
     - `weapon_scene: PackedScene` (escena/modelo 3D del arma)
     - `attach_bone_name: StringName` (`"mixamorig_RightHand"` o `"mixamorig_LeftHand"`)
     - `grip_local_position: Vector3`, `grip_local_rotation_deg: Vector3`, `grip_local_scale: Vector3`
     - `moveset_clips: Dictionary` (mapa opcional `estado_visual -> nombre_de_clip` o `Array[String]` de candidatos para personalizar el moveset por arma; si un estado no está definido en el diccionario, hace fallback a los clips por defecto del personaje).
   - Debe proveer un factory estático `create_default_sword()` con `1C.WEP.gltf` (`ExecutionerPSXWeapon`) y los parámetros de empuñadura calibrados para `mixamorig_RightHand`.
2. **Sockets `BoneAttachment3D` Duales en `Skeleton3D`**:
   - En rigs Mixamo/FBX con `Skeleton3D`, `GodotCharacterVisualAdapter` debe crear exactamente dos `BoneAttachment3D`:
     - `RightHandBoneAttachment` ligado a `mixamorig_RightHand`, conteniendo `RightHandSocket`.
     - `LeftHandBoneAttachment` ligado a `mixamorig_LeftHand`, conteniendo `LeftHandSocket`.
   - Cualquier otro `BoneAttachment3D` o malla de arma embebida residual en el FBX del personaje debe purgarse/ocultarse para evitar armas duplicadas.
   - `ClavatSwordPivot` y el modelo del `WeaponVisualProfile` activo se instancian únicamente dentro del socket correspondiente a `attach_bone_name` (con `RightHandSocket`/`LeftHandSocket` en `Transform3D.IDENTITY` relativo al hueso).
3. **Cero Overrides Procedurales en Animaciones Nativas**:
   - Cuando `has_native_anim == true` (incluyendo `Idle`, `Walk`, `Run`, `Jump`, `Land`, `Attack 1/2/3`, `Jump_Attack`, `Charge_Stance`, `Charge_Walk`, `Charge_Attack`, `Casting`), el adaptador visual NO debe modificar `_sword_pivot.rotation`, `_right_arm_node.rotation` ni `_character_root.rotation` de forma procedural. La postura y rotación del arma dependen 100% del hueso del `Skeleton3D` + el offset fijo del `WeaponVisualProfile`.
   - El sistema procedural (`AttackPoseProfile` / `_sword_pivot.rotation`) queda aislado exclusivamente para `not has_native_anim` (rigs sin animaciones nativas).
4. **Exposición Editor-First**:
   - `GodotPlayerController` y `GodotCharacterVisualAdapter` deben exponer `@export var weapon_visual_profile: WeaponVisualProfile` para poder intercambiar armas, offsets y movesets desde el Inspector en tiempo real (`@tool`).

## Criterios de Aceptación
- `WeaponVisualProfile` resuelve candidatos de animación por estado respetando `moveset_clips` y haciendo fallback limpio.
- `Durazno` posee `RightHandBoneAttachment` (`mixamorig_RightHand`) y `LeftHandBoneAttachment` (`mixamorig_LeftHand`), exactamente 1 `ClavatSwordPivot` y exactamente 1 malla de arma activa, sin duplicados tras `switch_model()` ni cambios de `weapon_visual_profile`.
- En estados con animación nativa, `_sword_pivot.rotation` permanece en `Vector3.ZERO` sin saltos ni rotaciones aleatorias.
- Todas las pruebas unitarias e integración pasan en `.\test.cmd` con 0 fallos.
