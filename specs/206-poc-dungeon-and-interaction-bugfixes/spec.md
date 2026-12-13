# Especificación: Revisión de Bugs de Gameplay, Puzzles, Animación y Pantalla Final (PoC)

- **ID**: `206-poc-dungeon-and-interaction-bugfixes`
- **Estado**: Aprobado
- **Fecha**: 2026-12-13

## 1. Objetivo y Resumen
Resolver un lote de 10 bugs reportados por jugadores durante las pruebas del Vertical Slice (`poc_dungeon` y mecánicas compartidas):
- Animación dedicada y bloqueo de acciones al cargar objetos (`Lift & Carry`).
- Comportamiento del Target Ring sobre objetos interactuables y altura mínima del muro de zarzas (`2u`).
- Prioridad de interacción sin disparo de ataque/magia en cajas empujables y recargadores elementales.
- Física y reglas de apilamiento de cajas (pesadas y apilables), glitch de salto a `2u` y rechazo en pedestal de cristal.
- Pantalla final en modo Prod/Demo (sin botón de cerrar pantalla, solo botón de salir del juego, sin celda/cristal de TP al Hub) con toggle Prod/Dev fácil de ajustar desde el Editor.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Animación dedicada al caminar cargando caja):** Cuando Durazno sostiene una caja apilable y se desplaza, debe reproducirse una animación dedicada creada en Blender (`durazno_animations.blend` → `durazno_combo_v2.glb`) que mantenga el gesto de las manos levantadas sosteniendo la caja durante todo el movimiento.
- **RN-02 (Bloqueo de combate y magia al cargar caja):** Mientras Durazno tiene un objeto levantado (`Lift & Carry`), quedan bloqueados tanto el lanzamiento de hechizos (Target Ring / cast) como el ataque melee.
- **RN-03 (Snap del Target Ring configurable por objeto interactuable):** Los objetos interactuables exponen una configuración por objeto que determina si el Target Ring puede proyectarse/subir a su parte superior. En el muro de zarzas (y por defecto donde se desactive), el Target Ring no debe subir a la parte superior cuando se acerca por debajo/encima, manteniéndose a ras del suelo o superficie transitable, mientras paredes y pisos elevados mantienen su comportamiento actual.
- **RN-04 (Proximidad a caja empujable no bloquea magia):** Estar en proximidad de una caja empujable no debe bloquear el casteo de magia ni los ataques. Las acciones de combate/magia solo se bloquean cuando el jugador ha iniciado la interacción explícita con la caja (pulsando `E` / `JOY_BUTTON_Y` y encontrándose en el estado trabado de empujar/halar).
- **RN-05 (Altura mínima de muro de zarzas = 2u):** El muro de zarzas debe tener una altura mínima de `2.0u` (tanto física como visualmente) para impedir que el jugador lo cruce de un salto.
- **RN-06 (Recargador de elementos con botón B sin ataque ni magia):** El recargador de elementos mantiene su activación mediante el botón de ataque (`B` en mando / `J` / `Clic Izquierdo`). Mientras el jugador está en rango de interacción con el recargador, la magia y el ataque melee se desactivan para que pulsar `B` ejecute únicamente la interacción con el recargador sin disparar animación ni hitbox de ataque.
- **RN-07 (Bloqueo de caja empujable inferior al estar apilada):** Si una caja empujable/pesada tiene otra caja empujable/pesada apilada encima, no se debe permitir mover ni halar/empujar la caja inferior hasta que se separen moviendo primero la caja superior.
- **RN-08 (Corrección de glitch de colisión/animación en salto ~2u sobre apilamiento):** Al apilar un bloque apilable sobre un bloque pesado (`~2u` de altura total) e intentar saltar cerca o encima, no debe producirse glitch en la animación de Durazno ni micro-colisión anómala.
- **RN-09 (Rechazo de bloque apilable en pedestal de cristal):** Al intentar soltar o colocar un bloque apilable sobre un pedestal de cristal, el pedestal debe rechazar el *snap* y hacer que el bloque rebote/caiga fuera del pedestal, sin quedarse encima ni activarlo.
- **RN-10 (Pantalla final Prod/Demo y selector Prod/Dev en Editor):** En modo Prod/Demo, la pantalla final no se puede cerrar ni descartar, muestra únicamente el botón de cerrar el juego y oculta la celda con el cristal de teletransporte hacia el Hub. Además, debe existir un control fácil de ajustar en el Editor (sin exportar) para activar/desactivar el modo Prod/Demo y probar todo el flujo hasta la pantalla final desde `dev`.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Caminar cargando caja con animación dedicada y bloqueo de acciones
- **Dado** que Durazno ha levantado una caja apilable
- **Cuando** el jugador se mueve en cualquier dirección e intenta atacar o lanzar magia
- **Entonces** se reproduce la animación dedicada de caminar cargando (manos arriba) y tanto la magia como el ataque melee permanecen bloqueados.

### Escenario 2: Target Ring en zarzas y altura mínima de muro de zarzas
- **Dado** un muro de zarzas con altura mínima de `2u` y el snap superior del Target Ring desactivado
- **Cuando** el jugador acerca el Target Ring al muro de zarzas o intenta saltarlo
- **Entonces** el Target Ring no sube a la parte superior de la zarza y el salto del jugador no logra superar los `2u` del muro.

### Escenario 3: Proximidad vs agarre en caja empujable
- **Dado** que Durazno está junto a una caja empujable sin haber pulsado `E` / `JOY_BUTTON_Y`
- **Cuando** el jugador mantiene el botón de magia
- **Entonces** el Target Ring y el hechizo funcionan con normalidad; solo se bloquean tras pulsar `E` / `JOY_BUTTON_Y` para trabarse con la caja.

### Escenario 4: Recargador de elementos con botón B
- **Dado** que Durazno está dentro del rango de interacción de un recargador de elementos
- **Cuando** el jugador pulsa `B` (`J` / `Clic Izquierdo`) o intenta lanzar magia
- **Entonces** se activa la recarga del recargador sin reproducir la animación de ataque ni habilitar magia.

### Escenario 5: Apilamiento de cajas pesadas y salto sobre apilamiento ~2u
- **Dado** dos cajas empujables apiladas una sobre otra
- **Cuando** el jugador intenta interactuar/mover la caja inferior
- **Entonces** la caja inferior permanece bloqueada hasta mover la caja superior primero.
- **Y** cuando un bloque apilable está sobre uno pesado y Durazno salta junto a ellos, la colisión y animación de salto se ejecutan limpiamente sin glitches.

### Escenario 6: Rechazo de bloque apilable en pedestal de cristal
- **Dado** que Durazno lleva un bloque apilable y lo suelta sobre o muy cerca del pedestal de cristal
- **Cuando** el bloque entra en el área del pedestal
- **Entonces** el pedestal rechaza el *snap* y el bloque rebota cayendo fuera del pedestal.

### Escenario 7: Pantalla final en modo Prod desde el Editor
- **Dado** que el desarrollador activa el modo Prod/Demo desde el Inspector en el Editor y completa los stages hasta la pantalla final
- **Cuando** aparece la pantalla final
- **Entonces** la celda con el cristal de TP hacia el Hub no es visible, la pantalla final no se puede cerrar y solo queda disponible el botón de cerrar el juego.

## 4. Casos Borde y Manejo de Errores
- Si el jugador sale del rango del recargador elemental, la magia y el ataque melee se restauran inmediatamente.
- Si una caja empujable superior cae o es empujada fuera de la inferior, la inferior vuelve a ser movible en cuanto deja de detectar peso encima.
- Si el bloque apilable rebota fuera del pedestal hacia una pared o borde, su resolución AABB/colisión no debe incrustarlo en geometría sólida.
- En modo `dev` (sin toggle Prod activo), la celda de TP al Hub y las opciones de desarrollo siguen funcionando con normalidad.

## 5. Fuera de Alcance (Out of Scope)
- Rediseño visual completo de otros niveles fuera de los elementos afectados en `poc_dungeon` / prefabs compartidos.
- Cambios en la tabla canónica de controles fuera de la supresión contextual de ataque/magia en el recargador.
