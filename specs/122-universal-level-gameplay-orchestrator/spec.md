# Especificación: Orquestador Universal de Nivel (Scene-Agnostic + Editor-First)

- **ID**: `122-universal-level-gameplay-orchestrator`
- **Estado**: Borrador
- **Fecha**: 2026-11-26

## 1. Objetivo y Resumen
Eliminar la duplicación masiva de cableado de jugador, menús, party, magia, transiciones y pixelado entre escenas, garantizando la regla constitucional **Scene-Agnostic Gameplay Architecture** y la arquitectura **Editor-First (`@tool`)** en todo el proyecto:
1. Crear `GodotLevelGameplayBootstrap` y `GodotPauseMenuHost` en `game/src/adapters/level/` como orquestadores universales compartidos.
2. Migrar los 5 niveles jugables (`tutorial_level.gd`, `hub_level.gd`, `hub_town_prototype.gd`, `forest_level.gd`, `poc_sandbox.gd`) y `main.gd`, además de compartir menú/input con `animation_showroom_level.gd`.
3. Centralizar rutas de escenas y catálogos de modelos en `PlayerSessionCore` (SSOT), corregir `boot_selector.gd`, encapsular `StartMenuCore` con setters públicos y proteger todos los `@tool` con `Engine.is_editor_hint()`.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (`GodotLevelGameplayBootstrap` y `GodotPauseMenuHost`)**:
  - Centraliza la inicialización y ciclo de: `StartMenuCore`, `GodotClassicConfigMenuAdapter`, `GodotFfPauseMenuAdapter` (con tamaño uniforme `680×420` centrado), `GodotPartyOrchestrator`, `GodotMagicSystemOrchestrator`, `GodotScreenTransitionAdapter`, escala de pixelado real (`PlayerSessionCore` + `SubViewport` / `Viewport.scaling_3d_scale`) y manejo de `_unhandled_input()`.
  - Soporta configuración declarativa (`allow_magic`, `allow_party`, `spawn_ally_in_scene`, `return_scene_path`, `available_config_options`, `show_pixel_scale_option`).
- **RN-02 (Paridad de Party, Roster y Magia)**:
  - Toda escena usa `PlayerSessionCore.get_party_roster().get_active_stats()` (eliminando instancias sueltas de `ClavatStatsCore.new()` en `tutorial_level.gd` y `poc_sandbox.gd`).
  - Al dispararse `leader_changed` en `GodotPartyOrchestrator`, `GodotLevelGameplayBootstrap` siempre re-vincula `_magic_orchestrator.rebind_active_player(new_leader)`, sincroniza `camera_relative_axes` / `camera_yaw_offset_rad` y actualiza la referencia activa en todos los niveles.
- **RN-03 (Eliminación de Polling Ad-Hoc y Doble Polling)**:
  - Se elimina la llamada duplicada a `player.get_input_adapter().poll_frame()` en `main.gd`.
  - Se elimina la lectura directa de `Input.get_joy_axis(0, ...)` en `animation_showroom_level.gd` delegando en `GodotPlayerInputAdapter` / `PlayerInputPort`.
- **RN-04 (Encapsulación de `StartMenuCore`)**:
  - `StartMenuCore` expone setters públicos (`set_free_360_movement`, `set_smooth_character_turn`, `set_stepped_15fps`, `set_show_debug_telemetry`, `set_camera_relative_axes`, etc.) y `PlayerSessionCore.apply_to_start_menu()` más todos los adaptadores dejan de mutar sus campos privados `_...`.
- **RN-05 (SSOT de Rutas de Escenas y Catálogos de Modelos)**:
  - `PlayerSessionCore` centraliza las constantes canónicas de rutas (`SCENE_BOOT_SELECTOR`, `SCENE_HUB`, `SCENE_TUTORIAL_DUNGEON`, `SCENE_FOREST`, `SCENE_POC_SANDBOX`, `SCENE_SHOWROOM`) eliminando constantes duplicadas en los niveles.
  - `forest_level.gd` y `animation_showroom_level.gd` consumen `PlayerSessionCore.get_catalog()` / `GodotPlayerController.CharacterPreset` en lugar de mantener catálogos locales con modelos retirados (`kaykit_knight.glb`, `skeleton_warrior`).
  - `boot_selector.gd` enruta el botón Tutorial a `tutorial_level.tscn` (no a `main.tscn`) y corrige `_nav_buttons` / `focus_neighbor_*` para cubrir todos los botones visibles.
- **RN-06 (Cumplimiento *Editor-First* y `@tool` seguro)**:
  - `hub_town_prototype.gd` incorpora `@tool` y elimina la sobrescritura hardcodeada `_player.setup(null, 1.4, 0.35)` (al igual que `poc_sandbox.gd`).
  - Todos los niveles `@tool` (`tutorial_level.gd`, `hub_level.gd`, `hub_town_prototype.gd`, `forest_level.gd`, `poc_sandbox.gd`, `main.gd`) y `godot_chronicle_prop.gd` protegen `_ready()` / `_process()` / `_physics_process()` de simulación runtime con `if Engine.is_editor_hint(): return` (manteniendo intacta la reactividad visual en editor).

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Paridad de Menú, Magia y Cambio de Líder entre Escenas
- **Dado** cualquier nivel migrado (`tutorial_level`, `hub_level`, `hub_town_prototype`, `forest_level`, `poc_sandbox`, `main`)
- **Cuando** el jugador abre el menú `START`, cambia el pixelado o alterna el líder del grupo (`Durazno` ↔ `El Cruzado`)
- **Entonces** el panel se muestra uniforme (`680×420`), el pixelado actualiza `PlayerSessionCore` y el viewport activo, y `GodotMagicSystemOrchestrator` se re-vincula al nuevo líder en todas las escenas.

### Escenario 2: Encapsulación de `StartMenuCore` y SSOT de Rutas/Modelos
- **Dado** `StartMenuCore` y `PlayerSessionCore`
- **Cuando** se sincronizan preferencias desde `PlayerSessionCore.apply_to_start_menu()` o desde un nivel
- **Entonces** solo se invocan setters públicos de `StartMenuCore` y todas las escenas resuelven rutas y modelos desde `PlayerSessionCore` sin catálogos obsoletos.

### Escenario 3: Seguridad `@tool` en Editor y `boot_selector.gd`
- **Dado** los scripts `@tool` de niveles y `boot_selector.gd`
- **Cuando** se ejecutan en modo editor (`Engine.is_editor_hint() == true`) o se navega el `boot_selector` con mando/teclado
- **Entonces** no se ejecuta lógica de simulación ni polling runtime en editor, y el `boot_selector` navega por todos los botones visibles enviando Tutorial a `tutorial_level.tscn`.

## 4. Casos Borde y Manejo de Errores
- Si una escena no posee `SubViewportContainer` (viewport raíz directo), el selector de pixelado aplica `scaling_3d_scale` al `Viewport` raíz o degrada de forma segura sin errores nulos.
- Si `allow_party` o `allow_magic` es `false` en la configuración declarativa del bootstrap, el orquestador omite instanciar esos subsistemas manteniendo funcional el menú y el input.

## 5. Fuera de Alcance (Out of Scope)
- Corrección de bugs de progresión/inventario multi-personaje (`StartMenuCore` equip/consumables, `ClavatStatsCore` ATK/MAG) e integración de `GodotPushableBox` / `EnemyBestiaryCatalog` / `side_goblins` en `poc_sandbox` (se abordarán en la Spec 123).
- División estructural de God-Objects (`godot_character_visual_adapter.gd`, `forest_level.gd` environment, `godot_combat_arena_adapter.gd`).
