# Especificación: Sistema de Magia con `[Y]` (*Target Ring*), Fijación con `[L]` (*Ring Lock*) y Combinación de Hechizos (*Spell Stacking*) (`08-magic-target-ring-and-stacking`)

- **ID**: `08-magic-target-ring-and-stacking`
- **Estado**: Completado
- **Fecha**: 2026-11-07

## 1. Objetivo y Resumen
Implementar el sistema clásico de **Magia con Anillo de Apuntado (*Target Ring*), Fijación de Anillos (*Ring Lock*) y Fusión de Hechizos (*Spell Stacking*)** de *Final Fantasy Crystal Chronicles: Ring of Fates* (Nintendo DS) a `60 Hz` / `FX32`.

El jugador puede seleccionar su esfera activa de *Magicite* con **`[R]` (`E`)**, mantener **`[Y]` (`Shift` / `U`)** para entrar en postura de canalización proyectando el *Target Ring* frente a él y desplazarlo en 8 direcciones con `WASD` (dentro de un radio máximo de `5.5m`). Mientras mantiene `[Y]`, puede presionar **`[L]` (`Q` / `Tab`)** para anclar el anillo en el suelo (*Ring Lock*, consumiendo `1` esfera de *Magicite*), sacar un segundo o tercer anillo y superponerlos para disparar hechizos compuestos (**`Fira`**, **`Blizzara`**, **`Thundaga`**, **`Cura`**, **`Gravity`**, **`Holy`**) al soltar `[Y]`, además de activar un **Cristal Elemental de Puzzle** en la Plaza Central del *Test Arena*.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Selección de Magicite con `[R]` y Recarga en Estación de Magia)**:
  - Presionar `[R]` (`is_button_r_just_pressed()`, tecla `E` / Bumper `RB`) cicla entre los 5 tipos de *Magicite* (`Fire -> Blizzard -> Thunder -> Cure -> Clear -> Fire`).
  - En el *Test Arena*, acercarse al **Altar/Cristal de Magia** en la Plaza Central (`(0.0, 0.0, 0.0)`) recarga gratuitamente hasta `2` esferas de cada elemento si el jugador tiene `0`, para facilitar las pruebas continuas sin quedarse sin munición mágica.
- **RN-02 (Proyección y Movimiento del *Target Ring* al mantener `[Y]`)**:
  - Al mantener `[Y]` (`is_button_y_held()`, `Shift` / `U`) cuando el Clavat está en suelo, fuera de ataque de espada y sin cargar barriles:
    - Si tiene al menos `1` esfera de la *Magicite* seleccionada en `InventoryCore`, proyecta un *Target Ring* activo frente al Clavat (`1.6m` en su dirección `facing_rad`).
    - Mientras `[Y]` sigue presionado, el Clavat permanece inmóvil en postura `CASTING_STANCE` y el `D-Pad` (`WASD`) desplaza el *Target Ring* en 8 direcciones a velocidad `FX32` (`ring_move_speed_fx32 = 410`, `~6.0 m/s`), restringido a una distancia máxima de `max_ring_distance = 5.5m` respecto al lanzador y respetando los muros de la arena.
- **RN-03 (Fijación de Anillos con `[L]` - *Ring Lock* para *Spell Stacking* en Solitario)**:
  - Mientras mantiene `[Y]` con un *Target Ring* activo, si el jugador presiona `[L]` (`is_button_l_just_pressed()`, tecla `Q` / `Tab`):
    - Si aún no alcanzó el tope de anillos fijados (`max_locked_rings = 2`), el anillo actual queda anclado en esa coordenada (`LockedRing`), descontando inmediatamente `1` esfera de esa *Magicite* en `InventoryCore`.
    - Si al jugador le quedan más esferas en `InventoryCore` (del mismo elemento o tras cambiar con `[R]`), se genera automáticamente un nuevo *Target Ring* activo para poder superponerlo sobre el anillo fijado.
- **RN-04 (Tabla de Fusión de Hechizos - *Spell Stacking* al soltar `[Y]`)**:
  - Al soltar `[Y]`:
    - El *Target Ring* activo consume `1` esfera de su *Magicite* en `InventoryCore`.
    - Se evalúan todos los anillos fijados (`LockedRings`) cuyos centros estén a distancia `<= stack_snap_radius` (`1.35m`) del anillo activo:
      - **Hechizo Simple (1 anillo)**:
        - `1x Fire` -> **`Fire`** (`28` DMG, radio `1.65m`, elemento `FIRE`).
        - `1x Blizzard` -> **`Blizzard`** (`28` DMG, radio `1.65m`, elemento `BLIZZARD`).
        - `1x Thunder` -> **`Thunder`** (`30` DMG, radio `1.65m`, elemento `THUNDER`).
        - `1x Cure` -> **`Cure`** (`+35 HP` / pulso curativo verde, radio `1.85m`, elemento `CURE`).
        - `1x Clear` -> **`Clear`** (`+20 HP` y limpia estados, radio `1.85m`, elemento `CLEAR`).
      - **Hechizos Potenciados del Mismo Elemento (2 o 3 anillos iguales)**:
        - `2x Fire` -> **`Fira`** (`58` DMG, radio `2.45m`, golpe pesado). `3x Fire` -> **`Firaga`** (`95` DMG, radio `3.10m`, golpe pesado).
        - `2x Blizzard` -> **`Blizzara`** (`58` DMG, radio `2.45m`, golpe pesado). `3x Blizzard` -> **`Blizzaga`** (`95` DMG, radio `3.10m`, golpe pesado).
        - `2x Thunder` -> **`Thundara`** (`62` DMG, radio `2.45m`, golpe pesado). `3x Thunder` -> **`Thundaga`** (`98` DMG, radio `3.10m`, golpe pesado).
        - `2x Cure` -> **`Cura`** (`+75 HP`, radio `2.60m`). `3x Cure` -> **`Curaga`** (`+120 HP`, radio `3.20m`).
      - **Hechizos Compuestos Mixtos (*Ring Fusion*)**:
        - `Fire + Blizzard` (o `Fire + Thunder`) -> **`Gravity`** (`72` DMG + daño porcentual/pesado, radio `2.75m`, elemento `GRAVITY`).
        - `Fire + Cure` (o `Blizzard + Cure` / `Thunder + Cure`) -> **`Holy`** (`85` DMG sagrado, radio `2.85m`, elemento `HOLY`).
    - Los anillos fijados que participaron en la fusión (y cualesquiera restantes) se consumen/liberan tras el lanzamiento.
- **RN-05 (Impacto contra Enemigos y Cristal Elemental de Puzzle)**:
  - Si el hechizo ejecutado es ofensivo (`damage > 0`), golpea a todos los `CombatTargetCore` vivos dentro de su `effect_radius`, aplicando el daño, *knockback* radial desde el centro del anillo, *hitstop* y número de daño flotante a través de `CombatFeedbackPort`.
  - Si el hechizo impacta sobre el **Cristal Elemental de Puzzle (`ElementalCrystalSwitch`)** en la Plaza Central, éste absorbe la energía elemental cambiando al color/estado del último hechizo recibido (`FIRE`, `BLIZZARD`, `THUNDER`, `HOLY`, `GRAVITY`).

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Proyectar *Target Ring* con `[Y]`, moverlo con el D-Pad y lanzar `Fire`
- **Dado** que el Clavat tiene `2` esferas de `Fire Magicite` en su inventario
- **Cuando** mantiene `[Y]`, mueve la cruceta hacia adelante (+Z) y luego suelta `[Y]`
- **Entonces** el *Target Ring* se desplaza hacia adelante sin superar `5.5m`, al soltar `[Y]` consume `1` esfera de `Fire` (quedando `1`), e impacta a los enemigos dentro de `1.65m` con `28` de daño.

### Escenario 2: Fijar un anillo con `[L]` (*Ring Lock*) y apilar `Fira` (`2x Fire`)
- **Dado** que el Clavat tiene `2` esferas de `Fire Magicite` y mantiene `[Y]`
- **Cuando** presiona `[L]` para fijar el primer anillo `Fire` y luego suelta `[Y]` con el segundo anillo superpuesto
- **Entonces** se consumen las `2` esferas de `Fire` y se ejecuta **`Fira`** con `58` de daño y radio `2.45m`.

### Escenario 3: Fusión mixta `Fire + Cure` genera `Holy`
- **Dado** que el Clavat tiene `1` esfera de `Fire` y `1` esfera de `Cure`
- **Cuando** mantiene `[Y]`, fija el anillo de `Fire` con `[L]`, cambia a `Cure` con `[R]` y suelta `[Y]` sobre el anillo fijado
- **Entonces** ambos anillos se fusionan en el hechizo compuesto **`Holy`** (`85` DMG, radio `2.85m`).

### Escenario 4: Ciclar con `[R]` e intentar canalizar sin *Magicite*
- **Dado** que el inventario tiene `0` esferas del elemento seleccionado
- **Cuando** el jugador mantiene `[Y]`
- **Entonces** no se proyecta ningún anillo ni se consume munición hasta cambiar con `[R]` a un elemento con esferas disponibles o recargar en el Altar Central.

## 4. Casos Borde y Manejo de Errores
- **Alejar el *Target Ring* más allá de `5.5m` o contra una pared**: La posición del anillo se restringe tanto al radio máximo desde el lanzador (`5.5m`) como a `ArenaLayoutConfig.resolve_wall_collisions`.
- **Anillos fijados separados (`distancia > stack_snap_radius`)**: Si el jugador fija un anillo lejos y lanza el segundo en otro punto distinto, se dispara el hechizo simple en la posición del anillo activo y los anillos fijados se limpian de forma segura.

## 5. Fuera de Alcance (Out of Scope)
- Sincronización multijugador o con compañeros IA para *Spell Stacking* cooperativo (corresponde a `specs/10-party-ai-and-enemies`).
