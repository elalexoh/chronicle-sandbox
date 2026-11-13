# Especificación: Sistema de Combate Cuerpo a Cuerpo y Feedback Retro (`05-melee-combat-and-feedback`)

- **ID**: `05-melee-combat-and-feedback`
- **Estado**: Completado
- **Fecha**: 2026-11-07

## 1. Objetivo y Resumen
Implementar el sistema determinista de **Combate Cuerpo a Cuerpo** de la tribu **Clavat** inspirado en *Final Fantasy Crystal Chronicles: Ring of Fates* (Nintendo DS) dentro del *Test Arena*, junto con el sistema desacoplado de *Hitbox / Hurtbox*, resolución matemática de impacto y **Feedback Retro NDS** (*hitstop*, *knockback*, parpadeo de daño y números de daño flotantes pixel-art).

El sistema se valida de extremo a extremo contra objetivos de prueba en el *Test Arena*:
- **1 Dummy de Entrenamiento Inmortal**: Para probar combos infinitos, daño acumulado y ventanas de *input buffering*.
- **2 Monstruos/Objetivos con HP Finito**: Sufren *knockback*, parpadean al recibir daño, son derrotados al llegar a `0 HP` y reaparecen tras un tiempo configurable.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Combo de 3 Golpes en Suelo con `[A]` y Micro-Impulso `FX32`)**:
  - Estando en el suelo (`is_on_floor == true`) y fuera de postura mágica `[Y]`, presionar `[A]` inicia `ATTACK_1` (tajo horizontal derecha-izquierda).
  - Si el jugador vuelve a presionar `[A]` dentro de la ventana de *input buffering* de `ATTACK_1`, encadena a `ATTACK_2` (tajo inverso izquierda-derecha); y al volver a presionar `[A]` en la ventana de `ATTACK_2`, encadena a `ATTACK_3` (*Finisher* vertical de mayor daño y *knockback*).
  - Durante los estados `ATTACK_1`, `ATTACK_2` y `ATTACK_3`, la caminata libre del D-Pad queda bloqueada y cada golpe aplica un micro-impulso frontal determinista (*step-forward* en escala `FX32`) en la dirección de orientación del Clavat. Al iniciar cada eslabón del combo, el Clavat puede reorientarse a cualquiera de las 8 direcciones de la cruceta (`45°`) si el jugador mantiene el D-Pad.
- **RN-02 (Ataque Cargado Clavat - *Spin Slash 360°* al Mantener `[A]`)**:
  - Si el jugador mantiene presionado `[A]` en el suelo más allá del umbral `charge_threshold_frames` (`24` frames a `60 Hz` = `0.40s`), el Clavat entra en estado `CHARGING`.
  - Mientras está en `CHARGING` (o una vez cargado en `CHARGE_READY`), el jugador puede desplazarse a velocidad reducida (`50%` de `move_speed`).
  - Al soltar `[A]` tras haber completado la carga (`charge_frames >= charge_ready_frames`), ejecuta `CHARGE_ATTACK` (*Spin Slash 360°*), golpeando en área circular alrededor del Clavat con multiplicador de daño elevado y *knockback* radial. Si suelta `[A]` antes de completar la carga, vuelve a `IDLE` sin disparar el giro.
- **RN-03 (Ataque Aéreo `[B] -> [A]` - *Jump Attack*)**:
  - Estando en el aire (`is_on_floor == false`), presionar `[A]` activa `JUMP_ATTACK` (corte descendente vertical).
  - Se permite como máximo `1` `JUMP_ATTACK` por salto; el estado permanece activo durante su ventana de corte o se cancela/aterriza al tocar el suelo (`is_on_floor == true`).
- **RN-04 (Resolución Desacoplada de Impacto y Anti-Multihit por Swing)**:
  - `CombatResolverCore` (`RefCounted`) calcula el impacto entre `AttackData` (tipo de ataque, daño base, multiplicador, dirección/origen, fuerza de *knockback* `FX32`, `hitstop_frames`) y un objetivo con `CombatTargetCore` (`HP`, defensa, inmortalidad, invulnerabilidad).
  - Un mismo `swing_id` no puede dañar dos veces al mismo objetivo (registro de IDs golpeados por tajo), garantizando exactamente `1` impacto por enemigo en cada corte del combo, ataque aéreo o *Spin Slash*.
- **RN-05 (Feedback Retro NDS: *Hitstop*, *Knockback*, Parpadeo y Números de Daño)**:
  - **Hitstop**: Al conectar un golpe válido, tanto el atacante como el objetivo congelan su avance de frames de animación y desplazamiento de combate durante `hitstop_frames` (`3` frames en golpes normales, `5` frames en `ATTACK_3` y `CHARGE_ATTACK`).
  - **Knockback `FX32`**: Los objetivos golpeados reciben una velocidad horizontal de retroceso en dirección del impacto (con amortiguamiento por frame) y parpadeo visual de daño durante `flash_duration_frames`.
  - **Números Flotantes Pixel-Art**: Cada impacto emite un evento con el valor entero de daño y posición 3D, renderizado con una parábola ascendente corta estilo NDS.
- **RN-06 (Objetivos del Test Arena: Dummy Inmortal y Enemigos con Respawn)**:
  - El *Test Arena* incluye `1` **Training Dummy** (`is_immortal = true`, `HP` que nunca baja de `1`, registra daño total y último golpe) y `2` **Goblin/Slime Targets** con `max_hp` finito (ej. `60 HP`), que al llegar a `0 HP` entran en estado `DEFEATED` (ocultándose/desactivando su *hurtbox*) y reaparecen con `max_hp` en su punto de origen tras `respawn_seconds` (`3.0s`).
- **RN-07 (Mapeo de Controles para `[A]`)**:
  - Se amplía `PlayerInputPort` con `is_button_a_held() -> bool` además de `is_button_a_just_pressed() -> bool`.
  - En teclado/ratón, `[A]` responde a `Z`, `K`, `Enter` y `Clic Izquierdo` (manteniendo `Espacio`/`X` para `[B]` Salto, o `J` cuando no colisione), además de Gamepad (`JOY_BUTTON_B` / Este).

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Combo completo de 3 golpes con buffering y step-forward
- **Dado** que el Clavat está en el suelo en estado `IDLE` mirando hacia `+Z`
- **Cuando** presiona `[A]`, vuelve a presionar `[A]` durante la ventana de buffer de `ATTACK_1`, y vuelve a presionar `[A]` durante la ventana de buffer de `ATTACK_2`
- **Entonces** la máquina de combate transiciona secuencialmente por `ATTACK_1 -> ATTACK_2 -> ATTACK_3` y vuelve a `IDLE` al terminar la recuperación
- **Y** cada golpe genera un `swing_id` único y aplica un impulso frontal `FX32` mientras bloquea la caminata libre.

### Escenario 2: Reorientación de 45° entre golpes del combo
- **Dado** que el Clavat ejecuta `ATTACK_1` mirando a `0°` (`+Z`)
- **Cuando** mantiene el D-Pad hacia la derecha (`+X`, `90°`) al encadenar hacia `ATTACK_2`
- **Entonces** al iniciar `ATTACK_2` su ángulo de orientación se actualiza a `90°` y el micro-impulso avanza hacia `+X`.

### Escenario 3: Ataque Cargado (Spin Slash 360°) con movimiento al 50%
- **Dado** que el Clavat está en el suelo y mantiene presionado `[A]` durante al menos `charge_ready_frames`
- **Cuando** se desplaza con el D-Pad mientras mantiene `[A]` y luego suelta `[A]`
- **Entonces** durante la carga se mueve al `50%` de su velocidad normal y al soltar `[A]` ejecuta `CHARGE_ATTACK` con radio `360°`, mayor daño y `5` frames de *hitstop*.

### Escenario 4: Ataque Aéreo (`[B] -> [A]`)
- **Dado** que el Clavat saltó con `[B]` y se encuentra en el aire (`is_on_floor == false`)
- **Cuando** presiona `[A]`
- **Entonces** entra en `JUMP_ATTACK`, activa su *hitbox* aérea descendente y no permite iniciar otro `JUMP_ATTACK` hasta volver a tocar el suelo.

### Escenario 5: Impacto contra Dummy Inmortal vs Enemigo Mortal con Respawn
- **Dado** que el *Test Arena* tiene 1 Dummy inmortal y 2 objetivos mortales con `60 HP`
- **Cuando** el Clavat los golpea con `ATTACK_1` (`15` de daño), `ATTACK_2` (`18` de daño) y `ATTACK_3` (`30` de daño)
- **Entonces** cada objetivo recibe exactamente 1 impacto por `swing_id`, sufre *hitstop*, *knockback* y emite números de daño (`15`, `18`, `30`)
- **Y** el Dummy inmortal conserva vida activa mientras que el objetivo mortal queda `DEFEATED` al acumular `63 >= 60` de daño y reaparece tras `3.0s`.

## 4. Casos Borde y Manejo de Errores
- **Presionar `[A]` mientras se mantiene `[Y]` (*Target Ring Stance*)**: La postura mágica `[Y]` tiene prioridad; no debe iniciar ataques de espada si `[Y]` está retenido.
- **Aterrizar a mitad de `JUMP_ATTACK`**: El estado `JUMP_ATTACK` finaliza limpiamente al tocar suelo (o tras una breve recuperación de aterrizaje de pocos frames) permitiendo volver a caminar o atacar.
- **Golpear múltiples enemigos en un mismo tajo**: El *hitstop* del jugador no debe multiplicarse por el número de enemigos alcanzados en el mismo frame (se asigna el `hitstop_frames` del golpe sin sumarse recursivamente).
- **Objetivos en estado `DEFEATED`**: Ignoran cualquier *hitbox* hasta que su temporizador de *respawn* finalice.

## 5. Fuera de Alcance (Out of Scope)
- Drops físicos en el suelo (*Magicite*, pociones, monedas) al derrotar enemigos (corresponde a `specs/06-loot-drops-and-inventory-core`).
- Magia y *Spell Stacking* con el *Target Ring* (corresponde a `specs/08-magic-target-ring-and-stacking`).
- IA ofensiva compleja de enemigos (corresponde a `specs/10-party-ai-and-enemies`).
