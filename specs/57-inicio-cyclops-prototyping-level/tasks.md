# Tareas: Nivel de Prototipado 'Inicio' con Cyclops Level Builder

- **Spec**: `specs/57-inicio-cyclops-prototyping-level/spec.md`
- **Plan**: `specs/57-inicio-cyclops-prototyping-level/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

---

## Fase 1: Creación del Nivel y Geometría 2x2
- [x] **T01**: Crear el script `game/levels/inicio/inicio_level.gd` con orquestación del jugador (`GodotPlayerController`), cámara seguidora (`FollowCameraCore`), HUD de rendimiento (`PerformanceMonitorCore`) y transición a `BootSelector`.
- [x] **T02**: Crear la escena `game/levels/inicio/inicio_level.tscn` estructurando `Environment` (luz y cielo), `CyclopsGeometry` con los 4 bloques modulares 2x2 (`Block_NW`, `Block_NE`, `Block_SW`, `Block_SE`) con colisión activa, `PlayerSpawn` y `CameraRig`.

## Fase 2: Integración en BootSelector
- [x] **T03**: Modificar `game/src/scenes/boot_selector.gd` y `game/src/scenes/boot_selector.tscn` para incorporar el botón `[4] Nivel Inicio (Prototipado Cyclops)` con navegación mediante teclado y gamepad.

## Fase 3: Pruebas Unitarias y Verificación
- [x] **T04**: Crear la suite de pruebas unitarias `game/tests/unit/test_inicio_level.gd` validando instanciación, presencia de los 4 cuadrantes 2x2, jugador, cámara y navegación en `BootSelector`.
- [x] **T05**: Ejecutar `.\test.cmd`, verificar 100% de pruebas en verde y actualizar la Matriz Canónica en `docs/contexto_proyecto.md`.
