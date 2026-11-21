# Plan Técnico: Colisiones Físicas de Obstáculos en el Nivel Bosque (Árboles y Rocas)

- **Spec Asociada**: `specs/25-forest-obstacles-collision/spec.md`
- **Fecha**: 2026-11-13

## 1. Arquitectura y Diseño de Solución
Siguiendo los principios de **Editor-First Architecture** y el patrón ya consolidado en `_setup_ground_collision()`, implementaremos en `game/levels/forest/forest_level.gd` el método `_setup_obstacle_collisions()`.

### Enfoque Técnico:
1. **Detección Automática de Obstáculos en Escena**:
   - Árboles: Recorre los nodos `tree`, `tree3`, `tree5`, `tree6`, `tree7` bajo `World`. A cada uno le asocia un `StaticBody3D` (`TreeStaticBody`) con `CollisionShape3D` y `CylinderShape3D` centrado en el tronco (radio nominal ~`0.75` m, altura ~`3.0` m, posición Y centrada a `1.5` m).
   - Rocas: Recorre `rock22`, `rock23`, `rock24` bajo `World`. A cada una le asocia un `StaticBody3D` (`RockStaticBody`) con `CollisionShape3D` y `CylinderShape3D` o `BoxShape3D` proporcional a la escala de la roca (radio nominal ~`0.8` m, altura ~`1.2` m).
2. **Propiedades en el Inspector (`@export_group("Físicas y Colisiones")`)**:
   - `tree_collision_radius: float = 0.75`: Permite al Game Designer ajustar el grosor del tronco colisionable desde el panel de propiedades.
   - `tree_collision_height: float = 3.0`: Altura del cilindro de colisión.
   - `enable_obstacle_collisions: bool = true`: Interruptor para habilitar/deshabilitar colisiones físicas para depuración o pruebas.
3. **Integración en `_ready()`**:
   - Se invoca `_setup_obstacle_collisions()` durante la inicialización del nivel (en modo juego `not Engine.is_editor_hint()`).

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/levels/forest/forest_level.gd` | Modificar | Agregar propiedades exportadas de colisión e implementar `_setup_obstacle_collisions()`. |
| `game/tests/unit/test_forest_level.gd` | Modificar | Agregar pruebas unitarias para validar que árboles y rocas tienen sus cuerpos y formas de colisión activas y funcionales. |
| `specs/25-forest-obstacles-collision/tasks.md` | Crear | Desglose atómico de tareas secuenciales. |

## 3. Contratos, Modelos e Interfaces
```gdscript
@export_group("Físicas y Colisiones")
@export var enable_obstacle_collisions: bool = true:
	set(value):
		enable_obstacle_collisions = value
		_sync_obstacle_collisions()

@export_range(0.3, 2.0, 0.05) var tree_collision_radius: float = 0.75
@export_range(1.0, 5.0, 0.1) var tree_collision_height: float = 3.0
```

## 4. Estrategia de Pruebas y Mocks (Obligatorio)
- **Pruebas de Instanciación e Integración (`test_forest_level.gd`)**:
  - `test_forest_level_tree_obstacles_have_trunk_collisions`: Verificar que los 5 árboles instancian `TreeStaticBody` con `CylinderShape3D` y que su radio y altura coinciden con la configuración.
  - `test_forest_level_rock_obstacles_have_collisions`: Verificar que las 3 rocas instancian `RockStaticBody` con colisión sólida.
  - `test_forest_level_player_collides_with_tree_trunk`: Validar que al mover el `GodotPlayerController` en dirección al tronco, la velocidad se detiene/restringe por colisión física `move_and_slide()`.
- **Verificación en CLI**:
  - `.\test.cmd` ejecutando la suite completa en verde (135+ tests PASS).

## 5. Riesgos y Consideraciones Técnicas
- **Escalas no uniformes en árboles**: En `forest_level.tscn`, algunos árboles tienen transformaciones con rotaciones o escalas leves. Al añadir el `StaticBody3D` como hijo del árbol, hereda su escala local. Si el nodo del árbol tiene una escala no uniforme, el cilindro podría distorsionarse. Por ello, se verificará la posición y escala global o se añadirán cuerpos con la escala corregida para que el radio sea uniforme en el plano XZ.
