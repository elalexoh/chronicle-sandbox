# Especificación: Movimiento 3D y Cámara con Setup 1:1 de FFCC: Ring of Fates (NDS)

- **ID**: `03-player-movement-and-camera`
- **Estado**: Completado
- **Fecha**: 2026-10-25

## 1. Objetivo y Resumen
Implementar el sistema de locomoción 3D del jugador y la cámara seguidora replicando el **setup 1:1 de *Final Fantasy Crystal Chronicles: Ring of Fates* (Nintendo DS)**:
1. **Cruceta Digital de 8 Direcciones (D-Pad)**: Cuantización discreta en múltiplos exactos de `45°` (`0x2000` en formato `fx16` de NitroSDK), sin velocidades analógicas intermedias.
2. **Mapeo de Botones NDS (`A`, `B`, `X`, `Y`, `L`, `R`)**: Salto asignado al botón **`B`**, bloqueo de locomoción horizontal al mantener **`Y`** (*Target Ring Stance* de *Ring of Fates*), y preparación de señales para **`A`** (Ataque), **`X`** (Lift/Throw), **`L`** (Lock/Pile) y **`R`** (Tribe Skill).
3. **Compatibilidad con Unidades `FX32` (NitroSDK) a 60 Hz**: Configuración expresada con soporte directo para enteros de punto fijo `FX32` (`1.0 = 4096 = 0x1000`) listos para recibir constantes extraídas de la ROM `.nds`.
4. **Cámara Elevada Fija Estilo *Ring of Fates***: Proyección y ángulo fijo (~`45°` de inclinación, `FOV 40°`) con seguimiento suave (*lerp* normalizado a 60 Hz) sin rotación manual de cámara.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Movimiento Digital en 8 Direcciones - D-Pad NDS)**: Toda entrada direccional debe cuantizarse a una de las 8 direcciones cardinales/diagonales de la cruceta de Nintendo DS (`0°`, `45°`, `90°`, `135°`, `180°`, `-135°`, `-90°`, `-45°`). Cuando hay dirección activa, la magnitud horizontal es siempre `1.0` multiplicada por `move_speed` (sin aceleración analógica parcial).
- **RN-02 (Orientación Discreta y Persistencia)**: El personaje rota inmediatamente hacia el ángulo de las 8 direcciones activas y conserva dicha orientación al detenerse.
- **RN-03 (Postura de Anillo Mágico - Botón `Y`)**: En *Ring of Fates*, mantener presionado el botón **`Y`** planta al personaje en su posición actual para mover el *Target Ring* con la cruceta. Por tanto, si `is_button_y_held() == true` estando en el suelo, la velocidad horizontal del personaje debe ser `(0.0, 0.0)`.
- **RN-04 (Salto con Botón `B` y Gravedad 60 Hz)**: Al presionar el botón **`B`** estando en el suelo (`is_on_floor == true`), se aplica la velocidad vertical de salto calibrada para superar los escalones de `0.5m -> 1.0m -> 1.5m` de la arena. No se permite saltar en el aire (salvo futura habilidad de tribu *Selkie*).
- **RN-05 (Conversión Punto Fijo `FX32` NitroSDK)**: `PlayerLocomotionConfig` debe proveer conversión exacta desde valores `FX32` de Nintendo DS (`valor_fx32 / 4096.0`) y velocidades por frame a 60 Hz (`fx32_per_frame * 60.0 / 4096.0`).
- **RN-06 (Cámara Fija Estilo *Ring of Fates* con Seguimiento Suave)**: `FollowCameraCore` mantiene un offset elevado fijo respecto al jugador (`Vector3(0.0, 9.0, 8.0)`, `FOV = 40.0°`) y se aproxima suavemente a la posición objetivo manteniendo constante su ángulo de inclinación.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Cuantización estricta a 8 direcciones de D-Pad
- **Dado** `PlayerLocomotionCore` y una entrada de stick analógico parcialmente inclinada como `(0.4, 0.35)`
- **Cuando** se procesa la locomoción en el suelo
- **Entonces** la dirección se cuantiza al ángulo diagonal exacto de `45°` (`PI / 4`) y la magnitud de velocidad horizontal en el plano XZ es exactamente `move_speed` (`6.0 m/s`).

### Escenario 2: Inmovilización del personaje al mantener el botón `Y` (Target Ring Stance)
- **Dado** el jugador en el suelo moviéndose con la cruceta en dirección `(1.0, 0.0)`
- **Cuando** se mantiene presionado el botón `Y` (`is_button_y_held = true`)
- **Entonces** la velocidad horizontal X y Z del personaje pasa a ser `0.0`.

### Escenario 3: Salto con botón `B` y conversión desde `FX32`
- **Dado** `PlayerLocomotionConfig` configurado mediante valores `FX32` de NitroSDK
- **Cuando** se presiona el botón `B` (`is_button_b_just_pressed = true`) en el suelo
- **Entonces** el personaje recibe el impulso vertical de salto y al estar en el aire la gravedad reduce progresivamente `velocity.y` hasta `-max_fall_speed`.

### Escenario 4: Seguimiento suave de cámara sin alterar el ángulo fijo
- **Dado** `FollowCameraCore` sincronizado en el spawn
- **Cuando** el jugador se desplaza por la arena y sube los escalones
- **Entonces** la cámara interpola su posición en X, Y y Z manteniendo siempre el vector de visión constante hacia el objetivo.

## 4. Casos Borde y Manejo de Errores
- **Delta inválido (`<= 0.0`)**: No debe alterar velocidades ni producir divisiones por cero.
- **Deadzone de cruceta/stick**: Entradas menores a `0.20` se descartan como `(0, 0)`.
- **Límites de arena**: La posición horizontal del `CharacterBody3D` se mantiene restringida dentro del perímetro de `20m x 20m`.

## 5. Fuera de Alcance (Out of Scope)
- Instanciación visual del *Target Ring* en el suelo al mantener `Y` (en esta especificación se implementa la postura/bloqueo de movimiento del jugador al mantener `Y`).
- Desempaquetado de la ROM `.nds` (se realizará en la especificación `04`).
