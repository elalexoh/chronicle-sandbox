# Tareas: Unificación y Paridad Universal en el Showroom de Animaciones

- **Spec**: `specs/74-showroom-universal-parity-and-controls/spec.md`
- **Plan**: `specs/74-showroom-universal-parity-and-controls/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Preparación y Contratos de Entrada
- [x] **T01**: Desacoplar clics de ratón en `AnimationShowroomLevel` (`animation_showroom_level.gd`), restringiendo la órbita de cámara orbital a `MOUSE_BUTTON_MIDDLE` y liberando Clic Izquierdo y Derecho para combate y lift/carry.
- [x] **T02**: Limpiar la UI invasiva de botones y guías fijas en `AnimationShowroomLevel`, sustituyéndola por una interfaz limpia y adaptativa de acorde al resto del juego (`ShowroomHUD` con `ModelBadgePanel` y `AdaptiveFooterPanel`).

## Fase 2: Integración de Menú Modal Retro (GodotClassicConfigMenuAdapter)
- [x] **T03**: Integrar `StartMenuCore` y `GodotClassicConfigMenuAdapter` en `AnimationShowroomLevel`, registrando las opciones con filas deshabilitadas (Colorimetría, Viento, Glifo) y fila 10 como `"Volver al Hub"`.
- [x] **T04**: Conectar el manejo de `[ESC]` y Gamepad `[Start]` en `_unhandled_input()` para conmutar `set_start_menu_open()`, pausando/reanudando deterministamente la física del jugador.

## Fase 3: Pruebas Unitarias, Verificación y Documentación
- [x] **T05**: Crear la suite de pruebas unitarias `game/tests/unit/test_showroom_universal_parity.gd` validando apertura modal con `[ESC]`, filas disabled, botón `"Volver al Hub"` y desacoplamiento de clics de ratón.
- [x] **T06**: Ejecutar la suite completa de pruebas con `.\test.cmd` garantizando 100% de tests en verde y cero regresiones (`350/350` tests pasando).
- [x] **T07**: Actualizar la Matriz Canónica y registrar el hito Spec 74 en `docs/contexto_proyecto.md`.
