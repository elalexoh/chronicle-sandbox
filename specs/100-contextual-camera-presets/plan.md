# Plan Técnico: Cámara Contextual Automática y NPC Cubito en HUB

- **Spec Asociada**: `specs/100-contextual-camera-presets/spec.md`
- **Fecha**: 2026-11-19

## 1. Arquitectura y Diseño de Solución

1. **`ContextualCameraCore` (`game/src/core/camera/contextual_camera_core.gd`)**:
   - Clase pura `RefCounted` sin `SceneTree`.
   - `resolve_preset(in_boss_combat: bool, in_npc_interaction: bool) -> FollowCameraConfig.Preset`:
     - `in_npc_interaction` → `Preset.ACTION`
     - `in_boss_combat` → `Preset.PANORAMIC`
     - Ninguno → `Preset.DEFAULT`
   - Registra `_last_resolved_preset` para detectar transiciones (`step_context(in_boss_combat, in_npc_interaction) -> Dictionary` con `"changed"` y `"preset"`).

2. **`GodotFollowCameraAdapter` (`game/src/adapters/camera/godot_follow_camera_adapter.gd`)**:
   - Expone `@export var auto_contextual_camera: bool = true`.
   - En `step_follow(delta)` (cuando `not Engine.is_editor_hint()` y `auto_contextual_camera`):
     - Evalúa `in_boss_combat` consultando el grupo `"wyvern_boss"` (cualquier boss vivo cuyo `get_ai_state()` no sea `IDLE`, `RETURNING` ni `DEAD`).
     - Evalúa `in_npc_interaction` consultando el grupo `"npc_interactable"` (cualquier NPC con `is_interacting() == true`).
     - Si `ContextualCameraCore` reporta cambio, aplica `set_preset(next_preset, false)` (transición elástica suave).

3. **`GodotNpcInteractable` (`game/src/adapters/npc/godot_npc_interactable.gd`)**:
   - Nodo `Node3D` `@tool` reutilizable, registrado en el grupo `"npc_interactable"`.
   - Expone `@export_group("NPC")`: `npc_name`, `dialogue_lines` (`Array[String]`), `model_path` (por defecto `res://assets/models/characters/kenney_character.glb`), `npc_scale`, `interact_radius`, `exit_radius`, `label_offset_y`.
   - Instancia el modelo 3D, un `StaticBody3D` opcional para colisión física y un `Label3D` *billboard* encima del modelo (`npc_name`, prompt `[E/A] Hablar` al acercarse, y texto de diálogo sobre la cabeza mientras `is_interacting() == true`).
   - Maneja entrada de interacción (`E` / `Enter` / `JOY_BUTTON_A` / `JOY_BUTTON_B` dentro de `interact_radius`) y cierra automáticamente si se vuelve a pulsar al final del diálogo o si el jugador se aleja más de `exit_radius`.

4. **Integración en `hub_level.gd`**:
   - `_setup_npc()` instancia un `GodotNpcInteractable` ("GUÍA CUBITO") en `_world` con modelo `kenney_character.glb` cerca de la plaza (`Vector3(3.2, 0.0, 2.0)`).

---

## 2. Archivos a Crear / Modificar

| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/camera/contextual_camera_core.gd` | Crear | Resolución pura de preset por contexto (`ACTION` > `PANORAMIC` > `DEFAULT`). |
| `game/src/adapters/camera/godot_follow_camera_adapter.gd` | Modificar | `@export auto_contextual_camera`, detección de grupos `"wyvern_boss"` y `"npc_interactable"` y cambio suave de preset. |
| `game/src/adapters/npc/godot_npc_interactable.gd` | Crear | NPC universal `@tool` con modelo 3D, `Label3D` superior y ciclo de interacción/diálogo. |
| `game/levels/hub/hub_level.gd` | Modificar | Instanciar NPC Cubito interactuable en `_world`. |
| `game/tests/unit/test_contextual_camera.gd` | Crear | Pruebas unitarias de `ContextualCameraCore`, `GodotNpcInteractable`, `GodotFollowCameraAdapter` y presencia en `hub_level`. |
| `docs/contexto_proyecto.md` | Modificar | Actualizar Matriz Canónica e historial con Spec 100. |

---

## 3. Estrategia de Pruebas y Mocks
- Pruebas deterministas en `test_contextual_camera.gd` para `ContextualCameraCore`, integración simulada con `GodotWyvernBoss` (aggro → `PANORAMIC`, muerte/reset → `DEFAULT`), `GodotNpcInteractable` (`interact` → `ACTION`, salir/cerrar → `DEFAULT`), `auto_contextual_camera = false` y verificación en `hub_level.tscn`.
- Ejecución completa de `.\test.cmd`.
