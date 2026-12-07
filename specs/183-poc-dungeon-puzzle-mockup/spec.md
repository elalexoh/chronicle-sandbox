# Especificación: Maqueta de Mazmorra PoC y Elementos Modulares de Puzzle

- **ID**: `183-poc-dungeon-puzzle-mockup`
- **Estado**: Borrador
- **Fecha**: 2026-12-07

---

## 1. Objetivo y Resumen

Construir la primera maqueta jugable de la **Mazmorra real del PoC** en `game/levels/poc_dungeon/`, compuesta por 4 stages independientes (`stage_01.tscn` a `stage_04.tscn`) enlazados entre sí mediante puertas y puntos de spawn (`StageMapRoot` / `GodotStageLoader`), utilizando exclusivamente geometría básica de **CyclopsBlock** identificada visualmente (sin modelos 3D definitivos ni combates).

Para soportar el diseño de puzzles progresivos definido mediante *Puzzle Dependency Charts*, esta especificación incluye completar los **elementos modulares mínimos** en `core/` y sus adaptadores visuales simples en Cyclops:
1. **Receptores y Obstáculos Elementales** (reaccionan a `Pyra`, `Crio`, `Fulgor` lanzados con el *Target Ring*).
2. **Compuertas lógicas (`AND` / `OR`)** en `DungeonPuzzleCore` para combinar $N$ entradas (placas de peso, pedestales, receptores) hacia múltiples salidas (rejas de puerta y cofres opcionales).
3. **Fuentes de Nácar** recargables en sala + inventario mágico inicial, evitando bloqueos en ausencia de combates/drops.

---

## 2. Reglas de Negocio / Mecánicas

- **RN-01 — Arquitectura de Stages Enlazados (`game/levels/poc_dungeon/`)**:
  - La mazmorra se organiza en `stage_01.tscn`, `stage_02.tscn`, `stage_03.tscn` y `stage_04.tscn`, registrados en un recurso de secuencia (`poc_dungeon.tres`) y orquestados por un controlador de nivel bajo `GodotLevelGameplayBootstrap`.
  - Cada stage define su geometría con `CyclopsBlock` (`1u = 1m`), marcadores de spawn (`PlayerSpawnMarker`), puertas Norte/Sur (`GateMarker`) con transición bidireccional entre salas y muros invisibles (`BorderWalls`) en bordes expuestos.
  - Acceso habilitado desde `BootSelector` y desde un cristal `Portal_poc_dungeon` en `hub_level`, además de `HubReturnPortal` para volver al Hub.

- **RN-02 — Compuertas Lógicas Modulares (`AND` / `OR`)**:
  - `DungeonPuzzleCore` (o un evaluador modular de grafo/compuertas compatible) debe soportar múltiples salidas (`gate`, `optional_chest`, etc.), cada una vinculada a una lista de condiciones con operador `AND` (todas activas) u `OR` (al menos una activa).
  - Las condiciones válidas incluyen: `WeightSwitch` (pisada por jugador, caja empujable o entidad cargable), `CrystalPedestal` (Llave de Cristal colocada/lanzada) y `ElementalReceptor` (activado por hechizo compatible).

- **RN-03 — Receptores y Obstáculos Elementales**:
  - Un **Receptor Elemental** tiene un `required_element` (`Pyra`, `Crio`, `Fulgor` o `ANY`), estado `activated: bool` y modo (`PERMANENT` o `TIMED`). Al recibir un impacto del *Target Ring* con el elemento esperado, cambia a `activated = true` y emite feedback visual (cambio de color en su bloque Cyclops).
  - Un **Obstáculo Elemental** (ej. hielo o zarzas bloqueando el riel de una caja) inicia con colisión sólida y, al recibir el elemento indicado (`Pyra` para derretir/quemar), desactiva su colisión y visibilidad para liberar el paso.

- **RN-04 — Fuentes de Nácar y Anti-Softlock**:
  - Al entrar a `poc_dungeon`, el inventario del jugador cuenta con cargas iniciales de `Pyra`, `Crio` y `Fulgor` en la Bolsa de Nácar.
  - Las salas que requieran magia (`stage_02`, `stage_03`, `stage_04`) incluyen al menos una **Fuente de Nácar** (bloque identificado) que recarga las cargas del elemento correspondiente al interactuar o pasar sobre ella.
  - Si una **Llave de Cristal** o **Barril** cae al vacío o fuera de límites válidos, reaparece automáticamente en su posición de origen.

- **RN-05 — Diseño de los 4 Stages de la Maqueta**:
  - **`stage_01` (Entrada):** Cristal de curación/retorno + plataforma opcional de `1u` para probar salto métrico (`1.20 m`) y *Lift & Carry* básico. Puerta a `stage_02` abierta por defecto.
  - **`stage_02` (Introducción Elemental):** 2 Receptores Elementales (`Pyra` o `Fulgor`), uno a nivel de suelo y otro en repisa de `1u` + Fuente de Nácar. Compuerta `AND` abre la puerta a `stage_03`.
  - **`stage_03` (Sala de las Runas — Puzzle Compuesto):** Dos ramas paralelas unidas por compuerta `AND` hacia la puerta de `stage_04`:
    - *Rama A:* Empujar Caja 1 como escalón junto a muro de `2u` → saltar (`1.20 m`) a plataforma de `2u` → recoger Llave de Cristal (*Lift & Carry*) → llevar/lanzar al Pedestal de Cristal.
    - *Rama B:* Despejar Obstáculo Elemental con `Pyra` → empujar Caja 2 sobre la Placa de Peso.
    - *Rama Opcional:* Lanzar Barril (*Lift & Carry*) a interruptor lejano para abrir un Cofre Opcional (bloque identificado).
  - **`stage_04` (Antesala):** Puerta final de maqueta/retorno y puzzle opcional de recompensa: apilar 2 barriles (`2u`) → saltar a repisa alta → activar Receptor Elemental (`Crio` o `Fulgor`) → abrir Cofre de preparación.

- **RN-06 — Representación Maqueta (Blockout Cyclops)**:
  - Todo elemento nuevo (receptor elemental, obstáculo elemental, fuente de Nácar, cofre, placas, pedestales, cajas, barriles, llave) se representa con bloques/formas básicas de Cyclops diferenciados por color y etiqueta flotante/nombre de nodo, sin requerir assets `.glb` finales.

---

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Transición bidireccional entre stages
- **Dado** que el jugador inicia en `stage_01` de `poc_dungeon`
- **Cuando** cruza la puerta abierta hacia `stage_02` (y posteriormente regresa por la puerta Sur)
- **Entonces** el sistema carga el stage destino, posiciona al jugador en el `PlayerSpawnMarker` correspondiente y mantiene su inventario y estado de party sin errores.

### Escenario 2: Activación de Receptores Elementales con Target Ring (`stage_02`)
- **Dado** que `stage_02` tiene 2 Receptores Elementales configurados para `Pyra` en compuerta `AND`
- **Cuando** el jugador canaliza `Pyra` sobre ambos receptores (usando la Fuente de Nácar si se queda sin cargas)
- **Entonces** ambos receptores cambian a estado activo y la puerta hacia `stage_03` se abre.

### Escenario 3: Resolución de Puzzle Compuesto (`stage_03`)
- **Dado** que `stage_03` tiene la Rama A (Caja 1 + plataforma `2u` + Llave + Pedestal) y la Rama B (Obstáculo `Pyra` + Caja 2 + Placa de Peso)
- **Cuando** el jugador completa ambas ramas en cualquier orden
- **Entonces** la compuerta `AND` se satisface y la puerta hacia `stage_04` se abre; si solo completa una rama, la puerta permanece cerrada.

### Escenario 4: Puzzle opcional y Anti-Softlock (`stage_03` y `stage_04`)
- **Dado** que el jugador lanza la Llave de Cristal o un Barril fuera de los límites del mapa
- **Cuando** el objeto cae por debajo del umbral de caída
- **Entonces** reaparece en su punto de origen sin bloquear la progresión de la sala.

---

## 4. Casos Borde y Manejo de Errores

- **Sin cargas mágicas:** El jugador gasta todas sus cargas antes de activar un receptor → la Fuente de Nácar de la sala restaura cargas ilimitadamente en la maqueta.
- **Hechizo de elemento incorrecto:** Lanzar `Crio` sobre un receptor de `Pyra` no debe activarlo (puede mostrar feedback neutro o ignorarse).
- **Caja empujada contra esquina o bloqueo:** Debe respetarse la colisión de `PushableBoxCore` y `BorderWalls` sin atravesar muros.
- **Entrada desde Editor / Modo `@tool`:** Todos los nodos nuevos deben ser visibles, seleccionables y configurables con `@export` en el editor 3D sin ejecutar lógica de gameplay en modo edición.

---

## 5. Fuera de Alcance (Out of Scope)

- Enemigos, combate melee/mágico contra IA, drops de combate y otorgamiento de XP.
- Sala 5 (Arena del Wyvern) y combate contra Jefe.
- Modelado 3D en Blender de antorchas, cristales, cofres, puertas o decoración final.
- Diálogos de NPCs o actualización de `QuestJournalCore` (se integrarán una vez validada manualmente esta maqueta).
