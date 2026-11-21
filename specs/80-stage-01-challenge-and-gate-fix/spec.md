# Especificación: Corrección de Comportamiento de Puerta y Reto en Stage 1

- **ID**: `80-stage-01-challenge-and-gate-fix`
- **Estado**: Completado
- **Fecha**: 2026-11-16

## 1. Objetivo y Resumen
Corregir el bug crítico en la Mazmorra Tutorial donde la Puerta Norte del Stage 1 se abría únicamente al pararse en el centro de la sala y se cerraba de inmediato al saltar o al salir de esa zona. 
La causa raíz identificada es doble:
1. `DungeonPuzzleCore` se instanciaba en `GodotCombatArenaAdapter` con `has_switch_element = true` por defecto en la posición `(0, 0, 0)`, activando un interruptor de peso invisible en escenarios que no poseen interruptor (`has_weight_switch == false`). Al saltar o moverse, el interruptor se liberaba y la puerta se cerraba.
2. `TutorialLevel._step_tutorial_stage_progression()` no sincronizaba el estado de apertura de la puerta (`is_north_gate_open()`) hacia `GodotCombatArenaAdapter` ni `ArenaLayoutConfig` en tiempo real tras cumplirse el reto del Stage actual, solo lo hacía al cambiar de sala.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Aislamiento de Puzzles por Stage)**: `DungeonPuzzleCore` debe instanciarse respetando estrictamente `layout_config.has_weight_switch()` y `layout_config.has_crystal_pedestal()`. Si un Stage no tiene interruptor de peso configurado, `_has_switch` debe ser `false`, evitando disparadores fantasma en `(0, 0, 0)` o cualquier otra coordenada.
- **RN-02 (Apertura Permanente al Completar Reto)**: Cuando el jugador cumple el reto del Stage 1 (moverse y saltar), `StageChallengeEvaluatorCore` marca el reto como completado (`_is_completed = true`) y `TutorialStageDirectorCore.is_north_gate_open()` devuelve `true`. Esta apertura debe ser permanente: la puerta NO debe cerrarse al moverse, saltar o caminar por el escenario.
- **RN-03 (Sincronización Reactiva de Puerta en Tiempo Real)**: `TutorialLevel._step_tutorial_stage_progression()` debe notificar inmediatamente a `GodotCombatArenaAdapter.set_tutorial_stage_state()` y a `ArenaLayoutConfig.set_north_gate_open()` en cuanto `is_north_gate_open()` sea verdadero, retirando el colisionador físico y abriendo las rejas visuales de forma persistente.
- **RN-04 (Reto de Salto Libre en Toda la Arena 4x4)**: El reto de Stage 1 debe satisfacerse al registrar un salto en cualquier posición dentro del suelo caminable de la arena, sin requerir coordenadas restrictivas arbitrarias ni permitir que una zona pasiva sin salto complete el reto erróneamente.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Sin interruptor fantasma en Stage 1
- **Dado** el jugador iniciando en el Stage 1 (`(0, 0, 1.2)` o `(0, 0, 0)`).
- **Cuando** camina por el centro de la sala sin saltar.
- **Entonces** la Puerta Norte debe permanecer cerrada (`is_north_gate_open() == false`).

### Escenario 2: Salto abre la puerta permanentemente
- **Dado** el jugador en Stage 1 con la puerta cerrada.
- **Cuando** el jugador salta (`is_on_floor == false` o `player_pos.y >= 0.15`).
- **Entonces** el reto se completa inmediatamente.
- **Y** la Puerta Norte se abre de forma permanente (las rejas bajan y el colisionador se desactiva).
- **Y** si el jugador vuelve a saltar o camina por cualquier rincón de la arena, la puerta permanece abierta.

### Escenario 3: Transición al Stage 2 al cruzar la puerta
- **Dado** la Puerta Norte abierta en Stage 1 tras saltar.
- **Cuando** el jugador camina hacia el vano norte (`z <= -1.55`).
- **Entonces** cruza sin colisión bloqueante y se dispara la transición al Stage 2.

## 4. Casos Borde y Manejo de Errores
- **CB-01**: En stages posteriores (ej. Stage 4) que sí cuentan con interruptor de peso y pedestal de cristal, `has_weight_switch` y `has_crystal_pedestal` deben ser `true`, preservando la mecánica de puzzles intacta.
- **CB-02**: Al volver desde el Stage 2 al Stage 1 por la puerta sur, el Stage 1 debe recordar que ya fue completado y mantener la puerta norte abierta.

## 5. Fuera de Alcance (Out of Scope)
- Modificación de las mecánicas de combate o inventario.
