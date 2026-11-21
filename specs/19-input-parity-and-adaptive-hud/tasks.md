# Tareas: Paridad de Controles y HUDs Adaptativos Descongestionados

- **Spec**: `specs/19-input-parity-and-adaptive-hud/spec.md`
- **Plan**: `specs/19-input-parity-and-adaptive-hud/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Capa Core de Entrada y Pruebas Unitarias
- [x] **T01**: Crear `game/src/core/input/input_device_core.gd` con soporte de dispositivos (`DEVICE_KEYBOARD`, `DEVICE_GAMEPAD`), detección de eventos, resolución de prompts de botones/teclas y formateador de atajos contextuales para HUDs.
- [x] **T02**: Crear la suite de pruebas unitarias en `game/tests/unit/test_input_device_core.gd` validando cambios de dispositivo, resolución de prompts por acción y formateo de atajos para todos los contextos.

## Fase 2: Paridad y Adaptabilidad en Boot Selector
- [x] **T03**: Modificar `game/src/scenes/boot_selector.gd` para soportar navegación con gamepad (D-Pad Arriba/Abajo para conmutar foco, botón A para confirmar, Start/Back) y actualizar el pie de ayuda dinámicamente según el dispositivo activo.
- [x] **T04**: Crear pruebas unitarias en `game/tests/unit/test_boot_selector.gd` verificando la navegación y confirmación con gamepad y teclado.

## Fase 3: Paridad y Descongestión Visual en Nivel Bosque
- [x] **T05**: Modificar `game/levels/forest/forest_level.gd` integrando soporte completo de Gamepad (Back para alternar HUD detallado, D-Pad Arriba/Abajo para escala de pixelado, D-Pad Izq/Der para colorimetría, R3 para viento, Start para salir), descongestionando el HUD a un panel mínimo y mostrando una sola línea de atajos adaptativos.
- [x] **T06**: Actualizar las pruebas unitarias en `game/tests/unit/test_forest_level.gd` verificando los nuevos inputs de gamepad y la descongestión del HUD.

## Fase 4: Paridad y Adaptabilidad en Mazmorra Tutorial
- [x] **T07**: Modificar `game/src/scenes/main.gd` integrando paridad de gamepad (Back para toggle de telemetría de depuración, D-Pad para pixelado) y adaptando las leyendas inferiores del HUD al dispositivo activo.

## Fase 5: Verificación, Auditoría y Documentación
- [x] **T08**: Ejecutar la suite completa mediante `.\test.cmd` y confirmar que el 100% de los tests pasen en verde sin advertencias ni regresiones.
- [x] **T09**: Actualizar `docs/contexto_proyecto.md` y marcar la especificación como `Completado`.
