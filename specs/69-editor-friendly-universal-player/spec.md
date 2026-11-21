# Especificación: Integración Universal y Editor-Friendly del Jugador en Todos los Mapas

- **ID**: `69-editor-friendly-universal-player`
- **Estado**: Completado
- **Fecha**: 2026-11-15

## 1. Objetivo y Resumen
Consagrar el principio institucional **Editor-First & Designer-Friendly Architecture** erradicando el spawn dinámico por código del personaje jugable (`PlayerCharacter`). Actualmente, el jugador es invisible en el viewport 3D de Godot al abrir cualquier mapa en el editor (`forest_level.tscn`, `hub_level.tscn`, `inicio_level.tscn`, `tutorial_level.tscn`), ya que se instancia mediante código solo tras pulsar Play (`not Engine.is_editor_hint()`).

Esta especificación crea una escena prefabricada oficial reutilizable (`player_character.tscn`), la serializa físicamente en todos los mapas jugables para que el Level Designer pueda ver al héroe en el viewport 3D, moverlo con gizmos y configurar parámetros en el Inspector sin tocar código, preservando la inyección dinámica del avatar activo de `PlayerSessionCore` en tiempo de ejecución.

## 2. Reglas de Negocio / Requerimientos Funcionales
- **RN-01: Escena Prefabricada Reutilizable (`player_character.tscn`)**:
  Crear `res://src/scenes/player/player_character.tscn` con nodo raíz de tipo `GodotPlayerController`. Debe operar en modo `@tool`, instanciar su estructura interna (`VisualPivot`, `CollisionShape3D`) y previsualizar de inmediato el modelo base (por defecto `Durazno_Walking.fbx`) en reposo en el editor 3D.
- **RN-02: Erradicación del Spawn Procedural en Controladores de Nivel**:
  Eliminar la instanciación ciega `GodotPlayerController.new()` en `forest_level.gd`, `hub_level.gd`, `inicio_level.gd` y `tutorial_level.gd`. Los niveles expondrán `@export var player_node: GodotPlayerController` y resolverán de forma defensiva el nodo existente en su jerarquía.
- **RN-03: Serialización Declarativa en Todos los Mapas Jugables**:
  Instanciar visualmente el prefab del jugador en:
  - `res://levels/forest/forest_level.tscn` (bajo `SubViewportContainer/SubViewport/World/PlayerCharacter`)
  - `res://levels/hub/hub_level.tscn` (bajo `SubViewportContainer/SubViewport/World/PlayerCharacter`)
  - `res://levels/inicio/inicio_level.tscn` (bajo `World/PlayerCharacter`)
  - `res://levels/tutorial/tutorial_level.tscn` (bajo `SubViewportContainer/SubViewport/PlayerCharacter` sincronizado con el Spawn de entrada).
  Mantener paridad con `res://scenes/showroom/animation_showroom_level.tscn`.
- **RN-04: Aislamiento Estricto de Físicas en Modo `@tool`**:
  En el editor 3D de Godot (`Engine.is_editor_hint() == true`), el modelo debe renderizarse de forma pasiva, pero la máquina de físicas (`step_physics`), sondeo de entrada y gravedad deben estar 100% aislados e inactivos para evitar ghost inputs o caídas en tiempo de diseño.
- **RN-05: Sincronización en Runtime con `PlayerSessionCore`**:
  Al ejecutar el juego en runtime (`not Engine.is_editor_hint()`), el nivel activará la física (`enable_auto_physics_step(true)`) y sincronizará el modelo con `PlayerSessionCore.get_active_model_path()`, permitiendo que el jugador use el avatar elegido en el pedestal del HUB conservando la posición exacta definida por el diseñador en el mapa.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Visibilidad y previsualización en el Editor 3D
- **Dado** que un diseñador abre `forest_level.tscn`, `hub_level.tscn` o `inicio_level.tscn` en el editor de Godot
- **Cuando** observa el viewport 3D
- **Entonces** debe ver físicamente el modelo 3D del personaje en el origen de spawn sin necesidad de ejecutar el juego
- **Y** puede seleccionarlo con el ratón y moverlo libremente con los gizmos de traslación 3D.

### Escenario 2: Vinculación declarativa e inspector-first
- **Dado** un nivel cualquiera con `PlayerCharacter` en su árbol
- **Cuando** el nivel se inicializa en `_ready()`
- **Entonces** obtiene la referencia del jugador desde `@export var player_node` o desde el nodo hijo en el árbol
- **Y** no crea ninguna instancia duplicada por código (`GodotPlayerController.new()`).

### Escenario 3: Continuidad de selección de personaje en Runtime
- **Dado** que el jugador cambia su modelo a `Caballero Clavat` en el HUB
- **Cuando** cruza el portal hacia el `Bosque Sagrado` o la `Zona Prototipo`
- **Entonces** el nodo `PlayerCharacter` del nivel carga dinámicamente el modelo del Caballero respetando la posición del spawn del mapa.

## 4. Casos Borde y Manejo de Errores
- Si `player_node` no está asignado en el Inspector, el controlador debe ejecutar un fallback a `find_child("PlayerCharacter", true, false)`.
- Si un mapa no contiene ningún nodo de jugador en su jerarquía (por ejemplo, en un test unitario aislado headless), el controlador debe crear uno de forma defensiva para no romper las suites automatizadas existentes.

## 5. Fuera de Alcance (Out of Scope)
- Modificación del sistema de combate, combos melee ni parámetros de físicas de salto.
- Modificación de la lógica matemática de la cámara de seguimiento `FollowCameraCore`.
