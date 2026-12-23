# Especificación: Pueblo Neblinoso (Hub Canónico en Blockout)

- **ID**: `210-pueblo-neblinoso`
- **Estado**: Borrador
- **Fecha**: 2026-12-23
- **Escena base de referencia**: `game/levels/hub_town_prototype/`

## 1. Objetivo y Resumen
Construir la primera versión jugable y modular de **Pueblo Neblinoso**, el pueblo/hub principal del juego, tomando `hub_town_prototype` como base técnica y utilizando exclusivamente bloques **Cyclops (`CyclopsBlock`)** para que la geometría pueda ampliarse, reducirse y reemplazarse por assets definitivos sin rehacer la lógica.

El pueblo replica la distribución de una **Plaza Bolívar**: una fuente central con el **Cristal de Guardado**, caminerías cardinales y diagonales que dividen la plaza en cuadrantes delimitados con bloques simples, puestos de **NPCs de tienda y forja**, la **Sabia** en la plaza, salida **Norte** hacia `poc_dungeon`, y **dos edificios interactuables con escenas interiores separadas**: **Inn / Bar** y **Biblioteca del Pueblo**.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Blockout Modular con Cyclops):** Toda la geometría exterior e interior (suelo, caminerías, jardineras/sectores, fuente, fachadas, puertas y límites) se construye con `CyclopsBlock` en unidades enteras (`1u`), editable en el Viewport 3D (`@tool`) y sin colorimetría artística fija en esta iteración.
- **RN-02 (Distribución Tipo Plaza Bolívar):**
  - Tamaño inicial recomendado: **`32 × 32 m`** (fácilmente escalable ajustando los bloques exteriores y cuadrantes).
  - **Centro:** Fuente central elevada con el **Cristal de Guardado**.
  - **4 cuadrantes** delimitados con bloques simples (jardineras/bancas placeholder) separados por caminerías cardinales (N–S, E–O) y diagonales convergentes en la fuente.
  - **Norte:** Arco/camino de salida con portal hacia `poc_dungeon` (con `target_spawn_id`).
  - **Este:** Puestos al aire libre de **Tendero** (`ShopCore`) y **Herrero** (`BlacksmithCore`).
  - **Oeste:** Edificio interactuable **Biblioteca del Pueblo** (transición a escena interior separada).
  - **Sur:** Edificio interactuable **Inn / Bar** (transición a escena interior separada).
  - **Plaza:** **Sabia / Dadora de Misión Principal** cerca del corredor central.
- **RN-03 (Cristal Central con Menú de 2 Opciones):** Interactuar con el Cristal de la fuente (`E` / `JOY_BUTTON_Y`) abre un menú/diálogo con exactamente dos opciones:
  1. **Curar y Guardar:** restaura HP/revive a la Party Dual y guarda la partida (`user://save_poc.json`).
  2. **Volver al Hub Técnico:** transiciona a `hub_level.tscn` (`PlayerSessionCore.SCENE_HUB`).
- **RN-04 (Pueblo Pacífico con Físicas Activas):**
  - Combate deshabilitado (`combat_enabled = false`), armas ocultas y postura relajada.
  - Locomoción, salto determinista, **empujar/jalar cajas** y **levantar/lanzar** (*Lift & Carry*) permanecen habilitados para soportar futuros puzzles ocultos en el pueblo.
- **RN-05 (Escena Interior — Inn / Bar):**
  - Escena separada con salida de regreso a la puerta Sur de `Pueblo Neblinoso` (`target_spawn_id`).
  - Incluye:
    - **Posadero / Mostrador:** opción para **descansar** (curar al grupo) y **cambiar la hora** (aplicando los presets de colorimetría existentes de sesión/iluminación).
    - **Clientes / Aventureros:** NPCs interactuables con diálogo.
    - **Misiones de caza / recompensa:** acceso a aceptar/entregar al menos una misión de caza/recompensa (integrado con `QuestJournalCore` y `DialogueCore`).
- **RN-06 (Escena Interior — Biblioteca):**
  - Escena separada con salida de regreso a la puerta Oeste de `Pueblo Neblinoso` (`target_spawn_id`).
  - Incluye **1 libro/estante interactuable inicial** (diseño extensible para añadir más libros) que abre un **visor de libro UI funcional** (título, cuerpo de texto paginable o scrollable y botón cerrar, sin assets gráficos custom por ahora).
- **RN-07 (Enrutamiento Exacto por `target_spawn_id`):** Todas las transiciones (Pueblo ↔ Inn/Bar, Pueblo ↔ Biblioteca, Pueblo → `poc_dungeon`) restauran la posición del jugador en el punto exacto frente a la puerta o entrada correspondiente.
- **RN-08 (Estándar de Nivel y Controles):** Las 3 escenas (Pueblo, Inn/Bar, Biblioteca) siguen `level-creation-and-parity` (`@tool`, `SubViewportContainer` sin ocultar nodos en Editor 3D, `GodotLevelGameplayBootstrap`, `GodotFollowCameraAdapter` y tabla canónica de controles).

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Interacción con el Cristal Central de la Fuente
- **Dado** que el jugador está en la plaza de `Pueblo Neblinoso` frente al Cristal de la fuente
- **Cuando** pulsa `E` (o `JOY_BUTTON_Y` en mando)
- **Entonces** se muestran dos opciones: **Curar y Guardar** y **Volver al Hub Técnico**
- **Y** elegir **Curar y Guardar** cura a la Party Dual y persiste el estado sin cambiar de escena
- **Y** elegir **Volver al Hub Técnico** transiciona a `hub_level.tscn`.

### Escenario 2: Reglas Pacíficas vs. Físicas de Puzzle
- **Dado** que el jugador se encuentra en `Pueblo Neblinoso`
- **Cuando** intenta atacar (`Clic Izq` / `J` / `JOY_BUTTON_B`)
- **Entonces** no se ejecuta ningún ataque ni se muestra el arma en mano
- **Y** el jugador sí puede saltar, levantar/lanzar y empujar/jalar objetos compatibles.

### Escenario 3: Entrada y Salida del Inn / Bar
- **Dado** que el jugador está frente a la puerta Sur del **Inn / Bar**
- **Cuando** interactúa con la puerta (`E` / `JOY_BUTTON_Y`)
- **Entonces** carga la escena interior separada del Inn/Bar
- **Y** puede descansar (curando al grupo), cambiar la hora (preset de colorimetría), hablar con clientes y consultar misiones de caza/recompensa
- **Y** al salir por la puerta regresa al exterior frente al Inn/Bar (`target_spawn_id`).

### Escenario 4: Entrada, Visor de Libro y Salida de la Biblioteca
- **Dado** que el jugador está frente a la puerta Oeste de la **Biblioteca**
- **Cuando** interactúa con la puerta (`E` / `JOY_BUTTON_Y`)
- **Entonces** carga la escena interior separada de la Biblioteca
- **Y** al interactuar con el libro disponible se abre el **visor de libro UI funcional** (y puede cerrarse con `Esc` / `B` / botón cerrar bloqueando movimiento mientras está abierto)
- **Y** al salir por la puerta regresa al exterior frente a la Biblioteca (`target_spawn_id`).

### Escenario 5: Salida Norte a `poc_dungeon`
- **Dado** que el jugador llega al portal/camino Norte de `Pueblo Neblinoso`
- **Cuando** interactúa con la salida (`E` / `JOY_BUTTON_Y`)
- **Entonces** transiciona a `poc_dungeon_level.tscn` respetando el `target_spawn_id` configurado.

### Escenario 6: Tiendas y Misión Principal en la Plaza
- **Dado** que el jugador camina al sector Este o a la plaza central
- **Cuando** interactúa con el **Tendero**, el **Herrero** o la **Sabia**
- **Entonces** se abren correctamente las UIs de Tienda (`ShopCore`), Forja (`BlacksmithCore`) y el diálogo de misión principal (`DialogueCore` + `QuestJournalCore`).

## 4. Casos Borde y Manejo de Errores
- **Cierre de UI con `Espacio` / `Esc`:** Al cerrar el visor de libro, el menú del cristal o la tienda/forja, se mantiene el *input latch* para evitar saltos o re-interacciones accidentales en el mismo frame.
- **Spawn inválido o ausente:** Si un `target_spawn_id` no existe en la escena destino, el jugador aparece en el `PlayerSpawn` por defecto sin quedar atrapado ni caer al vacío.
- **Muerte / bordes:** Los bordes perimetrales del pueblo y los interiores cuentan con colisiones sólidas (`BorderWalls` / bloques) para impedir salir del mapa.
- **Resolución de cámara en `SubViewport`:** Todas las interacciones y adaptadores usan `GodotFollowCameraAdapter.resolve_active_camera_for_node(...)`.
- **Extensibilidad de libros y tamaño:** Agregar un nuevo libro en la Biblioteca o cambiar la escala de los `CyclopsBlock` de la plaza no debe requerir modificar el Core ni el script del visor.

## 5. Fuera de Alcance (Out of Scope)
- Assets 3D definitivos (fachadas detalladas, fuente esculpida, muebles, libros 3D, NPCs finales).
- Colorimetría/niebla artística final y cielo pintado (solo se conecta el selector de hora/preset en el Inn).
- Terreno splatmap / follaje (`terrain_splat_brush`).
- Puzzles ocultos concretos dentro del pueblo (solo se dejan activas las capacidades físicas de saltar, empujar y levantar).
- Más de 1 libro en la biblioteca (la arquitectura queda lista para añadir más después).
