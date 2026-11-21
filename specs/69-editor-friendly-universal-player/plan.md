# Plan Técnico: Integración Universal y Editor-Friendly del Jugador en Todos los Mapas

- **Spec Asociada**: `specs/69-editor-friendly-universal-player/spec.md`
- **Fecha**: 2026-11-15

## 1. Arquitectura y Diseño de Solución
El diseño sigue el principio **Editor-First & Designer-Friendly Architecture**:
1. **Prefab Reutilizable**: Se crea la escena `player_character.tscn` basada en `GodotPlayerController`.
2. **Idempotencia de Setup y Modo `@tool`**: `GodotPlayerController` se asegura de que en `_ready()` (tanto en runtime como en editor) construya el rig visual (`VisualPivot`, malla y `AnimationPlayer`) para previsualización inmediata, mientras que el bucle de físicas (`_physics_process`) y lectura de entradas quedan estrictamente condicionados a `if not Engine.is_editor_hint():`.
3. **Resolución Declarativa en Escenas**: Los niveles (`ForestLevel`, `HubLevel`, `InicioLevel`, `TutorialLevel`) exponen `@export var player_node: GodotPlayerController` con fallback automático a `find_child("PlayerCharacter", true, false)`. Si el nodo existe en el árbol de la escena, se reutiliza y se vincula con la cámara y los sistemas de combate/magia, eliminando cualquier llamada redundante a `GodotPlayerController.new()`.
4. **Respeto a `PlayerSessionCore` en Runtime**: Al arrancar el juego, si existe un modelo persistido en `PlayerSessionCore.get_active_model_path()` (elegido en el pedestal del HUB), se invoca `switch_model()` para actualizar el avatar manteniendo la posición y orientación asignadas por el diseñador en el `.tscn`.

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/scenes/player/player_character.tscn` | Crear | Escena prefabricada oficial del jugador en modo `@tool`. |
| `game/src/adapters/godot_player_controller.gd` | Modificar | Garantizar construcción visual en editor y protección de físicas en `@tool`. |
| `game/levels/forest/forest_level.gd` | Modificar | Exponer `@export var player_node`, reutilizar nodo existente y erradicar spawn dinámico. |
| `game/levels/forest/forest_level.tscn` | Modificar | Instanciar visualmente `PlayerCharacter` bajo `SubViewportContainer/SubViewport/World`. |
| `game/levels/hub/hub_level.gd` | Modificar | Exponer `@export var player_node`, reutilizar nodo existente y erradicar spawn dinámico. |
| `game/levels/hub/hub_level.tscn` | Modificar | Instanciar visualmente `PlayerCharacter` bajo `SubViewportContainer/SubViewport/World`. |
| `game/levels/inicio/inicio_level.gd` | Modificar | Exponer `@export var player_node`, reutilizar nodo existente y erradicar spawn dinámico. |
| `game/levels/inicio/inicio_level.tscn` | Modificar | Instanciar visualmente `PlayerCharacter` bajo `World`. |
| `game/tests/unit/test_universal_player_scene.gd` | Crear | Pruebas unitarias de instanciación, no-duplicación y presencia en todas las escenas. |
| `game/tests/run_tests.gd` | Modificar | Registrar la nueva suite en el test runner. |
| `docs/contexto_proyecto.md` | Modificar | Actualizar matriz canónica y registrar la spec 69 completada. |

## 3. Contratos, Modelos e Interfaces
- **Firma de vinculación en niveles**:
  ```gdscript
  @export_group("Personaje Jugable")
  @export var player_node: GodotPlayerController
  ```
- **Patrón de resolución defensiva**:
  ```gdscript
  func _setup_player() -> void:
      if player_node != null:
          _player = player_node
      else:
          _player = get_node_or_null("PlayerCharacter") as GodotPlayerController
          if _player == null:
              _player = find_child("PlayerCharacter", true, false) as GodotPlayerController

      # Fallback defensivo para pruebas unitarias sin escena
      if _player == null:
          _player = GodotPlayerController.new()
          _player.name = "PlayerCharacter"
          _player.position = Vector3(0.0, 0.1, 0.0)
          add_child(_player)
  ```

## 4. Estrategia de Pruebas y Mocks
- **Pruebas Automatizadas (`test_universal_player_scene.gd`)**:
  - `test_player_character_scene_loads_and_instantiates`: Verifica que `player_character.tscn` es de tipo `GodotPlayerController` y contiene `VisualPivot` y `CollisionShape3D`.
  - `test_all_playable_scenes_contain_player_instance`: Verifica que `forest_level.tscn`, `hub_level.tscn`, `inicio_level.tscn` y `animation_showroom_level.tscn` contienen un nodo hijo `GodotPlayerController`.
  - `test_level_controllers_reuse_existing_player_without_duplication`: Verifica que `_setup_player()` no añade instancias duplicadas al invocar `_ready()`.
- **Ejecución Clean CLI**: Ejecutar `.\test.cmd` y constatar 0 regresiones.

## 5. Riesgos y Consideraciones Técnicas
- **Duplicación de nodos en modo `@tool`**: Si `_build_character_nodes()` no verifica la existencia previa de `VisualPivot` o `CollisionShape3D`, recargar la escena podría duplicar los nodos. Se aplica verificación defensiva antes de instanciar hijos.
- **Doble paso de físicas**: Asegurarse de que `enable_auto_physics_step(true)` solo se active cuando `not Engine.is_editor_hint()`.
