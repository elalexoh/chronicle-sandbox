# Plan Técnico: HubTownPrototype y Corrección de InputDeviceCore

- **Spec Asociada**: `specs/70-hub-town-prototype-and-input-fix/spec.md`
- **Fecha**: 2026-11-15

## 1. Arquitectura y Diseño de Solución
1. **InputDeviceCore Alias**:
   En `src/core/input/input_device_core.gd`, proveer `handle_input_event(event: InputEvent) -> bool` como método wrapper directo hacia `process_input_event(event)`.
   En el controlador de nivel `HubTownPrototype`, actualizar la llamada a `process_input_event(event)`.
2. **Renombrado Estructurado de Nivel a Inglés**:
   - Mover/crear `game/levels/hub_town_prototype/` sustituyendo `game/levels/inicio/`.
   - Script `hub_town_prototype.gd`: `class_name HubTownPrototype extends Node3D` (heredando toda la funcionalidad del prototipo modular Cyclops 2x2, cámara NDS, billboard labels y retornos).
   - Escena `hub_town_prototype.tscn`: renombrar nodo raíz a `HubTownPrototype`, apuntar `ExtResource` a `res://levels/hub_town_prototype/hub_town_prototype.gd`.
   - Actualizar textos visuales (ej. `"HUB TOWN PROTOTYPE (CYCLOPS 2x2) | FPS: --"`).
3. **Actualización de Integraciones y Callers**:
   - `hub_level.gd`: Actualizar constante `PATH_HUB_TOWN_SCENE = "res://levels/hub_town_prototype/hub_town_prototype.tscn"` y portal `"dest_name": "Hub Town Prototype"`.
   - `boot_selector.gd`: Actualizar constante `PATH_HUB_TOWN_LEVEL = "res://levels/hub_town_prototype/hub_town_prototype.tscn"`, texto del botón 4 y callbacks.
   - Tests unitarios: actualizar `test_boot_selector.gd`, `test_central_hub_level.gd`, `test_dpad_camera_shortcuts.gd`, `test_universal_player_scene.gd`, y migrar `test_inicio_level.gd` a `test_hub_town_prototype.gd`.
   - Actualizar matriz canónica en `docs/contexto_proyecto.md`.

## 2. Archivos a Crear / Modificar
| Archivo | Acción (Crear/Modificar/Eliminar) | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/input/input_device_core.gd` | Modificar | Agregar alias defensivo `handle_input_event(event: InputEvent) -> bool` |
| `game/levels/hub_town_prototype/hub_town_prototype.gd` | Crear | Controlador de escena de prototipado `HubTownPrototype` con nombres y textos en inglés |
| `game/levels/hub_town_prototype/hub_town_prototype.tscn` | Crear | Escena Godot 3D con nodo raíz `HubTownPrototype` e instancia de `PlayerCharacter` |
| `game/levels/inicio/inicio_level.gd` | Eliminar/Redirigir | Retirar tras migración |
| `game/levels/inicio/inicio_level.tscn` | Eliminar/Redirigir | Retirar tras migración |
| `game/levels/hub/hub_level.gd` | Modificar | Actualizar ruta de escena y cartel del portal de Hub Town Prototype |
| `game/src/scenes/boot_selector.gd` | Modificar | Actualizar constante, botón y textos hacia `HubTownPrototype` |
| `game/tests/unit/test_hub_town_prototype.gd` | Crear | Pruebas unitarias de carga, nodos 2x2, cámara y `_unhandled_input` en `HubTownPrototype` |
| `game/tests/unit/test_inicio_level.gd` | Eliminar | Reemplazado por `test_hub_town_prototype.gd` |
| `game/tests/unit/test_boot_selector.gd` | Modificar | Validar botón de Hub Town Prototype |
| `game/tests/unit/test_central_hub_level.gd` | Modificar | Validar portal hacia `HubTownPrototype` |
| `game/tests/unit/test_dpad_camera_shortcuts.gd` | Modificar | Actualizar pruebas de ciclado de cámara hacia `HubTownPrototype` |
| `game/tests/unit/test_universal_player_scene.gd` | Modificar | Validar instanciación de player en `HubTownPrototype` |
| `docs/contexto_proyecto.md` | Modificar | Actualizar matriz canónica y registro de specs |

## 3. Contratos, Modelos e Interfaces
- `InputDeviceCore.handle_input_event(event: InputEvent) -> bool`:
  ```gdscript
  func handle_input_event(event: InputEvent) -> bool:
      return process_input_event(event)
  ```
- `HubTownPrototype`:
  ```gdscript
  @tool
  class_name HubTownPrototype
  extends Node3D
  ```

## 4. Estrategia de Pruebas y Mocks (Obligatorio)
- **Unit Tests**:
  - `test_hub_town_prototype.gd`: Verifica instanciación de `HubTownPrototype`, nodos Cyclops 2x2, `player_node: GodotPlayerController`, y llamada segura a `_unhandled_input(event)` sin errores con teclado y gamepad.
  - `test_input_device_core.gd`: Verificar que tanto `process_input_event` como `handle_input_event` conmutan correctamente entre teclado y gamepad.
  - `test_central_hub_level.gd`: Verificar que el portal apunta a `res://levels/hub_town_prototype/hub_town_prototype.tscn`.
- **Integración Headless**: Ejecución completa de `.\test.cmd` (333+ tests pasando con 0 errores).

## 5. Riesgos y Consideraciones Técnicas
- Mantener la integridad de los bloques Cyclops en `hub_town_prototype.tscn`. Copiaremos el contenido de `inicio_level.tscn` actualizando las referencias del script y el nombre del nodo raíz para que no se pierda ningún recurso de malla ni colisión.
- Asegurar que no queden referencias rotas a `res://levels/inicio/` en el proyecto.
