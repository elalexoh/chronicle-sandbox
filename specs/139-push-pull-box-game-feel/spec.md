# Especificación: Rediseño de Mecánica y Game Feel de Cajas Empujables (Push & Pull)

- **ID**: `139-push-pull-box-game-feel`
- **Estado**: Completado
- **Fecha**: 2026-12-02

## 1. Objetivo y Resumen
Rediseñar por completo el mecanismo de mover cajas para reemplazar el empuje pasivo en 8 direcciones (que resulta resbaladizo, propenso a toques accidentales y desincronizado respecto al jugador) por un sistema táctil, predecible y con *Game Feel* de Action-RPG clásico:
- **Activación híbrida**: empuje por contacto tras un umbral breve (`~0.18s`) y agarre explícito con `[X]` para **empujar y jalar (*pull*)**.
- **Restricción cardinal**: desplazamiento en **4 ejes cardinales** (N/S/E/O según la cara de contacto).
- **Acople 1:1**: movimiento continuo libre donde jugador y caja avanzan/retroceden sincronizados sin rebotes contra el collider.
- **Anti-softlock**: capacidad de jalar + mecanismo de reset rápido de cajas por sala/interruptor.
- **Arquitectura agnóstica a la escena**: desacoplado de `GodotCombatArenaAdapter` para funcionar de forma idéntica en cualquier nivel o mazmorra.
- **Juice y feedback**: postura/animación de empuje y jale, partículas de polvo al deslizar, micro-feedback al topar con muros y *snap* magnético suave sobre `WeightSwitchMarker`.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Detección de Cara Cardinal)**: El contacto con una `PushableBoxCore` determina la cara cardinal dominante (Norte, Sur, Este u Oeste) en función de la posición relativa jugador-caja. El movimiento de la caja queda bloqueado a ese eje ortogonal (`±X` o `±Z`).
- **RN-02 (Umbral de Empuje por Contacto)**: Al caminar contra una cara de la caja sin presionar `[X]`, se acumula un temporizador de compromiso (`push_engage_delay_sec`, por defecto `0.18s`). Solo al superarlo la caja comienza a desplazarse. Si el jugador se separa o deja de apuntar hacia la cara, el temporizador se reinicia.
- **RN-03 (Agarre Explícito `[X]` — Push & Pull)**: Al mantener `[X]` frente a una cara válida dentro del rango de agarre, el jugador entra en estado `GRAB_BOX` de forma inmediata (sin esperar el umbral de contacto) y puede tanto **empujar** hacia la caja como **jalar (*pull*)** retrocediendo en el eje opuesto. Al soltar `[X]`, se libera la caja.
- **RN-04 (Prioridad `[X]` Lift vs. Grab)**: Si el jugador está frente a una caja interactuable en el suelo (que no es levantable), `[X]` prioriza el agarre de la caja; los objetos levantables (`CarryableEntityCore`) conservan su flujo de *Lift & Carry* cuando no hay conflicto o según proximidad más cercana.
- **RN-05 (Acople de Velocidad 1:1 y Alineación Suave)**: Mientras el jugador está en estado `PUSH_BOX` o `PULL_BOX`, su velocidad y desplazamiento efectivo en el eje activo se acoplan **1:1** al desplazamiento válido de la caja (`push_speed_fx32`), evitando que el personaje choque/rebote contra el `StaticBody3D` de la caja o se deslice lateralmente por las esquinas. Se aplica una ligera asistencia de centrado lateral hacia el eje de la cara.
- **RN-06 (Colisiones de Muros, Cajas y Límites)**: Tanto al empujar como al jalar, el core verifica colisiones contra geometría/muros (`ArenaLayoutConfig` / `StageBox` / colisiones físicas del nivel) y otras `PushableBoxCore`. Al jalar, también verifica que el jugador tenga espacio libre detrás para retroceder.
- **RN-07 (Snap Magnético sobre `WeightSwitchMarker`)**: Cuando una caja libre entra en el radio de atracción de un `WeightSwitchMarker` (`switch_snap_radius`), al soltar o desacelerar sobre él se aplica un *snap* suave hacia el centro del interruptor, activando feedback visual/sonoro de encaje ("clack" + cambio de estado/iluminación).
- **RN-08 (Prevención de Softlock — Reset de Sala)**: Cada sala o conjunto de cajas soporta un `reset_to_spawn()` invocable por un interruptor/botón de reinicio de sala o al reiniciar la estancia, devolviendo las cajas a su posición inicial con feedback visual.
- **RN-09 (Arquitectura Agnóstica a la Escena)**: La lógica de interacción jugador-caja y sincronización de cajas vive en el ciclo universal (`GodotLevelGameplayBootstrap` / `GodotPlayerController` + `PushBoxInteractionCore` / `PushableBoxCore`), sin depender de `GodotCombatArenaAdapter`.
- **RN-10 (Game Feel y Feedback Visual)**:
  - `CharacterVisualCore` incorpora estados de postura/animación para empuje (`PUSH`) y jale (`PULL`).
  - `GodotPushableBox` emite partículas de polvo en la base mientras la caja se desplaza activamente.
  - Al chocar la caja contra un muro u otra caja sin poder avanzar, se dispara un micro-feedback (pequeño impulso/shake visual o señal de impacto bloqueado).

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Rozar una caja no la mueve accidentalmente
- **Dado** que el jugador camina junto a una caja o la roza durante `< 0.18s`
- **Cuando** pasa de largo o cambia de dirección antes de cumplir el umbral
- **Entonces** la caja permanece inmóvil en su posición original y el jugador no entra en estado de empuje.

### Escenario 2: Empuje por contacto tras umbral en eje cardinal
- **Dado** que el jugador camina de frente contra la cara Sur de una caja durante `>= 0.18s`
- **Cuando** mantiene la dirección hacia el Norte (incluso con ligera desviación diagonal)
- **Entonces** el jugador adopta postura `PUSH` y ambos se desplazan acoplados 1:1 estrictamente hacia el Norte (`-Z`) a `push_speed_fx32`, generando polvo en la base.

### Escenario 3: Agarre explícito con `[X]` y Jale (*Pull*)
- **Dado** que el jugador está frente a una caja empujada contra una esquina o muro
- **Cuando** mantiene presionado `[X]` y mueve el stick/cruceta alejándose de la caja en el eje opuesto
- **Entonces** el jugador adopta postura `PULL`, agarra la caja y la arrastra consigo hacia atrás 1:1 mientras haya espacio libre detrás del jugador.

### Escenario 4: Bloqueo contra muro y micro-feedback
- **Dado** que el jugador empuja una caja contra un muro sólido u otra caja
- **Cuando** la caja alcanza el límite de colisión y no puede avanzar más
- **Entonces** la caja y el jugador se detienen sin atravesar ni rebotar, y se emite una señal de bloqueo/tope para feedback visual/sonoro.

### Escenario 5: Snap magnético sobre `WeightSwitchMarker`
- **Dado** que una caja es empujada o jalada dentro del radio de captura de un `WeightSwitchMarker`
- **Cuando** la caja se acerca al centro del interruptor
- **Entonces** la caja se alinea suavemente al centro del marcador, activa el interruptor de peso y dispara el feedback visual/sonoro de encaje.

### Escenario 6: Reset rápido de cajas en sala
- **Dado** que una o más cajas han sido movidas de su posición inicial
- **Cuando** se activa el reset de cajas de la sala (botón/interruptor de reinicio)
- **Entonces** todas las cajas de la sala regresan a su `_spawn_position` y los interruptores de peso se reevalúan.

## 4. Casos Borde y Manejo de Errores
- **Jugador saltando o atacando**: No se puede iniciar empuje ni agarre `[X]` mientras el jugador esté en el aire (`!is_on_floor()`), ejecutando un ataque melee o canalizando magia (`[Y]`).
- **Espacio insuficiente al jalar**: Si detrás del jugador hay un muro u otra caja a menor distancia que el radio del jugador, el *pull* se bloquea limpiamente sin comprimir al jugador dentro del muro.
- **Cambio de líder en Party Dual**: Si el jugador cambia de personaje activo (`[L]`/`[R]`) mientras agarra o empuja una caja, el estado de agarre/empuje se libera limpiamente.
- **Múltiples cajas adyacentes**: Si el jugador está entre dos cajas, se selecciona la caja cuya cara tenga mayor alineación frontal con el jugador.

## 5. Fuera de Alcance (Out of Scope)
- Empuje en cadena de múltiples cajas simultáneas (empujar una caja que a su vez empuja otra).
- Cajas con física de caída libre por abismos o flotación en agua/lava.
- Cajas destructibles o levantables sobre la cabeza (eso pertenece a `CarryableEntityCore`).
