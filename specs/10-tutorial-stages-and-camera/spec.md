# Especificación: Mazmorra Tutorial por Stages con Retos, Puertas y Cámara Auténtica NDS (`10-tutorial-stages-and-camera`)

- **ID**: `10-tutorial-stages-and-camera`
- **Estado**: Completado
- **Fecha**: 2026-11-07

## 1. Objetivo y Resumen
Transformar el entorno de pruebas en una **Mazmorra Tutorial Progresiva de 5 Habitaciones Independientes (Stages)** siguiendo el flujo de mazmorras por salas de *Final Fantasy Crystal Chronicles: Ring of Fates* (Nintendo DS), y calibrar la **Cámara 3D (`FollowCameraCore`)** al encuadre teleobjetivo isométrico real de la consola (`FOV = 34°`, `offset = (0.0, 7.6, 6.4)`), eliminando cualquier muro frontal sur que obstruya la visión.

Para avanzar de un **Stage** al siguiente, el jugador debe cumplir el **Reto de la Sala**, lo que abre la **Reja de Mazmorra Norte (`NorthExitGate`)** y activa el portal hacia el siguiente Stage (permitiendo también regresar al Stage anterior por el portal Sur).

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Encuadre de Cámara Auténtico *Ring of Fates* NDS)**:
  - `FollowCameraCore` utiliza un encuadre teleobjetivo isométrico más cerrado y cercano (`fov = 34.0°`, `offset = Vector3(0.0, 7.6, 6.4)`, `look_offset = Vector3(0.0, 0.75, 0.0)`), haciendo que el Clavat, los enemigos y los efectos mágicos se vean grandes y nítidos en pantalla.
  - La habitación activa tiene muros físicos (`StaticBody3D` + `PSX_Dungeon`) en el **Norte, Oeste y Este**, y bordillos bajos en el **Sur** para que ningún muro alto tape jamás la línea de visión de la cámara.
- **RN-02 (Estructura de los 5 Stages del Tutorial y sus Retos)**:
  - Cada Stage es una sala centrada en `(0, 0, 0)` de `12.0m x 11.0m` con entrada Sur en `(0.0, 0.0, 3.8)` y Puerta/Reja Norte en `(0.0, 0.0, -5.0)`:
    1. **Stage 1 (`STAGE_1_MOVEMENT`: *"Sala 1/5: Movimiento y Salto"*):**
       - **Contenido**: 3 escalones de piedra (`0.5m`, `1.0m`, `1.5m`) y un **Círculo de Luz Dorado** sobre la plataforma norte.
       - **Reto**: Moverse con la Cruceta (`WASD`/Stick) y saltar con `[B]` (`Espacio`/Botón Sur) hasta alcanzar la plataforma/baliza o realizar al menos `1` salto y acercarse a la salida (`z <= -1.5`).
    2. **Stage 2 (`STAGE_2_COMBAT`: *"Sala 2/5: Combate Cuerpo a Cuerpo"*):**
       - **Contenido**: `1` Dummy de entrenamiento y `2` Orcos (`Orc Raider A` y `Orc Warrior B` sin *respawn* infinito mientras estás en el reto).
       - **Reto**: Derrotar a los **2 Orcos** usando el combo de espada `[A]->[A]->[A]` o el Ataque Cargado (*Spin Slash*).
    3. **Stage 3 (`STAGE_3_LOOT`: *"Sala 3/5: Cofre del Tesoro y Botín"*):**
       - **Contenido**: `1` Cofre del Tesoro en el centro de la sala.
       - **Reto**: Golpear el Cofre con `[A]` para abrirlo y recoger al menos `1` objeto del botín que salta al suelo (*Loot Bounce*).
    4. **Stage 4 (`STAGE_4_PUZZLES`: *"Sala 4/5: Levantar, Apilar y Puzzles [X]"*):**
       - **Contenido**: `2` Barriles, `1` Baldosa de Peso a la derecha (`(3.2, 0.0, -1.2)`), `1` Llave de Cristal Azul y `1` Pedestal de Cristal a la izquierda (`(-3.2, 0.0, -1.2)`).
       - **Reto**: Colocar un Barril sobre la **Baldosa de Peso** Y colocar la **Llave de Cristal** en el **Pedestal de Cristal** usando `[X]` (`Botón Y en mando` / `I` / `Clic Derecho`).
    5. **Stage 5 (`STAGE_5_MAGIC`: *"Sala 5/5: Altar de Magia y Spell Stacking [Y]"*):**
       - **Contenido**: **Altar Elemental de Magia** en el centro (`(0.0, 0.0, -0.5)`) y `2` Guardianes Esqueleto/Orco.
       - **Reto**: Mantener `[Y]` (`Botón X en mando` / `Shift` / `U`) para proyectar el *Target Ring*, fijar o lanzar un hechizo sobre el **Altar Elemental** (o derrotar a los guardianes con magia).
- **RN-03 (Apertura de la Reja Norte y Transición entre Stages)**:
  - Mientras el reto del Stage actual está `INCOMPLETO`, la Reja Norte (`z = -5.0`) permanece cerrada con un colisionador sólido que impide cruzar.
  - En cuanto se cumple la condición del reto (`is_current_stage_completed() == true`), la Reja Norte baja/se abre, se emite un mensaje flotante (`¡RETO COMPLETADO! Cruza la Puerta Norte ▲`) y, cuando el jugador camina hasta el umbral Norte (`z <= -4.4` y `abs(x) <= 1.8`), `TutorialStageDirectorCore` avanza automáticamente al siguiente Stage reposicionando al jugador en la entrada Sur `(0.0, 0.0, 3.8)`.
  - Si el jugador está en un Stage `>= 2` y camina hacia el portal Sur (`z >= 4.7` y `abs(x) <= 1.8`), regresa al Stage anterior apareciendo cerca de la puerta Norte `(0.0, 0.0, -3.4)`.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Completar Stage 1 (Movimiento y Salto) abre la puerta y cruzar al Norte carga el Stage 2
- **Dado** que el jugador inicia en el Stage 1 en `(0.0, 0.0, 3.8)` con la Reja Norte cerrada
- **Cuando** salta y avanza hasta la baliza de entrenamiento y luego cruza el umbral Norte (`z <= -4.4`)
- **Entonces** el Stage 1 se marca completado, la Reja Norte se abre y al cruzarla transiciona al **Stage 2 (Combate)** con el jugador en `(0.0, 0.0, 3.8)`.

### Escenario 2: Derrotar a los 2 enemigos en Stage 2 desbloquea el paso al Stage 3
- **Dado** que el jugador está en el Stage 2 frente a los 2 Orcos vivos
- **Cuando** derrota a ambos Orcos
- **Entonces** `is_current_stage_completed()` pasa a `true` y se abre la Reja Norte hacia el Stage 3 (Cofre y Botín).

### Escenario 3: Resolver la Baldosa de Peso y el Pedestal de Cristal en Stage 4 abre la puerta al Stage 5
- **Dado** que el jugador está en el Stage 4 con la Baldosa de Peso y el Pedestal de Cristal inactivos
- **Cuando** coloca un barril sobre la Baldosa de Peso y la Llave de Cristal sobre el Pedestal
- **Entonces** el reto del Stage 4 se completa y habilita el paso al Stage 5 (Altar de Magia).

## 4. Casos Borde y Manejo de Errores
- **Intentar cruzar la puerta Norte antes de cumplir el reto**: La pared/reja cerrada bloquea el paso en `z = -4.2` mediante `resolve_wall_collisions`.
- **Retroceder al Stage anterior**: Un Stage ya superado conserva su estado `completed = true` para que su puerta Norte siga abierta al volver a visitarlo.
