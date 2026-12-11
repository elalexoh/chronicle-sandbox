# Plan Técnico: Importación de Dagas Fae, Perfil Dual-Wield y Trail Direccional Limpio

- **Spec Asociada**: `specs/203-fae-daggers-dual-weapon-profile/spec.md`
- **Fecha**: 2026-12-11

## 1. Arquitectura y Diseño de Solución

1. **Exportación Model-First de Daga Fae (`dagger_fae.glb`):**
   - En `durazno_animations.blend`, se exporta `Dagger_Fae_Standalone` (ubicada en `(0, 0, 0)` a escala `1.0`, `0.052 x 0.200 x 0.604 m`, 5 materiales `Mat_Dagger_*`) hacia `game/assets/models/weapon/Daggers/dagger_fae.glb`.
   - Se utilizan los offsets exactos respecto a las cabezas de hueso `mixamorig:RightHand` y `mixamorig:LeftHand` calculados en Blender para `BoneAttachment3D` en Godot:
     - **Mano derecha (`mixamorig_RightHand`):** `pos=(-0.0192, 0.0959, 0.0139)`, `rot_YXZ_deg=(38.95, -92.88, -6.29)`, `scale=(1, 1, 1)`.
     - **Mano izquierda (`mixamorig_LeftHand`):** `pos=(0.0150, 0.1062, 0.0161)`, `rot_YXZ_deg=(36.55, 82.80, 16.85)`, `scale=(1, 1, 1)`.

2. **Extensión `@tool` de `WeaponVisualProfile` y Recurso `fae_daggers_profile.tres`:**
   - `WeaponVisualProfile` incorpora propiedades `@export` para empuñadura dual y estilo de VFX por arma:
     - `dual_wield: bool = false`
     - `offhand_weapon_scene: PackedScene = null`
     - `offhand_attach_bone_name: String = "mixamorig_LeftHand"`
     - `offhand_grip_local_position`, `offhand_grip_local_rotation_deg`, `offhand_grip_local_scale`
     - `use_directional_arc_trail: bool = false`
     - `enable_ground_impact_vfx: bool = true`
   - Se añade el helper `WeaponVisualProfile.create_default_for_model(model_path: String) -> WeaponVisualProfile` (si `model_path` contiene `"durazno"` y existe `DEFAULT_FAE_DAGGERS_PROFILE_PATH`, carga `fae_daggers_profile.tres`; en caso contrario retorna `create_default_sword()`).
   - Se crea `game/assets/resources/combat/fae_daggers_profile.tres` con `dual_wield = true`, `use_directional_arc_trail = true` y `enable_ground_impact_vfx = false`.

3. **Soporte Dual-Wield y Trail Blanco Limpio en `GodotCharacterVisualAdapter`:**
   - Se añaden `_offhand_pivot: Node3D` y `_active_offhand_weapon_node: Node3D` (con getter `get_offhand_model_instance()` y `get_offhand_pivot()`).
   - `_rebuild_weapon_in_socket()` limpia y reconstruye tanto el arma principal como el *offhand* (anclado a `LeftHandSocket` / `LeftHandBoneAttachment` cuando `dual_wield == true`).
   - `_refresh_weapon_visibility()` sincroniza la visibilidad de `_sword_pivot`, `_active_weapon_node`, `_offhand_pivot` y `_active_offhand_weapon_node`.
   - En `_update_combo_sword_trail_and_arc(...)`: cuando `_weapon_visual_profile.use_directional_arc_trail == true`, oculta `_sword_ribbon_trail_mesh` y renderiza **`_slash_arc_mesh`** en blanco nítido (`arc_vis_alpha = trail_color.a * slash_alpha`) orientado siempre **al frente (`+Z`)** con dirección acorde a cada golpe (`ATTACK_1` derecha→izquierda, `ATTACK_2` izquierda→derecha usando `rotation.z = PI` para conservar `+Z` frontal, `ATTACK_3` tajo vertical `rotation.z = -PI/2`, `CHARGE_ATTACK` arco frontal).
   - En `_apply_combat_weapon_and_slash_pose(...)`: cuando `not _is_ground_impact_vfx_enabled()`, se omiten por completo `_ground_impact_mesh`, `emit_grass_slash()`, `emit_grass_turf_gouge()`, `emit_grass_spin_swirl()` y `trigger_grass_wind_gust()`.

## 2. Archivos a Crear / Modificar

| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/assets/models/weapon/Daggers/dagger_fae.glb` | Crear | Modelo 3D exportado de `Dagger_Fae_Standalone` desde Blender. |
| `game/assets/resources/combat/fae_daggers_profile.tres` | Crear | Recurso `WeaponVisualProfile` dual-wield para Durazno. |
| `game/src/core/combat/weapon_visual_profile.gd` | Modificar | Añadir campos *offhand*, `use_directional_arc_trail`, `enable_ground_impact_vfx` y `create_default_for_model()`. |
| `game/src/adapters/godot_character_visual_adapter.gd` | Modificar | Instanciar/ocultar arma *offhand*, usar default por modelo, dibujar `SlashArcMesh` blanco direccional frontal y suprimir VFX de suelo. |
| `game/tests/unit/test_melee_combat.gd` | Modificar | Añadir pruebas para carga default de `fae_daggers_profile.tres`, dual-wield, trail blanco frontal sin suelo y compatibilidad con `executioner_sword_profile.tres`. |
| `docs/contexto_proyecto.md` | Modificar | Registrar `fae_daggers_profile.tres` y soporte dual-wield en la Matriz Canónica. |

## 3. Contratos, Modelos e Interfaces

### 3.1 Nuevas Propiedades de `WeaponVisualProfile`
```gdscript
const DEFAULT_FAE_DAGGERS_SCENE_PATH: String = "res://assets/models/weapon/Daggers/dagger_fae.glb"
const DEFAULT_FAE_DAGGERS_PROFILE_PATH: String = "res://assets/resources/combat/fae_daggers_profile.tres"

@export_group("Dual Wield (Offhand)")
@export var dual_wield: bool = false
@export var offhand_weapon_scene: PackedScene = null
@export_enum("mixamorig_LeftHand", "mixamorig_RightHand") var offhand_attach_bone_name: String = "mixamorig_LeftHand"
@export var offhand_grip_local_position: Vector3 = Vector3.ZERO
@export var offhand_grip_local_rotation_deg: Vector3 = Vector3.ZERO
@export var offhand_grip_local_scale: Vector3 = Vector3.ONE

@export_group("Trail & Impact VFX")
@export var use_directional_arc_trail: bool = false
@export var enable_ground_impact_vfx: bool = true

static func create_default_for_model(model_path: String) -> WeaponVisualProfile
```

### 3.2 Calibración de `fae_daggers_profile.tres`
- `weapon_id = "fae_daggers"`
- `dual_wield = true`
- `attach_bone_name = "mixamorig_RightHand"`, `grip_local_position = Vector3(-0.0192, 0.0959, 0.0139)`, `grip_local_rotation_deg = Vector3(38.95, -92.88, -6.29)`, `grip_local_scale = Vector3.ONE`
- `offhand_attach_bone_name = "mixamorig_LeftHand"`, `offhand_grip_local_position = Vector3(0.0150, 0.1062, 0.0161)`, `offhand_grip_local_rotation_deg = Vector3(36.55, 82.80, 16.85)`, `offhand_grip_local_scale = Vector3.ONE`
- `use_directional_arc_trail = true`, `enable_ground_impact_vfx = false`

## 4. Estrategia de Pruebas y Mocks (Obligatorio)

- **Casos de prueba unitarios (`game/tests/unit/test_melee_combat.gd`):**
  1. `test_durazno_equips_fae_daggers_dual_wield_by_default_and_preserves_sword`: verifica que Durazno carga `fae_daggers_profile.tres` con `dual_wield == true`, instancia nodos en `RightHand` y `LeftHand`, oculta ambos con `apply_combat_stance_mode(false)` y limpia correctamente al cambiar a `executioner_sword_profile.tres`.
  2. `test_fae_daggers_directional_white_trail_and_no_ground_vfx`: verifica que en `ATTACK_1`, `ATTACK_2`, `ATTACK_3` y `CHARGE_ATTACK` `SlashArcMesh` es visible con color blanco y posición frontal (`z > 0`), `SwordRibbonTrailMesh` permanece oculto y `GroundImpactShockwaveMesh` / `WindGustRingMesh` permanecen invisibles.
- **Verificación completa:** ejecutar `.\test.cmd` tras exportar e implementar todos los cambios.

## 5. Riesgos y Consideraciones Técnicas

- **Convención de ángulos en `BoneAttachment3D`:** Blender exporta `rotation_euler` en XYZ mientras Godot `Node3D.rotation_degrees` usa orden `YXZ`; los valores calculados (`to_euler('YXZ')`) ya están convertidos al orden nativo de Godot, y se verificará visualmente en Blender/Godot o mediante posición global de nodos si es necesario.
- **Limpieza de `_offhand_pivot` al cambiar `character_preset`:** `_clear_visual_rig_nodes()` debe reiniciar `_offhand_pivot = null` y `_active_offhand_weapon_node = null` para evitar referencias colgantes al cambiar entre Durazno y Kenney/KayKit.
