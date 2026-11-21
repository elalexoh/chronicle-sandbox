# Tareas: Colisiones Físicas de Obstáculos en el Nivel Bosque (Árboles y Rocas)

- **Spec**: `specs/25-forest-obstacles-collision/spec.md`
- **Plan**: `specs/25-forest-obstacles-collision/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Parámetros del Inspector y Configuración de Colisión
- [x] **T01**: Exponer en `game/levels/forest/forest_level.gd` el grupo `@export_group("Físicas y Colisiones")` con las propiedades `enable_obstacle_collisions`, `tree_collision_radius` y `tree_collision_height`.

## Fase 2: Implementación de Cuerpos Físicos de Obstáculos
- [x] **T02**: Implementar el método `_setup_obstacle_collisions()` en `forest_level.gd` para asociar `StaticBody3D` con `CylinderShape3D` a los troncos de los árboles (`tree`, `tree3`, `tree5`, `tree6`, `tree7`), asegurando que solo bloquee la base del tronco y no la copa.
- [x] **T03**: Implementar la generación de cuerpos de colisión en las rocas (`rock22`, `rock23`, `rock24`) en `forest_level.gd` ajustados a su volumen y posición.
- [x] **T04**: Conectar `_setup_obstacle_collisions()` en el flujo de `_ready()` de `forest_level.gd`.

## Fase 3: Pruebas Unitarias y Verificación
- [x] **T05**: Añadir pruebas unitarias en `game/tests/unit/test_forest_level.gd` que verifiquen:
  - Presencia y dimensiones correctas de los `StaticBody3D` en los árboles.
  - Presencia de colisiones sólidas en las rocas.
  - Bloqueo físico del jugador al desplazarse contra un obstáculo.
- [x] **T06**: Ejecutar `.\test.cmd` para verificar que la suite completa pase al 100% en verde.
- [x] **T07**: Actualizar `docs/contexto_proyecto.md` registrando la especificación 25 en estado `Completado`.
