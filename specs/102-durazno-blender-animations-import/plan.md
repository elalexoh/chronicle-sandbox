# Plan Técnico: Importación de Animaciones Híbridas de Durazno desde Blender a Godot

- **Spec Asociada**: `specs/102-durazno-blender-animations-import/spec.md`
- **Fecha**: 2026-11-20

## 1. Arquitectura y Diseño de Solución
1. **Exportación desde Blender (`durazno_animations.fbx`)**:
   - Usar Blender MCP (`execute_blender_code`) para empujar las 13 Actions (`Durazno_Run`, `Durazno_Attack_1/2/3`, `Durazno_Jump_Attack`, `Durazno_Charge_Stance`, `Durazno_Charge_Attack`, `Durazno_Casting_Stance`, `Durazno_Cast_Release`, `Durazno_Lift_Carry_Idle`, `Durazno_Lift_Throw`, `Durazno_Hurt`, `Durazno_Death`) como `NLA Tracks` en `Armature` (excluyendo `Durazno_Idle` para no duplicar) y exportar con `bpy.ops.export_scene.gltf(..., export_animations=True, export_nla_strips=True, export_nla_strips_merged_animation_name="")` a `game/assets/models/characters/durazno/durazno_animations.fbx`.
2. **Configuración (`CharacterVisualConfig`)**:
   - Añadir `durazno_animations_path: String = "res://assets/models/characters/durazno/durazno_animations.fbx"` y `get_durazno_animations_path() -> String`.
3. **Adaptador (`GodotCharacterVisualAdapter`)**:
   - En `_build_character_rig` (cuando es Durazno), cargar `durazno_animations.fbx` e importar sus animaciones en la librería principal de `_anim_player` configurando el `loop_mode` adecuado (`LOOP_LINEAR` vs `LOOP_NONE`).
   - Actualizar `_resolve_clip_name` y `_has_native_attack_anim` para reconocer `Durazno_Run`, `Durazno_Attack_1/2/3`, `Durazno_Jump_Attack`, `Durazno_Charge_Stance`, `Durazno_Charge_Attack`, `Durazno_Casting_Stance`.
   - En `_apply_combat_weapon_and_slash_pose`, cuando `has_native_anim` es `true` en combate/carga, mantener `_sync_mixamo_hand_socket_to_skeleton(false)` para que la espada y `ChargeHandEnergyVFX` sigan exactamente el hueso `mixamorig_RightHand` de la animación esquelética de Blender, sin sobreescribir el brazo con rotaciones procedurales.

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/assets/models/characters/durazno/durazno_animations.fbx` | Crear | Exportado desde Blender con los 13 clips de animación |
| `game/src/core/character_visual_config.gd` | Modificar | Añadir `durazno_animations_path` y `get_durazno_animations_path()` |
| `game/src/adapters/godot_character_visual_adapter.gd` | Modificar | Fusionar clips de `durazno_animations.fbx`, mapear estados y sincronizar mano en clips nativos |
| `game/tests/unit/test_durazno_blender_animations_import.gd` | Crear | Pruebas unitarias de fusión de clips, loop modes y preservación de VFX |
| `docs/contexto_proyecto.md` | Modificar | Documentar `102-durazno-blender-animations-import` |
