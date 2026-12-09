# Especificación: Unificación de Muros Perimetrales, Coordenadas Relativas y Toggle Visual

- **ID**: `197-perimeter-walls-unification`
- **Estado**: Aprobado
- **Fecha**: 2026-12-09

## 1. Objetivo y Resumen
Eliminar la discrepancia entre el Editor 3D y el runtime (*in-game*) en la construcción de muros perimetrales para mapas con polígonos complejos (`PerimeterWallCore`), estandarizar la lectura de marcadores y geometría Cyclops anidada mediante transformadas relativas a `StageMapRoot` (ej. `Floors -> Room_01 -> Objetos`), y permitir ocultar/mostrar las mallas visuales de `PerimeterWalls` con `Tab` / `Select` (ocultas por defecto in-game, manteniendo siempre su colisión).

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Única Fuente de Verdad con `PerimeterWallCore`)**: Todo escenario basado en `StageMapRoot` debe construir sus muros perimetrales exclusivamente mediante `PerimeterWallCore.compute_perimeter_segments()`. Se elimina el fallback rectangular `PocPerimeterWalls` de `PocDungeonLevel`.
- **RN-02 (Paridad Editor ↔ In-Game)**: `StageMapRoot.rebuild_perimeter_walls()` debe ejecutarse correctamente tanto en el Editor (`@tool`) como al ser invocado por `GodotStageMapReader.read_stage()` sobre una escena instanciada fuera del `SceneTree`. `GodotStageMapReader` debe capturar el nodo `Decor/PerimeterWalls` actualizado en `_decor_cache`.
- **RN-03 (Visibilidad In-Game y Toggle con `Tab` / `Select`)**:
  - La colisión física (`StaticBody3D` / `CollisionShape3D`) de `PerimeterWalls` permanece **siempre activa** en juego.
  - Las mallas visuales (`MeshInstance3D`) de `PerimeterWalls` inician **ocultas por defecto in-game** (`visible = false`) y se muestran/ocultan dinámicamente al alternar el modo debug con **`Tab`** o **`Select` (`JOY_BUTTON_BACK`)** a través de `GodotLevelGameplayBootstrap.debug_mode_changed`.
  - En el **Editor 3D** (`Engine.is_editor_hint()`), las mallas visuales permanecen **visibles por defecto** (con propiedad `@export var show_walls_in_editor: bool = true` en `StageMapRoot`).
- **RN-04 (Coordenadas Relativas Universales en `StageMapRoot`)**: Todos los marcadores (`FloorAreaMarker`, `GateMarker`, `PlayerSpawnMarker`, `GoalZoneMarker`, `CombatTargetMarker`, `CarryableMarker`, `WeightSwitchMarker`, `CrystalPedestalMarker`, `MagicAltarMarker`, `WallMarker`, `ElevationBlockMarker`) y los `CyclopsBlock` sueltos fuera de `Decor` deben resolver su posición/transformada de forma relativa a `StageMapRoot` (`_get_relative_transform(node, root)`), permitiendo agrupar salas en jerarquías anidadas (`Floors/Room_01/...`) sin desviaciones ni variantes lógicas.
- **RN-05 (Compuerta de Pruebas Obligatoria)**: Las pruebas unitarias y de integración deben verificar explícitamente que todos los stages de `PocDungeon` (y cualquier `StageMapRoot` con suelo) generan `PerimeterWalls` mediante `PerimeterWallCore`; si algún escenario carece de `PerimeterWalls`, la prueba debe fallar.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Paridad de polígono complejo entre Editor e In-Game
- **Dado** un `StageMapRoot` con múltiples rectángulos de suelo formando una L o polígono complejo y una puerta descentrada
- **Cuando** `GodotStageMapReader.read_stage()` lee la escena empaquetada fuera del `SceneTree`
- **Entonces** `take_decor()` contiene un nodo `PerimeterWalls` con los segmentos exactos de `PerimeterWallCore` (incluyendo mallas y `StaticBody3D`), idénticos a los visibles en el Editor.

### Escenario 2: Muros ocultos por defecto in-game y toggle con `Tab` / `Select`
- **Dado** un nivel jugable (`PocDungeonLevel` o `TutorialLevel`) cargado con `PerimeterWalls`
- **Cuando** inicia la partida en modo normal (`debug_mode = false`)
- **Entonces** los `MeshInstance3D` dentro de `PerimeterWalls` tienen `visible == false` mientras sus `StaticBody3D` siguen bloqueando al jugador
- **Cuando** el usuario presiona `Tab` o `Select` (`JOY_BUTTON_BACK`)
- **Entonces** los `MeshInstance3D` de `PerimeterWalls` pasan a `visible == true`, y vuelven a ocultarse al pulsar nuevamente.

### Escenario 3: Marcadores y `CyclopsBlock` anidados dentro de `Floors/Room_01`
- **Dado** un `StageMapRoot` con un nodo padre `Floors/Room_01` desplazado en `(10, 0, -4)` que contiene un `FloorAreaMarker`, un `PlayerSpawnMarker`, un `GateMarker` y un `CyclopsBlock`
- **Cuando** `GodotStageMapReader.read_stage()` procesa la escena
- **Entonces** `def.floors[0].center`, `def.entry_spawn`, `def.north_gate.position` y el `CyclopsBlock` clonado en `Decor` reflejan la transformada acumulada respecto a `StageMapRoot`.

### Escenario 4: Falla de prueba si falta `PerimeterWalls`
- **Dado** la suite de pruebas de stages (`test_poc_dungeon_stages.gd` / `test_stage_map_reader.gd`)
- **Cuando** se valida cada stage de `poc_dungeon.tres`
- **Entonces** la prueba exige la existencia de `PerimeterWalls` con hijos `StaticBody3D` y falla si no existe.

## 4. Casos Borde y Manejo de Errores
- Si `StageMapRoot` no tiene nodos `Decor` ni `LevelDecor` previos al llamar `rebuild_perimeter_walls()`, se crea `Decor` antes de generar `PerimeterWalls` y `GodotStageMapReader` toma ese nodo `Decor` resultante.
- Al reconstruir `PerimeterWalls` fuera del `SceneTree`, los nodos anteriores removidos deben liberarse con `free()` (no `queue_free()`) para evitar fugas en memoria.
- En modo demo (`PlayerSessionCore.is_demo_mode()`), `Tab` / `Select` no habilita el modo debug, manteniendo los muros visuales ocultos.

## 5. Fuera de Alcance (Out of Scope)
- Muros no ortogonales (diagonales/curvos) fuera del dominio actual de `PerimeterWallCore`.
- Texturizado artístico final de los muros perimetrales.
