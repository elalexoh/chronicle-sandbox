# Especificación: Drops Físicos en el Suelo, Cofres y Sistema de Inventario Base (`06-loot-drops-and-inventory-core`)

- **ID**: `06-loot-drops-and-inventory-core`
- **Estado**: Completado
- **Fecha**: 2026-11-07

## 1. Objetivo y Resumen
Implementar el sistema determinista de **Drops Físicos en el Suelo (*Loot Bounce*)**, **Cofre de Tesoro interactivo** y **Gestión de Inventario Base (`InventoryCore`)** estilo *Final Fantasy Crystal Chronicles: Ring of Fates* (Nintendo DS) dentro del *Test Arena*.

Al derrotar a los Goblins o golpear el Cofre de Tesoro en la arena, se generan objetos físicos 3D con *Blob Shadow* (*Esferas de Magicite*, *Guiles*, *Pociones* y *Materiales de Forja*) que salen despedidos en parábola (`60 Hz` / `FX32`), rebotan contra el suelo y, tras completar su rebote inicial, son atraídos y recolectados automáticamente al acercarse el Clavat, mostrando popups flotantes retro (`+25 Gil`, `+1 Fire Magicite`) y actualizando el HUD.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Categorías de Ítems y Bolsa de Magicite en `InventoryCore`)**:
  - `InventoryCore` (`RefCounted`) gestiona cuatro categorías de botín:
    1. **Guiles (`CATEGORY_GIL`)**: Moneda acumulable en contador entero (`gil_balance >= 0`, tope `999999`).
    2. **Esferas de Magicite (`CATEGORY_MAGICITE`)**: Magias consumibles (`magicite_fire`, `magicite_blizzard`, `magicite_thunder`, `magicite_cure`, `magicite_clear`). La bolsa de Magicite tiene una capacidad total máxima configurable (`max_magicite_capacity = 10` esferas en total sumando todos los tipos).
    3. **Consumibles (`CATEGORY_CONSUMABLE`)**: Ítems como `item_potion` con tope por ranura (`max_stack_per_item = 99`).
    4. **Materiales de Forja (`CATEGORY_MATERIAL`)**: Ítems como `mat_bronze_shard` y `mat_crystal_ore` con tope por ranura (`99`).
- **RN-02 (Física de Eyección Parabólica y Rebote en Suelo - *Loot Bounce* a `60 Hz` / `FX32`)**:
  - Cada `LootDropEntityCore` nace en la posición de la fuente (enemigo derrotado o cofre abierto) con una velocidad horizontal radial determinista y una velocidad vertical inicial ascendente (`initial_up_fx32`).
  - En cada tick de `60 Hz`, aplica gravedad (`gravity_fx32`) sobre su altura `position.y`.
  - Cuando `position.y <= ground_y`:
    - Si aún le quedan rebotes (`bounce_count < max_bounces`, por defecto `2` rebotes), invierte y amortigua su velocidad vertical (`velocity.y = abs(velocity.y) * bounce_restitution`, ej. `0.48`) y reduce su velocidad horizontal (`horizontal_damping = 0.60`), incrementando `bounce_count`.
    - Al completar `bounce_count >= 1`, el drop habilita su bandera `is_pickup_ready = true`.
    - Al completar todos los rebotes, queda posado en `ground_y` girando sobre su eje vertical.
- **RN-03 (Imán y Recolección Automática por Proximidad)**:
  - Cuando un drop tiene `is_pickup_ready == true` y el jugador entra dentro del radio de imán (`magnet_radius = 1.75m`), si `InventoryCore.can_add_drop(drop)` es verdadero, el drop se acelera suavemente hacia la posición del jugador.
  - Al entrar dentro del radio de recolección efectiva (`pickup_radius = 0.65m`), se transfiere a `InventoryCore`, se marca como recolectado (`is_collected = true`) y emite el evento `on_loot_collected` con el texto retro (`+25 Gil`, `+1 Fire Magicite`, etc.).
- **RN-04 (Fuentes de Loot en el Test Arena: Enemigos Derrotados y Cofre de Tesoro)**:
  - **Enemigos Derrotados**: Cuando un `CombatTargetCore` mortal (`goblin_left`, `goblin_right`) es derrotado (`on_target_defeated`), `LootTableCore` genera de forma determinista entre `2` y `3` drops físicos (Guiles + Esfera de Magicite + Material/Poción) distribuidos en abanico radial.
  - **Cofre de Tesoro (`treasure_chest_center`)**: Se añade al *Test Arena* un cofre interactivo (`CombatTargetCore` o entidad golpeable con `[A]`) que al abrirse expulsa un conjunto rico de `3` drops garantizados (Esfera de Magicite + Material de Cristal + Guiles) y se reinicia/cierra automáticamente tras `6.0s` para permitir pruebas continuas.
- **RN-05 (Feedback Visual Retro: Modelos Low-Poly con Color por Tipo, Blob Shadow, Popup y HUD)**:
  - Cada drop en el suelo se visualiza con su malla distintiva estilo NDS (Esfera luminosa para *Magicite*, Moneda dorada para *Guiles*, Frasco para *Poción*, Cristal/Mineral para *Material*), su *Blob Shadow* proyectada en `ground_y`, un texto flotante al recogerse y un resumen en vivo en el HUD del *Test Arena*.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Parábola, rebote en suelo y activación de recolección
- **Dado** que se genera un drop físico en `Vector3(0.0, 0.2, 0.0)` con velocidad vertical positiva
- **Cuando** avanza la simulación física a `60 Hz`
- **Entonces** el drop sube hasta su ápice, cae hasta `ground_y = 0.0`, rebota invirtiendo su velocidad vertical con restitución `< 1.0`, activa `is_pickup_ready == true` tras el primer rebote y finalmente reposa en `ground_y = 0.0`.

### Escenario 2: Imán y recolección automática en `InventoryCore`
- **Dado** que un drop de `25 Gil` y un drop de `Fire Magicite` ya rebotaron (`is_pickup_ready == true`)
- **Cuando** el jugador se acerca a menos de `magnet_radius` (`1.75m`) y luego a `pickup_radius` (`0.65m`)
- **Entonces** ambos drops se desplazan hacia el jugador, se recolectan automáticamente, `InventoryCore.get_gil()` aumenta en `25`, `InventoryCore.get_total_magicite_count()` aumenta en `1` y se emiten los popups `+25 Gil` y `+1 Fire Magicite`.

### Escenario 3: Bolsa de Magicite llena bloquea recolección solo de Magicite
- **Dado** que la bolsa de Magicite del jugador ya alcanzó su tope (`10 / 10` esferas)
- **Cuando** el jugador pasa sobre una esfera adicional de `Thunder Magicite` y una moneda de `15 Gil`
- **Entonces** la moneda de `15 Gil` se recoge normalmente, pero la esfera de `Thunder Magicite` permanece en el suelo sin destruirse hasta que haya espacio en la bolsa.

### Escenario 4: Derrotar Goblin o abrir Cofre en el Test Arena genera drops físicos
- **Dado** que el jugador golpea con `[A]` hasta derrotar a un Goblin o golpea el Cofre de Tesoro del *Test Arena*
- **Cuando** se dispara el evento de derrota/apertura
- **Entonces** se instancian los drops físicos en el mundo con ángulos radiales separados para que no se solapen en el mismo punto.

## 4. Casos Borde y Manejo de Errores
- **Drops cerca de los bordes del Test Arena**: La posición horizontal `(x, z)` de cada drop durante el rebote se limita con `ArenaLayoutConfig.clamp_to_bounds` para que ningún ítem caiga fuera del mapa `20x20`.
- **Cantidades negativas o inválidas en `InventoryCore`**: Intentar agregar cantidades `<= 0` es ignorado de forma segura retornando `false`.
- **Límite de pila (`99`) en Materiales y Pociones**: Si un material o poción alcanza `99`, `can_add_drop` retorna `false` y el objeto no se consume del suelo.

## 5. Fuera de Alcance (Out of Scope)
- Consumo de esferas de Magicite al lanzar hechizos o *Spell Stacking* (corresponde a `specs/08-magic-target-ring-and-stacking`).
- Menú de pausa a pantalla completa o recetas de forja en tienda (corresponde a `specs/09` y `specs/11`).
