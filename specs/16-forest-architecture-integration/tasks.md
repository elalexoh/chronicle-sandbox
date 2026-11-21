# Tareas: Integración Arquitectural del Nivel Bosque

- **Spec**: `specs/16-forest-architecture-integration/spec.md`
- **Plan**: `specs/16-forest-architecture-integration/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Migración y Organización de Assets a Estructura Canónica
- [x] **T01**: Crear las carpetas de destino `game/assets/models/forest/`, `game/assets/textures/forest/`, `game/assets/materials/forest/`, `game/src/shaders/forest/` y `game/levels/forest/`. Copiar los archivos respectivos desde `game/vegetation_reference/`.
- [x] **T02**: Ajustar las rutas internas de los materiales en `game/assets/materials/forest/` (`grass.tres`, `grassTall.tres`, `flower.tres`, `leaves_mat.tres`) y el script `edge_detection_compositor.gd` para que apunten a los nuevos paths canónicos.

## Fase 2: Implementación de la Escena de Nivel y Controladores
- [x] **T03**: Crear el script `game/levels/forest/forest_level.gd` con escala por defecto = 2, atajos de teclado (`1`-`6`, `+`/`-`, `[TAB]` para HUD) y tecla `[ESCAPE]` para volver al selector.
- [x] **T04**: Crear la escena `game/levels/forest/forest_level.tscn` con `stretch_shrink = 2`, todas las mallas, materiales, shaders, partículas, `GodotPlayerController`, y cámara que sigue al jugador.
- [x] **T05**: Integrar en `game/src/scenes/main.tscn` y `main.gd` (Tutorial) el control de resolución por teclado (`1`-`6`, `+`/`-`, `[TAB]`) con escala por defecto 1x, y tecla `[ESCAPE]` para volver al selector. Actualizar `project.godot` para que `wind_noise` apunte a `res://assets/textures/forest/noise.tres` y `boot_selector.gd` apunte al nuevo `forest_level.tscn`.

## Fase 3: Pruebas, Limpieza y Verificación
- [x] **T06**: Actualizar la suite de pruebas creando `game/tests/unit/test_forest_level.gd` (reemplazando `test_demo_forest_scene.gd`), registrarla en `game/tests/run_tests.gd` y validar instanciación, escala por defecto = 2 y ausencia de dependencias con `vegetation_reference`.
- [x] **T07**: Eliminar definitivamente la carpeta `game/vegetation_reference/`.
- [x] **T08**: Ejecutar la suite completa con `.\test.cmd`, verificar 100% de tests en verde y actualizar `docs/contexto_proyecto.md`.
