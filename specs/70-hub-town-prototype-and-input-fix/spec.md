# Especificación: HubTownPrototype y Corrección de InputDeviceCore

- **ID**: `70-hub-town-prototype-and-input-fix`
- **Estado**: Completado
- **Fecha**: 2026-11-15

## 1. Objetivo y Resumen
1. Solucionar el error en tiempo de ejecución al entrar a la zona de prototipado:
   `InicioLevel._unhandled_input: Invalid call. Nonexistent function 'handle_input_event' in base 'RefCounted (InputDeviceCore)'` en `inicio_level.gd:189`.
2. Estandarizar los nombres de los mapas al idioma inglés, renombrando el mapa de prototipado `inicio` a `HubTownPrototype`:
   - Carpeta: `game/levels/hub_town_prototype/`
   - Script: `hub_town_prototype.gd` con `class_name HubTownPrototype`
   - Escena: `hub_town_prototype.tscn` con nodo raíz `HubTownPrototype`
   - Títulos y leyendas visuales (HUD, portal en Hub, selector de arranque) en inglés: `"Hub Town Prototype"`.
3. Mantener compatibilidad defensiva en `InputDeviceCore` agregando el alias `handle_input_event(event: InputEvent) -> bool` delegando en `process_input_event(event)`.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Input Robustness)**: `InputDeviceCore` debe exponer tanto `process_input_event(event: InputEvent) -> bool` como el método alias `handle_input_event(event: InputEvent) -> bool` para prevenir cualquier desincronización o crash en controladores de nivel.
- **RN-02 (Map Naming in English)**: Todos los niveles deben estar nombrados en inglés de manera consistente:
  - `game/levels/forest/forest_level.tscn` -> `ForestLevel`
  - `game/levels/hub/hub_level.tscn` -> `CentralHubLevel`
  - `game/levels/tutorial/tutorial_level.tscn` -> `TutorialLevel`
  - `game/levels/hub_town_prototype/hub_town_prototype.tscn` -> `HubTownPrototype`
- **RN-03 (Referential Integrity)**: Actualizar todas las referencias cruzadas:
  - `PATH_HUB_TOWN_SCENE = "res://levels/hub_town_prototype/hub_town_prototype.tscn"` en `hub_level.gd`.
  - `boot_selector.gd`: botón 4 actualizado a `Hub Town Prototype` con ruta a la nueva escena.
  - Actualizar pruebas unitarias (`test_hub_town_prototype.gd`, `test_boot_selector.gd`, `test_central_hub_level.gd`, `test_dpad_camera_shortcuts.gd`, `test_universal_player_scene.gd`).
- **RN-04 (Editor-First Preservation)**: Preservar la arquitectura declarativa de `player_node: GodotPlayerController` en `hub_town_prototype.tscn` y la protección `@tool` con `if Engine.is_editor_hint(): return`.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Captura de eventos sin errores en HubTownPrototype
- **Dado** que el jugador ingresa al nivel `HubTownPrototype`
- **Cuando** se dispara cualquier `InputEvent` (teclado o gamepad) capturado por `_unhandled_input(event)`
- **Entonces** `_input_device` procesa el evento correctamente sin lanzar `Invalid call. Nonexistent function 'handle_input_event'`.
- **Y** el pie de página HUD se actualiza de acuerdo al dispositivo activo.

### Escenario 2: Navegación y portales hacia HubTownPrototype
- **Dado** que el jugador se encuentra en el Hub Central (`res://levels/hub/hub_level.tscn`)
- **Cuando** se acerca al portal de la zona de prototipado
- **Entonces** el cartel indica `"🌀 PORTAL HACIA: Hub Town Prototype 🌀"`
- **Y** al interactuar, transiciona exitosamente a `res://levels/hub_town_prototype/hub_town_prototype.tscn`.

### Escenario 3: Selector de arranque (Boot Selector)
- **Dado** que se abre `boot_selector.tscn`
- **Cuando** se visualiza la opción 4
- **Entonces** el texto indica `[ 4 ] 🧱 Hub Town Prototype (Modular 2x2 Blockout Canvas)`
- **Y** al presionar la opción 4 o presionar la tecla `4`, transiciona a la escena `res://levels/hub_town_prototype/hub_town_prototype.tscn`.

## 4. Casos Borde y Manejo de Errores
- Si un script antiguo o externo invoca `_input_device.handle_input_event(event)`, `InputDeviceCore` lo despacha internamente a `process_input_event(event)` sin error.
- Si el portal o retorno no encuentra el archivo antiguo `inicio_level.tscn`, el fallback defensivo redirige a `hub_town_prototype.tscn`.

## 5. Fuera de Alcance (Out of Scope)
- Modificación de la geometría Cyclops existente en la escena de prototipado.
- Adición de nuevas mecánicas de combate o magia en este spec.
