# Especificación: Mecánica `[X]` Lift & Carry, Apilamiento en Torre e Interruptores de Puzzle (`07-lift-and-carry-mechanics`)

- **ID**: `07-lift-and-carry-mechanics`
- **Estado**: Completado
- **Fecha**: 2026-11-07

## 1. Objetivo y Resumen
Implementar el sistema determinista de **Levantar, Cargar, Apilar en Torre y Lanzar (`[X]` Lift & Carry)** inspirado en *Final Fantasy Crystal Chronicles: Ring of Fates* (Nintendo DS) dentro del *Test Arena*, junto con dos mecánicas de puzzle de mazmorra: un **Interruptor de Peso en el Suelo (`WeightSwitchCore`)** y un **Pedestal de Llave de Cristal (`CrystalPedestalCore`)** conectados a una **Reja/Puerta de Mazmorra (`DungeonGateCore`)**.

El Clavat puede levantar con `[X]` tanto objetos físicos de escenario (**Barriles de KayKit** y **Orbe/Llave de Cristal**) como a los **Esqueletos vivos** del *Test Arena*, caminar al `80%` de velocidad, saltar con `[B]`, apilarlos en torres de hasta `3` niveles o lanzarlos en parábola (`60 Hz` / `FX32`) causando daño por impacto al colisionar contra enemigos.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Levantar Entidades con `[X]` - Objetos y Enemigos Vivos)**:
  - Cuando el Clavat no lleva nada (`is_carrying() == false`), está fuera de ataque y presiona `[X]` (`is_button_x_just_pressed()`):
    - Busca el objeto o enemigo levantable activo más cercano dentro del alcance frontal (`lift_reach = 1.65m`, cono frontal amplio).
    - Si el objeto objetivo es parte de una torre apilada, toma el elemento superior de la pila (o levanta la base junto con su pila si está en la base, hasta el tope de torre de `3` niveles).
    - El objeto/enemigo pasa a estado `CARRIED` anclado sobre la cabeza del Clavat (`carry_height_offset = 1.75m`). Si es un enemigo vivo (`CombatTargetCore`), queda inmovilizado sobre la cabeza del jugador mientras es transportado.
- **RN-02 (Restricciones de Locomoción y Combate durante `CARRYING`)**:
  - Mientras `is_carrying() == true`:
    - La velocidad horizontal de caminata se multiplica por `carry_move_speed_multiplier = 0.80` (`80%`).
    - Se permite saltar normalmente con `[B]`.
    - El inicio de ataques con espada `[A]` queda bloqueado hasta soltar o lanzar el objeto cargado con `[X]`.
- **RN-03 (Lanzar en Parábola `FX32` vs Apilar en Torre con `[X]`)**:
  - Al presionar `[X]` mientras se carga un objeto (`is_carrying() == true`):
    - **Apilamiento en Torre (`Stacking`)**: Si frente al Clavat (dentro de `stack_reach = 1.55m`) hay otro objeto estacionario apilable con altura de torre `< max_stack_height` (`3` niveles), el objeto cargado se coloca encima formando una torre (`stack_level = base_level + 1`).
    - **Lanzamiento Parabólico (`Throw`)**: Si no hay un receptor de torre directo al frente, el objeto es lanzado hacia la dirección de orientación del Clavat con impulso horizontal (`throw_horizontal_fx32`) y vertical (`throw_vertical_fx32`) a `60 Hz`.
    - **Impacto de Objeto Lanzado**: Si un objeto lanzado en vuelo (`THROWN`) impacta dentro del radio de un enemigo vivo (`CombatTargetCore`), le inflige `throw_impact_damage` (`20` de daño) con *knockback* y *hitstop*, y el objeto rebota/aterriza en el suelo.
- **RN-04 (Puzzles de Mazmorra: Interruptor de Peso, Pedestal de Cristal y Reja)**:
  - **Interruptor de Peso (`WeightSwitchCore`)**: Ubicado en el suelo del *Test Arena*. Permanece activado (`is_pressed == true`) mientras cualquier objeto levantable estacionario (ej. un barril), un enemigo o el propio jugador se encuentre dentro de su radio de presión (`switch_radius = 0.95m`). Si se retira el peso, vuelve a `is_pressed = false`.
  - **Pedestal de Llave de Cristal (`CrystalPedestalCore`)**: Ubicado en el *Test Arena*. Se activa (`is_unlocked == true`) cuando la **Llave/Orbe de Cristal (`crystal_key_orb`)** es colocada o lanzada dentro de su receptáculo (`pedestal_radius = 1.05m`), encajando el cristal sobre el pedestal.
  - **Reja/Puerta de Mazmorra (`DungeonGateCore`)**: Se abre (`is_open == true`, bajando sus barrotes en el escenario 3D) cuando el Interruptor de Peso está presionado **o** cuando el Pedestal de Cristal está activado (y desbloquea completamente el paso cuando ambos están activos).
- **RN-05 (Mapeo de Controles y Modelos CC0 de KayKit)**:
  - El botón `[X]` responde a `I`, `C`, `E` / `Clic Derecho` (`MOUSE_BUTTON_RIGHT`) y Gamepad (`JOY_BUTTON_Y` / Norte).
  - Se utilizan los modelos CC0 de **KayKit Dungeon Remastered** (`kaykit_barrel_small.glb`, `kaykit_key.glb`, reja/columnas) junto con las animaciones `PickUp` y `Throw` de `kaykit_knight.glb`.
- **RN-06 (Zonificación del *Test Arena* en 4 Cuartos con Colisión Física Sólida y Packs Locales `PSX_Dungeon` + `kenney_mini-dungeon`)**:
  - El *Test Arena* se divide en **4 Cuartos dedicados** construidos con las paredes/arcos/suelos de **`assets/PSX_Dungeon`** (`Wall_01.fbx`, `Door_Frame_01.fbx`, `Floor_Tiles.fbx`, `Pillar.fbx`) y los personajes/ítems interactivos de **`assets/kenney_mini-dungeon`** (`character-human.glb`, `character-orc.glb`, `barrel.glb`, `chest.glb`, `coin.glb`, `trap.glb`, `column.glb`, `gate.glb`, `rocks.glb`, `wood-structure.glb`):
    1. **Cuarto 1 (Suroeste): Combate Cuerpo a Cuerpo** (`Dummy` + `2 Orcos de Kenney`).
    2. **Cuarto 2 (Sureste): Botín y Cofres** (`Cofre de Kenney` + drops de monedas y gemas).
    3. **Cuarto 3 (Noreste): Lift, Stack y Baldosa de Peso** (`Baldosa/Trampa` + `2 Barriles de Kenney` colocados inmediatamente a su lado + guía paso a paso).
    4. **Cuarto 4 (Noroeste): Pedestal de Cristal y Reja de Mazmorra** (`Llave de Cristal` junto al `Pedestal/Columna` y la `Reja de Kenney`).
  - **Colisiones Físicas Sólidas (Jugador, Enemigos y Objetos Lanzados)**:
    - Cada muro de cuarto cuenta con un `StaticBody3D` + `BoxShape3D` real para que el `CharacterBody3D` del jugador choque y no pueda atravesar las paredes (entrando únicamente por el arco/puerta frontal).
    - `ArenaLayoutConfig.resolve_wall_collisions(from_pos, to_pos, radius)` restringe también la posición de los **Enemigos (`CombatTargetCore`)**, **Objetos Lanzados (`CarryableEntityCore`)** y **Drops de Botín (`LootDropEntityCore`)** para que nunca atraviesen las paredes de los cuartos durante el *knockback* o al ser lanzados con `[X]`.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Levantar un Barril con `[X]`, moverse al 80% y bloquear `[A]`
- **Dado** que el Clavat está frente a un barril levantable a menos de `1.65m`
- **Cuando** presiona `[X]`
- **Entonces** el barril pasa a estado `CARRIED` sobre la cabeza del Clavat, el multiplicador de velocidad de locomoción cambia a `0.80` y presionar `[A]` no inicia ataques de espada.

### Escenario 2: Lanzar un Barril contra un Esqueleto causa daño por impacto
- **Dado** que el Clavat lleva un barril sobre su cabeza mirando hacia un Esqueleto (`60 HP`)
- **Cuando** presiona `[X]` para lanzarlo en parábola
- **Entonces** el barril vuela hacia adelante, impacta al Esqueleto infligiéndole `20` de daño con *knockback*, y el barril aterriza en el suelo.

### Escenario 3: Apilar Barriles en Torre de hasta 3 niveles
- **Dado** que hay un barril `B1` en el suelo y el Clavat carga un segundo barril `B2`
- **Cuando** el Clavat se coloca frente a `B1` y presiona `[X]`
- **Entonces** `B2` se apila sobre `B1` en el nivel `2` (`y = base.y + item_height`), y permite apilar un tercer objeto hasta el límite de `3` niveles.

### Escenario 4: Levantar un Esqueleto vivo y lanzarlo
- **Dado** que el Clavat está frente a un Esqueleto vivo y presiona `[X]`
- **Cuando** lo levanta sobre su cabeza y luego vuelve a presionar `[X]`
- **Entonces** el Esqueleto es transportado sin poder moverse y al ser lanzado aterriza en la nueva posición sufriendo daño de caída/impacto.

### Escenario 5: Activar el Interruptor de Peso y el Pedestal de Cristal abre la Reja
- **Dado** que la Reja de Mazmorra inicia cerrada (`is_open == false`)
- **Cuando** el jugador coloca un barril sobre el Interruptor de Peso o encaja la Llave de Cristal en el Pedestal
- **Entonces** el mecanismo correspondiente pasa a activo y la Reja de Mazmorra cambia a `is_open == true`.

## 4. Casos Borde y Manejo de Errores
- **Intentar apilar un 4to objeto sobre una torre de 3 niveles**: El sistema detecta que la torre alcanzó `max_stack_height = 3` y en lugar de apilar ejecuta el lanzamiento parabólico normal.
- **Límites del Test Arena al lanzar objetos**: Si un objeto o enemigo es lanzado hacia el borde del mapa `20x20`, su posición horizontal se restringe con `ArenaLayoutConfig.clamp_to_bounds`.
- **Enemigo cargado que muere o se reinicia**: Si el objetivo cargado deja de ser válido, `LiftAndCarryCore` libera la carga de forma segura volviendo a `IDLE`.

## 5. Fuera de Alcance (Out of Scope)
- Lanzar hechizos o *Target Ring* mientras se carga un objeto (corresponde a `specs/08-magic-target-ring-and-stacking`).
- Cooperación de IA para apilar personajes en torre de 4 jugadores (corresponde a `specs/10-party-ai-and-enemies`).
