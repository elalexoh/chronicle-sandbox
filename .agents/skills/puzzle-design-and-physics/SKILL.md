---
name: puzzle-design-and-physics
description: >-
  Estándar de diseño, física determinista (60 Hz / AABB) y arquitectura Clean Core para puzzles
  en CoralBone: cajas empujables/jalables, Lift & Carry con apilamiento en bordes sin centrado,
  placas de peso, pedestales, compuertas lógicas (AND/OR), interruptores elementales y puzzles
  elementales activos por elemento. Úsese al diseñar, implementar o validar salas de puzzle.
---

# Skill: Diseño de Puzzles y Física Determinista (`puzzle-design-and-physics`)

Esta skill define las reglas de comportamiento, física y arquitectura que deben cumplir todos los puzzles de mazmorra en CoralBone.

---

## 1. Principios de Diseño y Arquitectura
1. **Scene-Agnostic & Plug-and-Play:** Toda sala o nivel delega el descubrimiento y evaluación de puzzles en `GodotPuzzleOrchestrator` (`game/src/adapters/interaction/godot_puzzle_orchestrator.gd`) y `GodotPushBoxOrchestrator` (`game/src/adapters/interaction/godot_push_box_orchestrator.gd`). Prohibido cablear lógica de puzzles ad-hoc en scripts de nivel.
2. **Física Determinista 60 Hz (Sin `RigidBody3D`):** Las cajas empujables, objetos levantables y sus colisiones se resuelven en clases `RefCounted` puras (`game/src/core/interaction/`) mediante volúmenes AABB y pasos deterministas a 60 Hz. Esto evita *stacking jitter*, rotaciones accidentales y garantiza pruebas unitarias headless (`.\test.cmd`).
3. **Cero Atravesamiento (Invariante AABB):** Ninguna caja lanzada o empujada puede invadir el volumen de otra caja, barril, muro o `GodotPushableBox`, sin importar la distancia o ángulo del lanzamiento.
4. **Anti-Softlock Obligatorio:**
   - Todo objeto levantable o caja empujable que caiga fuera de límites (`y < -4.0`) regresa automáticamente a su posición de spawn.
   - Las salas con puzzles elementales deben incluir una **Fuente de Nácar** (`GodotNacarFountain`) o mecanismo equivalente que garantice cargas mínimas de magicite (`min_charges = 3`).
5. **Compuertas Lógicas Multi-Nodo (`AND` / `OR`):** `PuzzleGateGraphCore` conecta $N$ entradas por ID (`WeightSwitch`, `CrystalPedestal`, `GodotElementalReceptor`) hacia múltiples salidas (`north_gate`, cofres opcionales, puentes).

---

## 2. Tipos de Puzzles Implementados y Comportamiento Esperado

### 2.1 Cajas Empujables / Jalables (`PushableBoxCore` + `GodotPushableBox`)
- **Movimiento cardinal estricto:** 4 direcciones (`+X`, `-X`, `+Z`, `-Z`) detectando la cara de contacto con el jugador.
- **Validación al jalar (*pull*):** Antes de mover la caja hacia atrás, valida que el espacio detrás del jugador esté libre de muros u otras cajas.
- **Gravedad y desniveles:** Si sale de una repisa, cae verticalmente con gravedad determinista hasta el siguiente soporte.
- **Snap magnético:** Al entrar en el `switch_snap_radius` de una placa de peso, se alinea suavemente al centro de la placa.

### 2.2 Lift & Carry + Apilamiento (`LiftAndCarryCore` + `CarryableEntityCore`)
- **Levantar (`[X]`):** Levanta barriles (`0.70 × 0.75 × 0.70 m`), llaves de cristal (`0.45 × 0.70 × 0.45 m`) o enemigos enlazados. Reduce la velocidad del jugador al `80%` y bloquea el ataque melee `[A]`.
- **Colisión AABB separada por ejes (`XZ` luego `Y`) al lanzar:**
  - **Impacto lateral:** Si choca de lado contra otra `CarryableEntityCore` o una `PushableBoxCore`, anula la velocidad horizontal en la cara de contacto (`half_A + half_B`) y cae verticalmente junto a ella sin atravesarla.
  - **Caída sobre la tapa superior (incluso en el borde):** Si la huella en `XZ` de la caja lanzada solapa la tapa de otra caja desde arriba (`stack_level < max_stack_height = 3`), queda apilada/apoyada encima **conservando su posición `(x, z)` de caída sin centrarse**.
  - **Tope de torre (`max_stack_height = 3`):** Si cae sobre una torre que ya está en nivel 3, se expulsa lateralmente por el eje de menor penetración para caer al lado sin solaparse.
- **Entorno estático (repisas/muros Cyclops):** `GodotPuzzleOrchestrator` evalúa 3 rayos frontales y 5 rayos verticales (centro + 4 esquinas) excluyendo los cuerpos físicos de cajas para evitar conflictos con el AABB del Core.

### 2.3 Placas de Peso (`WeightSwitchMarker` + `DungeonPuzzleCore`)
- Se activan mientras permanezca encima el jugador, un objeto levantable estacionario o una `PushableBoxCore`.
- Son **no-latch** por defecto: si se retira el peso, vuelven a estado inactivo.

### 2.4 Pedestal y Llave de Cristal (`CrystalPedestalMarker` + `DungeonPuzzleCore`)
- Solo se activa cuando una entidad con `kind == KIND_CRYSTAL_KEY` reposa dentro del radio del pedestal, encajándose visualmente en el centro superior (`+0.65 m`).

### 2.5 Fuentes de Nácar (`GodotNacarFountain` + `NacarFountainCore`)
- Al interactuar (`[E]` / `[Y]`) sobre la baldosa, rellena la magicite del elemento configurado hasta garantizar al menos `min_charges` (por defecto `3`) sin exceder la capacidad del inventario.

---

## 3. Distinción Elemental: Interruptor Pasivo vs Puzzle Elemental Activo

### 3.1 Interruptor / Brasero Elemental (`is_obstacle = false`)
- **Función:** Actúa como entrada booleana de `PuzzleGateGraphCore` (`output_target_id`).
- **Comportamiento:** Recibe directamente la detonación del hechizo del Target Ring que coincida con `required_element` (normalizando variantes `I/II/III` o `ANY`) y cambia a estado `ACTIVO` para abrir una puerta o cofre.

### 3.2 Obstáculo o Puzzle Elemental Activo (`is_obstacle = true` / Mecánica Compuesta)
- **Función:** El hechizo **no abre la puerta directamente**; actúa como **catalizador físico o mecánico** sobre el entorno o una entidad para habilitar otra mecánica del jugador.
- **Ejemplo actual:** `Zarzas_Pyra` (`GodotElementalReceptor` con `is_obstacle = true`, `required_element = "PYRA"`, `output_target_id = ""`), que bloquea físicamente el corredor con su `StaticBody3D` hasta ser quemada con fuego para permitir el paso de una `PushableBox`.

### 3.3 Estándar de Diseño por Elemento (Puzzles Elementales Activos)
Cada elemento debe resolver un tipo de interacción física/lógica distinta:

| Elemento | Rol Mecánico | Comportamiento Esperado |
| :--- | :--- | :--- |
| **PYRA** *(Fuego)* | **Destrucción / Combustión** | Quema zarzas/barreras inflamables (`is_obstacle = true`) o detona barriles/mechas para despejar rutas o muros agrietados. |
| **CRIO** *(Hielo)* | **Solidificación / Bloque Arrojadizo** | Congela a un enemigo (o fuente/charco) convirtiéndolo en un **bloque sólido levantable (`CarryableEntityCore`)**: el jugador lo levanta con `[X]` y lo **lanza** para romper cristales frágiles, activar placas lejanas o usarlo como **escalón apilable**. |
| **FULGOR** *(Rayo)* | **Conducción / Temporizador** | Cierra circuitos eléctricos conduciendo corriente a través de cajas metálicas/tótems hacia receptores aislados, o carga condensadores con ventana de tiempo limitada. |
| **CEFIRO** *(Viento)* | **Impulso a Distancia / Despeje** | Empuja objetos/cajas en zonas inaccesibles al jugador (tras rejas o fosos) mediante una ráfaga direccional, o disipa niebla/esporas bloqueantes. |
| **GRAVITAS** *(Gravedad)* | **Peso Reforzado / Atracción** | Hundefuerte placas de peso pesadas (donde 1 caja normal no basta) o atrae objetos/llaves lejanas hacia el centro del Target Ring. |
| **VITA** *(Cura)* | **Crecimiento / Restauración** | Hace crecer brotes marchitos en plataformas/escalones (`1u → 2u`) o restaura mecanismos dañados para volverlos operables. |
| **LUMEN** *(Luz)* | **Revelación / Disipación** | Disipa barreras de sombra o revela temporalmente plataformas y puentes invisibles. |

---

## 4. Checklist de Validación al Crear/Editar Salas de Puzzle
- [ ] ¿Todos los objetos empujables y lanzables tienen una salida anti-softlock (y `ResetBoxesPoint` si la sala puede atascarse)?
- [ ] ¿Si hay receptores elementales, existe una `GodotNacarFountain` del mismo elemento en la sala (o acceso previo garantizado)?
- [ ] ¿La altura de las repisas (`1u`, `2u`) coincide con la altura de salto + cajas/escalones (`PushableBox` = `0.855 m`, `Carryable` apilado = `0.75 m` por nivel)?
- [ ] ¿Se ejecutó `.\test.cmd` verificando las pruebas de `test_lift_and_carry.gd`, `test_push_pull_boxes.gd` y `test_elemental_puzzles_and_graph.gd`?
