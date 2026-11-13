# Especificación: Mapas de Stage Editables en el Editor de Godot (`11-editable-stage-maps`)

- **ID**: `11-editable-stage-maps`
- **Estado**: Completado
- **Fecha**: 2026-11-08

## 1. Objetivo y Resumen
Hoy los 5 Stages de la Mazmorra Tutorial están definidos **solo en código** (`ArenaLayoutConfig.configure_for_tutorial_stage`, `TutorialStageDirectorCore` y `_build_single_tutorial_stage_room` del `GodotCombatArenaAdapter`). Para mover un barril, un enemigo o un muro hay que editar coordenadas a mano.

Esta funcionalidad convierte cada Stage en una **escena `.tscn` editable visualmente en el editor de Godot**: el diseñador arrastra y coloca nodos marcadores (suelo, muros, plataformas, enemigos, objetos, puzzles, puertas, spawn y decoración), ajusta sus parámetros en el Inspector y elige el **tipo de reto** del Stage desde la propia escena. El juego lee esas escenas, las convierte a datos puros y alimenta al Core sin que éste dependa del `SceneTree`.

Se migran los **5 Stages actuales** a mapas editables conservando el comportamiento jugable de hoy.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Un mapa = una escena)**: Cada Stage es una escena `.tscn` independiente con un nodo raíz de tipo *Stage Map* que expone en el Inspector: `stage_title`, `objective_text` (textos por estado del reto) y la configuración del reto (RN-05).
- **RN-02 (Catálogo de marcadores colocables)**: El diseñador compone el mapa con nodos marcadores tipados, cada uno con parámetros editables en el Inspector:
  | Marcador | Parámetros editables |
  |---|---|
  | **Suelo** (`FloorArea`) | tamaño X/Z, textura/color |
  | **Muro** (`Wall`) | tamaño X/Y/Z (alto/bajo, p. ej. bordillo Sur) |
  | **Plataforma / Escalón** (`ElevationBlock`) | tamaño X/Y/Z |
  | **Enemigo / Maniquí / Cofre** (`CombatTargetSpawn`) | `id`, nombre, HP máx, defensa, inmortal, estacionario, segundos de respawn, tipo de modelo |
  | **Objeto Lift & Carry** (`CarryableSpawn`) | `id`, nombre, tipo (`BARREL`, `CRYSTAL_KEY`) |
  | **Baldosa de Peso** (`WeightSwitch`) | — |
  | **Pedestal de Cristal** (`CrystalPedestal`) | — |
  | **Altar Elemental** (`MagicAltar`) | — |
  | **Puerta Norte / Reja** (`NorthGate`) | ancho del vano |
  | **Puerta Sur** (`SouthGate`) | ancho del vano |
  | **Spawn del jugador** (`PlayerSpawn`) | entrada Sur y punto de regreso desde el Norte |
  | **Decoración** (`Decoration`) | escena/modelo CC0 a instanciar (KayKit/Kenney/PSX), sin colisión por defecto |
  La posición de cada marcador se toma de su transform en el editor.
- **RN-03 (Forma libre)**: El tamaño y forma de la sala son libres. El área caminable es la **unión de todos los `FloorArea`** del mapa y los límites físicos salen de los `Wall` colocados (deja de existir la sala fija `13x11`).
- **RN-04 (Colisiones alineadas a ejes — limitación temporal)**: En esta iteración, muros, plataformas y suelos se interpretan como cajas alineadas a ejes (compatibles con `resolve_wall_collisions`). Se admiten rotaciones en Y de múltiplos de `90°` (se intercambian X/Z); otras rotaciones generan una advertencia y se redondean al múltiplo de `90°` más cercano.
  - **Extensibilidad obligatoria**: La definición de geometría debe incluir un **tipo de forma** (`BOX` en esta iteración) para que una spec futura añada **rampas** (y otras formas) sin rediseñar el formato de mapa ni romper los mapas existentes.
- **RN-05 (Reto configurable desde el mapa)**: El nodo raíz define `challenge_type` y sus parámetros. Tipos soportados en esta iteración (equivalentes a los 5 retos actuales):
  | `challenge_type` | Parámetros | Condición de completado |
  |---|---|---|
  | `REACH_ZONE` | zona objetivo (marcador `GoalZone`), requerir salto (bool) | El jugador entra en la zona (habiendo saltado si se requiere) |
  | `DEFEAT_ENEMIES` | cantidad `N` (por defecto: todos los no inmortales ni estacionarios) | `N` enemigos derrotados |
  | `OPEN_CHEST_AND_LOOT` | `id` del cofre (opcional) | Cofre abierto y el inventario aumentó |
  | `SOLVE_PUZZLES` | requerir baldosa (bool), requerir pedestal (bool) | Todas las piezas requeridas activas |
  | `CAST_ON_ALTAR` | — | El altar tiene un elemento activo |
  | `NONE` | — | La puerta Norte está abierta desde el inicio |
- **RN-06 (Orden de Stages)**: La secuencia de la mazmorra tutorial es una lista ordenada de escenas de mapa. Las transiciones Norte/Sur y el estado `completed` de cada Stage se mantienen como hoy (RN-03 de la spec `10`), pero los umbrales de las puertas y los puntos de aparición se derivan de los marcadores `NorthGate`, `SouthGate` y `PlayerSpawn` del mapa.
- **RN-07 (Core puro)**: El Core (`game/src/core/`) **no** carga ni recorre escenas. Un adaptador lee la escena y produce una estructura de datos pura (definición del Stage) que consumen `ArenaLayoutConfig` y `TutorialStageDirectorCore`. La lógica de datos debe ser probable con definiciones construidas en tests sin `.tscn`.
- **RN-08 (Paridad de comportamiento)**: Los 5 mapas migrados reproducen posiciones, stats, retos, títulos y textos de objetivo actuales; la suite existente (`test_tutorial_stages.gd` y relacionadas) sigue en verde, adaptada a la nueva fuente de datos.
- **RN-09 (Visualización en el editor)**: Cada marcador muestra en el editor una representación visible (caja/malla o ícono con color por tipo) para poder colocarlo con precisión; esa ayuda visual no aparece en el juego, donde la vista real la construye el adaptador.
- **RN-10 (Cero contenido de nivel en código)**: Todo lo que se construye en un nivel proviene de un mapa editable. Se **eliminan** del código:
  - Los layouts por Stage de `ArenaLayoutConfig.configure_for_tutorial_stage` y las constantes de posición/umbrales de puertas de `TutorialStageDirectorCore`.
  - Los títulos y textos de objetivo por Stage (pasan al mapa, RN-01).
  - El layout del *Test Arena* sandbox de 4 cuartos (`_activity_rooms`, bloques, spawns y puzzles en `_init`), que ya no se usa en tiempo de ejecución; no se migra.
  - La construcción procedural de salas en el adaptador (`_build_single_tutorial_stage_room`, colores por Stage y decoración fija como la del Stage 1): la vista se genera a partir de los marcadores del mapa (suelo, muros, plataformas y `Decoration`).
  En el código solo quedan reglas genéricas (cómo se evalúa cada tipo de reto, colisiones, transiciones) y valores por defecto de los marcadores.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Mover un enemigo en el editor cambia su posición en el juego
- **Dado** el mapa del Stage 2 abierto en el editor de Godot
- **Cuando** el diseñador arrastra el marcador `goblin_left` a otra posición y guarda la escena
- **Entonces** al jugar el Stage 2 el Orco aparece en la nueva posición, sin cambios de código.

### Escenario 2: Editar stats desde el Inspector
- **Dado** un marcador `CombatTargetSpawn` en un mapa
- **Cuando** se cambia su HP máximo a `120` y su defensa a `5` en el Inspector
- **Entonces** el objetivo de combate generado en ese Stage tiene `120` HP y `5` de defensa.

### Escenario 3: Sala de forma libre
- **Dado** un mapa compuesto por dos `FloorArea` en forma de "L" rodeados de `Wall`
- **Cuando** el jugador camina por la sala
- **Entonces** puede recorrer toda la "L", no sale de la unión de suelos y los muros lo bloquean.

### Escenario 4: Cambiar el tipo de reto desde el mapa
- **Dado** el mapa del Stage 3 con `challenge_type = OPEN_CHEST_AND_LOOT`
- **Cuando** el diseñador lo cambia a `DEFEAT_ENEMIES` con `N = 1` y añade un enemigo
- **Entonces** la Reja Norte se abre al derrotar a ese enemigo y no al abrir el cofre.

### Escenario 5: Paridad de los 5 Stages migrados
- **Dado** los 5 mapas migrados
- **Cuando** se juega la mazmorra tutorial de principio a fin
- **Entonces** cada Stage presenta el mismo contenido, reto, título y textos que en la versión `10`, y las transiciones Norte/Sur funcionan igual.

### Escenario 6: Ningún layout de nivel queda en código
- **Dado** el proyecto tras la migración
- **Cuando** se revisan `ArenaLayoutConfig`, `TutorialStageDirectorCore` y `GodotCombatArenaAdapter`
- **Entonces** no contienen posiciones, tamaños de sala, spawns, títulos ni textos específicos de ningún Stage; todo proviene de las escenas de mapa.

### Escenario 7: Conversión pura validada en tests
- **Dado** una definición de Stage construida en un test (sin escena)
- **Cuando** se aplica a `ArenaLayoutConfig` y `TutorialStageDirectorCore`
- **Entonces** los spawns, muros, límites, puertas y la evaluación del reto coinciden con la definición.

## 4. Casos Borde y Manejo de Errores
- **Mapa sin `PlayerSpawn`**: Se usa el centro del primer `FloorArea` y se emite una advertencia.
- **Mapa sin `FloorArea`**: El mapa se considera inválido; se registra un error claro y se carga un suelo por defecto para no bloquear el juego.
- **Mapa sin `NorthGate`** en un Stage que no es el último: advertencia; no hay transición Norte. En el último Stage es válido.
- **`id` duplicados** entre marcadores del mismo tipo: advertencia y se añade sufijo automático (`_2`, `_3`).
- **Reto que referencia elementos ausentes** (p. ej. `SOLVE_PUZZLES` sin baldosa, `CAST_ON_ALTAR` sin altar, `DEFEAT_ENEMIES` con `N` mayor que los enemigos existentes): advertencia al cargar; `N` se limita al número disponible y los requisitos ausentes se ignoran.
- **Rotación no múltiplo de 90°** en geometría: se redondea con advertencia (RN-04).
- **Escena de la lista de Stages inexistente o corrupta**: error claro en consola y se omite ese Stage de la secuencia.
- **Marcador de decoración con escena inválida**: se omite con advertencia, sin afectar colisiones ni reto.

## 5. Fuera de Alcance (Out of Scope)
- Editor de niveles dentro del juego en tiempo de ejecución.
- Formatos externos (JSON/texto) para los mapas.
- Geometría rotada arbitrariamente, **rampas** inclinadas o colisión por malla (*trimesh*): quedan para una spec futura, apoyándose en el tipo de forma de RN-04.
- Nuevos tipos de reto más allá de los listados en RN-05 (combinaciones libres de reglas).
- Añadir nuevos Stages a la mazmorra más allá de los 5 migrados (la lista ordenada lo permitirá, pero no se diseñan stages nuevos en esta iteración).
- Migrar el *Test Arena* sandbox de 4 cuartos (se elimina, RN-10). La Aldea y el Jefe usarán este mismo sistema de mapas cuando se especifiquen.
