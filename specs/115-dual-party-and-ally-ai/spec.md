# Especificación: Party Dual (Durazno + El Cruzado), Cambio de Líder y Aliado IA

- **ID**: `115-dual-party-and-ally-ai`
- **Estado**: Aprobado
- **Fecha**: 2026-11-21

## 1. Objetivo y Resumen
Implementar el sistema de **Party Dual** del PoC con **Durazno** y **El Cruzado** presentes simultáneamente en escena: el jugador controla al líder activo y puede **alternar entre ambos en tiempo real** (`D-Pad Izq/Der` o `Tab`), pasando el personaje anterior a **Aliado IA** (seguir al líder y combatir enemigos cercanos en melee) y con transición suave de cámara hacia el nuevo líder.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Dos Personajes Simultáneos en Escena)**:
  - Toda escena jugable (`Main`, `Tutorial`, `Bosque`, `Hub`, `Hub Town Prototype`) cuenta con **Durazno** (líder inicial) y **El Cruzado** (modelo provisional de Durazno con tinte azul acero) vinculados a sus fichas en `PartyRosterCore`.
- **RN-02 (Cambio de Líder en Tiempo Real y Resolución `C-01`)**:
  - Pulsar `D-Pad Izquierda / Derecha` (mando) o `Tab` (teclado) alterna el líder activo entre **Durazno** y **El Cruzado**.
  - Los atajos D-Pad de cámara dejan de dispararse con D-Pad directo (quedan accesibles desde el Menú `Opciones` o con modificador) para evitar conflictos.
  - Al cambiar de líder, el personaje saliente pasa inmediatamente a modo **Aliado IA** en su posición actual y la cámara transiciona suavemente hacia el nuevo líder.
- **RN-03 (Aliado IA Base: Seguimiento + Combate Melee)**:
  - Cuando no es controlado por el jugador, el compañero:
    - Sigue al líder manteniendo una distancia de formación (`1.8 m` a `3.0 m`); si queda muy lejos (`> 10.0 m`), se reposiciona cerca del líder.
    - Si hay un enemigo vivo dentro del radio de detección (`5.5 m`) y el líder está cerca (`< 7.0 m`), se acerca y ejecuta ataques cuerpo a cuerpo contra él.
- **RN-04 (Caída a 0 HP y Auto-Swap)**:
  - Si el líder activo llega a `0 HP` y el compañero sigue vivo (`HP > 0`), el control **salta automáticamente** al compañero vivo y la cámara lo sigue.
  - Solo se considera derrota total del grupo (`is_party_wiped()`) cuando **ambos** personajes están en `0 HP`.
  - No se puede cambiar manualmente hacia un compañero caído (`HP <= 0`).

## 3. Escenarios y Criterios de Aceptación (BDD)

### Escenario 1: Cambio de Líder en Tiempo Real
- **Dado** `Durazno` como líder activo y `El Cruzado` vivo como Aliado IA
- **Cuando** el jugador pulsa `D-Pad Derecha` o `Tab`
- **Entonces** `El Cruzado` pasa a ser el líder controlado por el jugador, `Durazno` pasa a modo Aliado IA en su posición actual y la cámara apunta a `El Cruzado`.

### Escenario 2: Seguimiento y Combate Melee del Aliado IA
- **Dado** `El Cruzado` en modo Aliado IA
- **Cuando** el líder se aleja o hay un enemigo vivo dentro de `5.5 m`
- **Entonces** `El Cruzado` se desplaza hacia la formación o ataca en melee al enemigo cercano.

### Escenario 3: Auto-Swap al Caer el Líder
- **Dado** `Durazno` como líder activo con `10 HP` y `El Cruzado` vivo
- **Cuando** `Durazno` recibe daño letal y cae a `0 HP`
- **Entonces** el control pasa automáticamente a `El Cruzado` sin derrota del grupo; si `El Cruzado` también cae a `0 HP`, `is_party_wiped()` retorna `true`.

## 4. Casos Borde y Manejo de Errores
- **Compañero caído**: Intentar cambiar al compañero con `0 HP` se ignora sin cambiar el líder.
- **Sin enemigos cercanos**: El Aliado IA permanece en `FOLLOW` sin atacar al aire.

## 5. Fuera de Alcance (Out of Scope)
- *Spell Stacking* cooperativo del Aliado IA (queda para una iteración posterior sobre `AllyAICore`).
- Órdenes tácticas de formación o revivir con pociones desde el menú (por ahora el PoC cubre el auto-swap y combate melee).
