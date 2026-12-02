# Especificación: Gameplay Scene-Agnostic y Portales Editables

- **ID**: `134-scene-agnostic-gameplay-bootstrap`
- **Estado**: Completado
- **Fecha**: 2026-12-01

## 1. Objetivo y Resumen
Unificar los 6 niveles y escenas jugables principales (`hub_level.gd`, `hub_town_prototype.gd`, `forest_level.gd`, `poc_sandbox.gd`, `tutorial_level.gd` y `main.gd`) bajo el orquestador universal `GodotLevelGameplayBootstrap` (`GodotPauseMenuHost`, `GodotPartyOrchestrator`, `GodotMagicSystemOrchestrator`), eliminando duplicación de menús START/Config, manejo manual de pausa/cámara/preferencias y orquestadores huérfanos. Adicionalmente, convertir `ReturnCrystalPortal` en un objeto `@tool` 100% editable desde el Inspector.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Centralización en `GodotLevelGameplayBootstrap`)**:
  - `GodotLevelGameplayBootstrap.handle_unhandled_input()` gestiona `KEY_ESCAPE`/`KEY_P`/`JOY_BUTTON_START` (pausa), `KEY_F1` (volver a BootSelector), atajos de cámara `KEY_C`/`KEY_Z`/`DPAD_LEFT`/`DPAD_RIGHT` (cuando `allow_camera_shortcuts = true`) y delegación al menú abierto.
  - `GodotLevelGameplayBootstrap.step_frame(delta)` ejecuta `step_for_player(delta)` en `_magic_orchestrator` (cuando existe) y `step_party(delta)` en `_party_orchestrator`.
  - Propaga `has_active_party` al jugador y sincroniza `PlayerSessionCore` al cambiar preferencias o presets de cámara.
- **RN-02 (Migración de los 6 niveles)**:
  - `hub_level.gd` y `hub_town_prototype.gd`: eliminan el `GodotMagicSystemOrchestrator` duplicado/huérfano, delegan `_unhandled_input` al bootstrap y retiran métodos muertos de menú/cámara.
  - `forest_level.gd`: migra menú START/Config, party y magia al bootstrap; conserva únicamente sus atajos propios de ambiente/colorimetría (`KEY_G`, `KEY_V`, presets visuales).
  - `poc_sandbox.gd`, `tutorial_level.gd` y `main.gd`: migran menú START/Config, party, magia y cámara al bootstrap manteniendo intactas sus mecánicas de nivel (cajas, bestiario, stages, wyvern) y sus tests existentes.
- **RN-03 (Portales Editables `@tool`)**: `ReturnCrystalPortal` (`return_crystal_portal.gd`) implementa `@tool`, `@export_group` ("Portal Config", "Visual"), `@export_file("*.tscn") var target_scene_path: String = PlayerSessionCore.SCENE_HUB`, setters reactivos en editor y transición modular mediante `GodotScreenTransitionAdapter`.
- **RN-04 (Fuera de alcance de escenas aisladas)**: `animation_showroom_level.gd` (visor 360°) y `sandbox_painted_valley.gd` permanecen fuera de esta migración.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Paridad de pausa, preferencias y cámara entre niveles
- **Dado** cualquiera de los 6 niveles migrados usando `GodotLevelGameplayBootstrap`
- **Cuando** se presiona `ESC`/`START` o se cambia el preset de cámara (`C`/`Z`)
- **Entonces** el bootstrap abre/cierra `GodotPauseMenuHost` o cicla la cámara y sincroniza `PlayerSessionCore` de forma idéntica en todas las escenas.

### Escenario 2: Portal editable en Editor
- **Dado** una instancia de `ReturnCrystalPortal` en el editor
- **Cuando** se modifican `target_scene_path`, `portal_color` o `prompt_text` en el Inspector
- **Entonces** el visual y el texto del portal se actualizan inmediatamente (`@tool`) y en runtime transicionan a `target_scene_path`.

### Escenario 3: Suite completa en verde
- **Dado** los 6 niveles migrados y `ReturnCrystalPortal` actualizado
- **Cuando** se ejecuta `.\test.cmd`
- **Entonces** todos los tests unitarios y de integración existentes + nuevos tests pasan con `0` fallos.
