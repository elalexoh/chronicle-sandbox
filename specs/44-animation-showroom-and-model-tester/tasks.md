# Tareas: Showroom de Animaciones, Cámara Orbital y Filtro de Escenas en Boot

- **Spec**: `specs/44-animation-showroom-and-model-tester/spec.md`
- **Plan**: `specs/44-animation-showroom-and-model-tester/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Core de Cámara Orbital
- [x] **T01**: Crear `game/src/core/camera/orbit_inspection_camera_core.gd` con lógica esférica pura, clamps de pitch y zoom acotado.
- [x] **T02**: Crear `game/tests/unit/test_orbit_inspection_camera.gd` para verificar cálculo esférico, límites de pitch y clamps de zoom.

## Fase 2: Showroom de Animaciones y Modelos
- [x] **T03**: Crear el controlador `game/src/scenes/showroom/animation_showroom_level.gd` con anclaje de personaje, cámara orbital con mouse y gamepad, conmutador de 6 modelos humanoides y HUD de control de tiempo.
- [x] **T04**: Crear la escena `game/src/scenes/showroom/animation_showroom_level.tscn` con entorno bosque, iluminación, shader retro y plataforma central.

## Fase 3: Selector de Arranque y Limpieza
- [x] **T05**: Modificar `game/src/scenes/boot_selector.gd` para dejar únicamente las 3 opciones principales (Tutorial [1], Bosque [2] y Showroom [3]) y actualizar `game/tests/unit/test_boot_selector.gd`.
- [x] **T06**: Ejecutar suite de pruebas con `.\test.cmd` garantizando 0 fallos.
- [x] **T07**: Actualizar la base de conocimiento y la Matriz Canónica en `docs/contexto_proyecto.md`.
