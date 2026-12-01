# Plan Técnico: Orquestador Universal de Nivel (Scene-Agnostic + Editor-First)

- **Spec Asociada**: `specs/122-universal-level-gameplay-orchestrator/spec.md`
- **Fecha**: 2026-11-26

## 1. Arquitectura y Diseño de Solución

### 1.1 Encapsulación y SSOT en `Core` (`StartMenuCore` y `PlayerSessionCore`)
- **`game/src/core/ui/start_menu_core.gd`**:
  - Exponer setters públicos tipados: `set_free_360_movement(enabled: bool)`, `set_camera_relative_axes(enabled: bool)`, `set_smooth_character_turn(enabled: bool)`, `set_stepped_15fps(enabled: bool)`, `set_show_debug_hitbox(enabled: bool)`, `set_show_debug_telemetry(enabled: bool)`.
- **`game/src/core/player/player_session_core.gd`**:
  - Añadir constantes canónicas de rutas de escenas (`SCENE_BOOT_SELECTOR`, `SCENE_HUB`, `SCENE_TUTORIAL_DUNGEON`, `SCENE_FOREST`, `SCENE_HUB_TOWN_PROTOTYPE`, `SCENE_POC_SANDBOX`, `SCENE_SHOWROOM`, `SCENE_MAIN`).
  - Actualizar `apply_to_start_menu(menu)` para invocar exclusivamente los setters públicos de `StartMenuCore`.

### 1.2 Orquestadores Universales (`game/src/adapters/level/`)
- **`GodotPauseMenuHost` (`game/src/adapters/ui/godot_pause_menu_host.gd`)**:
  - Encapsula el `CanvasLayer` modal, el panel centrado uniforme de **`680×420`** (`PanelContainer` con estilo JRPG clásico), el `GodotFfPauseMenuAdapter` y el `GodotClassicConfigMenuAdapter`.
  - Gestiona `open()`, `close()`, `refresh()`, `is_open()`, sincronización de preferencias con `PlayerSessionCore` y callback de retorno a escena (`return_requested`).
  - Aplica de verdad el selector de pixelado (`pixel_scale_changed`) actualizando `PlayerSessionCore.set_active_pixel_scale(scale)` y la resolución/escala del `SubViewport` o `Viewport.scaling_3d_scale` activo.
- **`GodotLevelGameplayBootstrap` (`game/src/adapters/level/godot_level_gameplay_bootstrap.gd`)**:
  - Nodo adaptador reutilizable que compone:
    - Referencia al `GodotPlayerController` activo + `PlayerSessionCore.get_party_roster().get_active_stats()`.
    - `GodotPartyOrchestrator` (opcional vía `allow_party`, `spawn_ally_in_scene`), conectando `leader_changed` para re-vincular automáticamente `GodotMagicSystemOrchestrator.rebind_active_player(new_leader)`, sincronizar `camera_relative_axes` / `camera_yaw_offset_rad` y notificar al nivel.
    - `GodotMagicSystemOrchestrator` (opcional vía `allow_magic`).
    - `GodotPauseMenuHost` + `GodotScreenTransitionAdapter`.
    - `_unhandled_input(event)`: gestiona `START`/`ESC` (abrir/cerrar pausa), navegación de menú, atajos `D-Pad` de cámara (`FollowCameraCore`) cuando no colisionan con party, y retorno rápido `F1` a `PlayerSessionCore.SCENE_BOOT_SELECTOR`.

### 1.3 Migración de Niveles, `boot_selector.gd` y Guardas `@tool`
- Migrar `tutorial_level.gd`, `hub_level.gd`, `hub_town_prototype.gd`, `forest_level.gd`, `poc_sandbox.gd` y `main.gd` para delegar menús, party, magia, pixelado e input de pausa en `GodotLevelGameplayBootstrap` (y `GodotPauseMenuHost` en `animation_showroom_level.gd`).
- Eliminar el doble `poll_frame()` en `main.gd` y la lectura directa `Input.get_joy_axis(0, ...)` en `animation_showroom_level.gd`.
- Reemplazar los catálogos obsoletos en `forest_level.gd` y `animation_showroom_level.gd` por `PlayerSessionCore.get_catalog()`.
- Corregir `boot_selector.gd`: Tutorial → `PlayerSessionCore.SCENE_TUTORIAL_DUNGEON`, alinear `_nav_buttons` y `focus_neighbor_*` con todos los botones visibles.
- Añadir `@tool` a `hub_town_prototype.gd`, eliminar `_player.setup(null, 1.4, 0.35)` en `hub_town_prototype.gd` y `poc_sandbox.gd`, y añadir guardas `if Engine.is_editor_hint(): return` en `_ready()`/`_process()`/`_physics_process()` de simulación en todos los niveles `@tool` y `godot_chronicle_prop.gd`.

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/ui/start_menu_core.gd` | Modificar | Exponer setters públicos de configuración |
| `game/src/core/player/player_session_core.gd` | Modificar | Constantes `SCENE_*` SSOT + usar setters en `apply_to_start_menu` |
| `game/src/adapters/ui/godot_pause_menu_host.gd` | Crear | Host uniforme `680×420` de menú FF/Config + pixelado real |
| `game/src/adapters/level/godot_level_gameplay_bootstrap.gd` | Crear | Orquestador universal Scene-Agnostic (Party/Magia/Pausa/Input/Transición) |
| `game/levels/tutorial/tutorial_level.gd` | Modificar | Migrar a Bootstrap + guarda `@tool` + `PartyRosterCore` |
| `game/levels/hub/hub_level.gd` | Modificar | Migrar a Bootstrap + guarda `@tool` + `SCENE_*` SSOT |
| `game/levels/hub_town_prototype/hub_town_prototype.gd` | Modificar | Añadir `@tool`, quitar `_player.setup(...)`, migrar a Bootstrap |
| `game/levels/forest/forest_level.gd` | Modificar | Migrar a Bootstrap + quitar catálogo obsoleto + guarda `@tool` |
| `game/levels/poc_sandbox/poc_sandbox.gd` | Modificar | Migrar a Bootstrap + quitar `_player.setup(...)` + `PartyRosterCore` |
| `game/src/scenes/main.gd` | Modificar | Migrar a Bootstrap + quitar doble `poll_frame()` + guarda `@tool` |
| `game/src/scenes/showroom/animation_showroom_level.gd` | Modificar | Usar `GodotPauseMenuHost`, `PlayerSessionCore.get_catalog()` y `PlayerInputPort` |
| `game/src/scenes/boot_selector.gd` | Modificar | Tutorial → `tutorial_level.tscn` + foco completo `_nav_buttons` |
| `game/src/adapters/props/godot_chronicle_prop.gd` | Modificar | Guarda `Engine.is_editor_hint()` en `_process` |
| `game/tests/unit/test_universal_level_bootstrap.gd` | Crear | Pruebas unitarias de `GodotLevelGameplayBootstrap`, `GodotPauseMenuHost` y `StartMenuCore` setters |

## 3. Estrategia de Pruebas y Mocks (Obligatorio)
- **Mocks / Fakes requeridos**: `FakePlayerInput` y `FakeCharacterVisual` para probar `StartMenuCore` setters, `GodotPauseMenuHost` (`680×420`, pixelado real) y `GodotLevelGameplayBootstrap` (`rebind_active_player` al cambiar líder) en modo headless.
- **Suite existente**: Ejecutar `.\test.cmd` completo verificando que todos los tests de niveles (`test_tutorial_level.gd`, `test_central_hub_level.gd`, `test_hub_town_prototype.gd`, `test_forest_level.gd`, `test_poc_sandbox.gd`, `test_boot_selector.gd`, `test_showroom_universal_parity.gd`, `test_global_session_parity.gd`) pasan sin `Parse Error` ni `SCRIPT ERROR`.

## 4. Riesgos y Consideraciones Técnicas
- **Compatibilidad de escenas `.tscn` existentes**: Los controladores de nivel conservan sus getters públicos (`get_player()`, `get_quest_journal()`, etc.) para no romper tests existentes, delegando internamente en `GodotLevelGameplayBootstrap`.
- **Diferencias de menú por escena**: Cada nivel pasa un diccionario declarativo de opciones al Bootstrap (p. ej. `allow_magic`, `allow_party`, `show_pixel_scale`, `return_scene_path`) para mantener su comportamiento específico sin duplicar código.
