# Tasks 105: Arquitectura Modular de Arma con BoneAttachment3D y WeaponVisualProfile

- [x] 1. Crear `game/src/core/combat/weapon_visual_profile.gd` (`WeaponVisualProfile`).
- [x] 2. Integrar `RightHandBoneAttachment` / `LeftHandBoneAttachment` (`BoneAttachment3D`), montaje modular desde `WeaponVisualProfile`, resolución de `moveset_clips` y bloqueo total de overrides sobre `_sword_pivot.rotation` cuando `has_native_anim == true` en `game/src/adapters/godot_character_visual_adapter.gd`.
- [x] 3. Exponer `@export var weapon_visual_profile: WeaponVisualProfile` en `game/src/adapters/godot_player_controller.gd`.
- [x] 4. Crear `game/tests/unit/test_modular_weapon_attachment.gd` y actualizar `game/tests/unit/test_combo_attack_pose_and_trail_sync.gd`.
- [x] 5. Actualizar `docs/contexto_proyecto.md` y verificar con `.\test.cmd` (0 fallos).
