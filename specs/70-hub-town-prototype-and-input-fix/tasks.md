# Tareas: HubTownPrototype y Corrección de InputDeviceCore

- **Spec**: `specs/70-hub-town-prototype-and-input-fix/spec.md`
- **Plan**: `specs/70-hub-town-prototype-and-input-fix/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Contratos Core y Corrección de Input
- [x] **T01**: Agregar método wrapper `handle_input_event(event: InputEvent) -> bool` en `game/src/core/input/input_device_core.gd` delegando en `process_input_event(event)`.
- [x] **T02**: Crear pruebas unitarias para `handle_input_event` en `game/tests/unit/test_input_device_core.gd`.

## Fase 2: Implementación de HubTownPrototype en Inglés
- [x] **T03**: Crear `game/levels/hub_town_prototype/hub_town_prototype.gd` con `class_name HubTownPrototype`, textos en inglés y llamada corregida a `_input_device.process_input_event(event)`.
- [x] **T04**: Crear `game/levels/hub_town_prototype/hub_town_prototype.tscn` con nodo raíz `HubTownPrototype`, vinculación al nuevo script e instancia declarativa de `PlayerCharacter`.
- [x] **T05**: Actualizar referencias a la nueva escena en `game/levels/hub/hub_level.gd` (portal "Hub Town Prototype") y `game/src/scenes/boot_selector.gd` (botón 4 "Hub Town Prototype").
- [x] **T06**: Eliminar los archivos obsoletos en español `game/levels/inicio/inicio_level.gd` e `inicio_level.tscn`.

## Fase 3: Pruebas Unitarias, Verificación y Contexto
- [x] **T07**: Crear `game/tests/unit/test_hub_town_prototype.gd` y actualizar las suites de pruebas existentes (`test_boot_selector.gd`, `test_central_hub_level.gd`, `test_dpad_camera_shortcuts.gd`, `test_universal_player_scene.gd`).
- [x] **T08**: Eliminar `game/tests/unit/test_inicio_level.gd` reemplazado por `test_hub_town_prototype.gd`.
- [x] **T09**: Ejecutar la suite completa de pruebas unitarias con `.\test.cmd` verificando 100% de tests pasando sin errores.
- [x] **T10**: Actualizar `docs/contexto_proyecto.md` con la nueva entrada en la matriz canónica y el registro de la spec 70.
