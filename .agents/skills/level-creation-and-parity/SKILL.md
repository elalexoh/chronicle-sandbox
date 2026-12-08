---
name: level-creation-and-parity
description: >-
  Estándar obligatorio para crear o modificar niveles jugables en `game/levels/` con paridad 1:1,
  arquitectura Editor-First (@tool), pixelado retro sin ocultar nodos en el editor 3D,
  inicialización transversal mediante `GodotLevelGameplayBootstrap` y perfil unificado de controles.
  Úsese al crear cualquier nivel nuevo, sandbox jugable o escena de mundo 3D.
---

# Skill: Creación de Niveles Jugables y Paridad 1:1 (`level-creation-and-parity`)

Esta skill define el estándar autocontenido para que todo nuevo nivel o sandbox jugable creado en `game/levels/<nombre>/` sea 100% editable en el Editor 3D de Godot y respete las mecánicas transversales del proyecto.

---

## 1. Ubicación y Nomenclatura
- **Niveles y sandboxes jugables:** Siempre van en `game/levels/<nombre_nivel>/` (ej. `game/levels/<nombre>/<nombre>_level.tscn` + `.gd`).
- **Prohibido** colocar niveles jugables dentro de `game/src/scenes/` (reservado para prefabs reutilizables como `player_character.tscn`, props, UI o sistemas).
- **Cristal obligatorio en el Hub:** Toda habitación o nivel jugable DEBE tener su cristal/portal de acceso en `hub_level.tscn` + `hub_level.gd` (`Portal_<id>`).
- Registrar el acceso en `BootSelector` (`game/src/scenes/boot_selector.gd`) cuando corresponda y añadir prueba unitaria en `game/tests/unit/`.

---

## 2. Jerarquía de Escena (Editor-First + Pixelado Retro)

Para que el terreno (`CyclopsBlock`), props y `PlayerCharacter` sean **visibles y editables en el Viewport 3D del editor** (incluyendo plugins como `Pincel Cyclops`) y al mismo tiempo el juego tenga **pixelado retro configurable**, usar esta jerarquía exacta:

```text
<NivelRoot> (Node3D, @tool, script del nivel)
├── SubViewportContainer (stretch = true, stretch_shrink = 1, mouse_filter = 2)
│   └── SubViewport (own_world_3d = false)
│       └── MainCamera3D (Camera3D, current = true)
├── WorldEnvironment (Environment configurable desde Inspector)
├── DirectionalLight3D
├── Block_0 / Geometría / Props / Managers (@tool)
├── PlayerCharacter (instancia de res://src/scenes/player/player_character.tscn)
├── HubReturnPortal (ReturnCrystalPortal, movible en editor, target_scene_path -> SCENE_HUB por defecto)
└── FollowCamera (GodotFollowCameraAdapter, camera_profile = global_camera_profile.tres)
    ├── camera_node -> ../SubViewportContainer/SubViewport/MainCamera3D
    └── target_node -> ../PlayerCharacter
```

### Reglas críticas de jerarquía y colisión:
1. **Nunca** meter `PlayerCharacter`, `CyclopsBlock` ni props dentro del `SubViewport` si se espera editarlos/pintarlos en el editor 3D.
2. `SubViewport` debe mantener `own_world_3d = false` (valor por defecto) para renderizar el `World3D` de la raíz.
3. `SubViewportContainer` debe tener `mouse_filter = 2` (`MOUSE_FILTER_IGNORE`) para no bloquear clics ni menús.
4. **Salida TP obligatoria y movible en Editor:** Todo nivel DEBE incluir al menos un `ReturnCrystalPortal` (`HubReturnPortal`) en la raíz (movible libremente en el editor 3D) con `target_scene_path` apuntando por defecto a `PlayerSessionCore.SCENE_HUB`.
5. **Bordes transitables seguros:** Solo se debe poder caminar sobre el suelo/bloques transitables; los bordes expuestos del mapa sin camino/conexión deben tener colisión invisible (`StaticBody3D` / muros de borde) para impedir atravesarlos o caer al vacío.
6. La resolución de cámara transversal en sistemas compartidos (`GodotPlayerController`, `GodotCharacterVisualAdapter`, `GodotMagicVisualAdapter`) debe usar `GodotFollowCameraAdapter.resolve_active_camera_for_node(node)`, nunca `get_viewport().get_camera_3d()` directo (que devolvería `null` cuando `MainCamera3D` vive en un `SubViewport`).

---

## 3. Fondo Limpio y Configuración `@tool` en Inspector

- En juego no debe verse el fondo gris/azul por defecto del motor salvo que el diseñador elija cielo explícitamente.
- Exponer en el script `@tool` del nivel con setters reactivos (sin sobrescribir `stretch_shrink` localmente; la escala de pixelado `1x` por defecto es transversal desde `PlayerSessionCore` + `GodotLevelGameplayBootstrap`):
  - `@export_group("Fondo de Escena")`:
    - `background_style` (`"Color Sólido"` = `0` por defecto, `"Cielo"` = `1`)
    - `background_color` (`Color(0, 0, 0, 1)` negro por defecto)
    - `fog_enabled_in_scene` (`false` por defecto en sandboxes limpios)
- Proteger la lógica de gameplay en `_process`, `_physics_process` y `_unhandled_input` con `if Engine.is_editor_hint(): return`.

---

## 4. Contrato Obligatorio de Runtime (`GodotLevelGameplayBootstrap`)

Todo nivel jugable debe inicializar jugador, cámara y bootstrap siguiendo exactamente este contrato en `_ready()` (solo fuera del editor):

1. **Jugador (`GodotPlayerController`):**
   - Si no existe en escena, instanciar `player_character.tscn` y calcular el spawn por defecto en el **centro superior** del bloque/suelo principal (AABB / `global_transform`, sin pisar ni borrar datos de terreno/follaje).
   - Llamar explícitamente:
     ```gdscript
     _player.setup(null, 1.4, 0.35)
     var session_path: String = PlayerSessionCore.get_active_model_path()
     if session_path != "":
         _player.switch_model(session_path)
     _player.enable_auto_physics_step(true)
     ```
2. **Cámara (`GodotFollowCameraAdapter`):**
   - Buscar `SubViewportContainer/SubViewport/MainCamera3D` (con fallback a `find_child("MainCamera3D", true, false)`). Nunca crear una segunda `Camera3D` en la raíz si ya existe en el `SubViewport`.
   - Configurar preset activo y hacer `snap_to_target`:
     ```gdscript
     _camera_adapter.preset = PlayerSessionCore.get_active_camera_preset() as FollowCameraConfig.Preset
     _camera_adapter.setup(_player, cam_node)
     var p_pos: Vector3 = _player.global_position if is_inside_tree() else _player.position
     _camera_adapter.snap_to_target(p_pos)
     ```
   - Actualizar el seguimiento en `_physics_process(delta)` (no en `_process`) cuando la UI no esté bloqueada:
     `_camera_adapter.step(dt, p_pos)`.
3. **Bootstrap Universal (`GodotLevelGameplayBootstrap` — Todo habilitado por defecto):**
   - Crear `CanvasLayer` para HUD/Menú y llamar `_bootstrap_gameplay.setup(self, _player, _camera_adapter, arena_or_null, inventory_core, hud_layer, cfg)` habilitando **por defecto**:
     - `allow_party = true`, `spawn_ally_in_scene = true`, `allow_magic = true`, `return_scene_path = PlayerSessionCore.SCENE_HUB`
     - `allow_camera_shortcuts = true`, `allow_sun_control = true`, `allow_colorimetry_shortcuts = true`
     - `sun_light_node` y `world_environment_node`
     - Inventario inicial con magicite (`Fire`, `Cure`) si no se provee otro.
   - Conectar señales obligatorias:
     - `leader_changed`: actualizar referencia `_player = new_leader` para que la cámara siga al líder activo.
     - `pause_state_changed`: `_player.enable_auto_physics_step(not open_now)`.
   - Delegar `_process(delta)` -> `_bootstrap_gameplay.step_frame(dt)` y `_unhandled_input(event)` -> `_bootstrap_gameplay.handle_unhandled_input(event)`.

---

## 5. Perfil Canónico de Controles (Sin Colisiones)

Al añadir controles específicos de nivel, **prohibido** colisionar con el perfil transversal:
- **Movimiento:** `W A S D` / Stick Izquierdo.
- **Ajuste continuo de cámara (órbita suave):** Flechas `← → ↑ ↓`.
- **Presets de cámara:** `C` / `Z` (y `DPad Izq/Der`).
- **Escalado de pixelado:** `1`–`6` (`1x, 2x, 3x, 4x, 6x, 8x`).
- **Colorimetría:** `7`–`0`, `G`, `RePág` / `AvPág` (y `DPad Arriba/Abajo`).
- **Cambio de líder de party (`switch_party`):** `N` / `L3` / `R3`.
- **Acciones DS:** `Espacio`/`A` (Saltar B), `J`/`K`/`Enter`/Click Izq/`B` (Atacar A), `F`/`I`/Click Der/`Y` (Levantar X), `Shift`/`U`/`Y`/`X` (Magia Y), `Q`/`Tab`/`LB` (L), `E`/`RB` (R).
- **Sistema y Debug:** `Esc`/`P`/`Start` (Pausa), `F1` (BootSelector), `Tab`/`Select` (`JOY_BUTTON_BACK`) para alternar Modo Debug (`DebugModeBadge`, `show_debug_hitbox` y mallas `_DebugColMesh` de colisiones in-game).
- **Portales / Baldosa TP (`ReturnCrystalPortal`):** Misma interacción que el Hub (`E` / `Enter` en teclado, `B` / `X` en mando). Soporta `portal_style = 1` (`Baldosa Suelo`) para ocupar poco espacio y suprime `combat_enabled` automáticamente mientras el jugador está encima para no atacar al interactuar.
- **Sol:** Stick Derecho / `[` `]` `-` `=` (en todos los niveles excepto Showroom).

---

## 6. Checklist de Verificación Antes de Cerrar
- [ ] En el Editor 3D se ven y seleccionan `Block_*`, props, `HubReturnPortal` (en `Baldosa Suelo` si es compacto) y `PlayerCharacter` sin entrar al `SubViewport`.
- [ ] En ejecución: fondo negro limpio (o configurado), colisiones ocultas por defecto (`tree.debug_collisions_hint = false`), y pixelado funcionando con teclas `1`–`6` y desde menú de pausa.
- [ ] Al pulsar `Tab` o `Select` (`JOY_BUTTON_BACK`) se muestran/ocultan `DebugModeBadge`, hitboxes y mallas de colisión (`_DebugColMesh`) en vivo.
- [ ] Movimiento del personaje orientado respecto a la cámara del `SubViewport` (a 60 Hz y salto métrico de `1.20 m`) y bordes expuestos bloqueados con `BorderWalls`.
- [ ] Baldosa/Cristal TP (`HubReturnPortal`) interactúa con `E`/`Enter`/`B`/`X` sin atacar y regresa al Hub; el Hub Central (`hub_level`) tiene el cristal de entrada `Portal_<nombre>`.
- [ ] Cámara sigue al jugador en `_physics_process`, `C`/`Z` cambian presets, flechas orbitan suavemente sin tirones y colorimetría (`7`–`0`/`G`/`RePág`/`AvPág`) responde en vivo.
- [ ] Prueba unitaria propia en `game/tests/unit/` pasando en `.\test.cmd` sin `Parse Error` ni `SCRIPT ERROR`.

---

## 7. Estándar Obligatorio para Mazmorras Multi-Stage (`StageMapRoot` + `StageSequence`)

Cuando un nivel cargue múltiples `stage_*.tscn` mediante `GodotStageMapReader` y `GodotStageLoader`, **es obligatorio** cumplir además estas 7 reglas:

1. **Geometría Cyclops real en Editor (`Decor/CyclopsBlocks`):**
   - Cada `stage_*.tscn` debe incluir `Decor/CyclopsBlocks/Block_Floor_Main` y sus plataformas/escalones como nodos `CyclopsBlock` con `mesh_vector_data` reales (nunca depender solo de `FloorAreaMarker` en runtime ni usar `BoxMesh` sin colisión).
2. **`HubReturnPortal` editable en Sala 1 (`Decor/HubReturnPortal`):**
   - Colocar `HubReturnPortal` (`ReturnCrystalPortal`, `trigger_radius <= 1.2`) dentro de `Decor/` de `stage_01.tscn` para que el diseñador pueda verlo y moverlo en el editor 3D sobre la geometría de la sala.
   - En el controlador del nivel, usar `set_portal_enabled(...)` para apagar completamente su `Area3D` e input fuera de Stage 1 y desactivar el portal fallback raíz si el stage ya trae uno.
3. **Puertas Norte/Sur visibles con `CyclopsBlocks`:**
   - Como `GodotArenaBuilderAdapter` omite muros y puertas procedurales cuando `has_cyclops_geometry() == true`, el controlador del nivel debe garantizar la representación visual y colisión de `NorthGate` (`[CERRADA]` / `[ABIERTA]`) y `SouthGate` (`[REGRESO]`).
4. **Paridad 1:1 de Maquetas Editor ↔ In-Game (`CarryableMarker`, `WeightSwitchMarker`, `CrystalPedestalMarker`), física 3D y refresco:**
   - **Cero modelos `.glb` externos ni marcadores translúcidos en maquetas:** `CarryableMarker`, `WeightSwitchMarker` y `CrystalPedestalMarker` deben renderizar en el Editor 3D (`_enter_tree()` + `_ready()` vía `StageMarkerBase.build_blockout_preview_node(...)`) exactamente el mismo `BoxMesh` opaco (`SHADING_MODE_PER_VERTEX`), apoyado al ras del suelo (`y = size.y * 0.5`), con su código de color distintivo (ámbar para barriles, cian emisivo para llaves, dorado para placas, azul acero para pedestales) y `Label3D` compacto (`pixel_size = 0.005`, `font_size = 22`, `outline_size = 6`, `TEXTURE_FILTER_NEAREST`, `no_depth_test = true`).
   - Ejecutar `LiftAndCarryCore.step_interaction(...)` pasando `get_facing_angle_rad()`, `_stage_puzzle_core` (`DungeonPuzzleCore` para magnetismo en placas/pedestales) y `_arena_layout_config` (límites del mapa); actualizar `set_ground_y(p_pos.y)` mientras está `CARRIED`, y resolver colisiones 3D post-step (`_resolve_thrown_carryable_collisions` con `hit_from_inside = true`) contra bloques `1u`/`2u` y muros.
   - Si `allow_magic = true` sin `GodotCombatArenaAdapter`, invocar `magic_orch.step_for_player(...)` en `_physics_process` y proyectar verticalmente el *Target Ring* (`_resolve_ring_ground_y` con `max_step_height >= 3.2`) para interactuar sobre repisas elevadas (`2.6u+`).
   - Garantizar **exclusión mutua** entre cargar (`LiftAndCarryCore`) y empujar/jalar cajas (`GodotPushBoxOrchestrator`) mediante `set_carrying_state()` / `set_carryable_near()` / `is_push_box_active()`, y soportar siempre **teclado + gamepad** en props interactuables (nunca hardcodear solo `KEY_E`).
   - Al cambiar de stage, refrescar `GodotPushBoxOrchestrator.refresh_scene_elements()` y validar `is_instance_valid(raw)` antes de castear al limpiar nodos.
5. **Validación integral en test headless antes de entregar:**
   - El test en `game/tests/unit/` debe instanciar la escena raíz en `SceneTree`, verificar `entry_spawn`, ejecutar `_physics_process()` (cámara + `is_ui_blocked()`), probar `_transition_to_stage()` y comprobar la creación de vistas `Carryable_*` sin errores en consola.
6. **Persistencia de estado entre stages y enrutamiento:**
   - Al viajar entre stages dentro de la misma mazmorra, el controlador debe persistir el estado de receptores, obstáculos despejados, cofres y puertas abiertas (`export_stage_state()` / `import_stage_state()`) para no reiniciar salas ya resueltas al regresar.
   - Los portales entre escenas deben soportar `target_spawn_id` para posicionar al jugador en el punto exacto de destino.
7. **Combate y postura contextual (Pregunta obligatoria al crear nivel):**
   - Antes de implementar cualquier nivel nuevo, **preguntar siempre al usuario** si el nivel tendrá **combate habilitado** (postura alerta con arma) o será **pacífico / maqueta sin combate** (postura relajada).
8. **Baldosas de Utilidad `@tool`, Interacción Explícita y Sin Auto-Recarga Legada:**
   - Toda utilidad de suelo (`GodotNacarFountain`, `GodotBoxResetTile`) debe implementarse como nodo `@tool` (`_enter_tree()` + `_ready()`) con geometría de **baldosa plana rasante al suelo** (`BoxMesh`, `y = tile_size.y * 0.5`) para no confundirse con receptores mágicos o props altos.
   - Las baldosas de utilidad se activan únicamente estando encima y pulsando explícitamente `E` / `Y` (vía `_unhandled_input`), nunca de forma pasiva al pisarlas.
   - En niveles/mazmorras fuera de `TestArena`, desactivar explícitamente el altar central legado (`caster.get_config().elemental_altar_enabled = false`) junto con `infinite_magicite_for_testing = false`.
