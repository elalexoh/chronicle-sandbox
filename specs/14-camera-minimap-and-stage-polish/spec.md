# Especificación: Ajuste de Cámara Dinámica NDS, Orientación de Minimapa y Altura de Muros

- **ID**: `14-camera-minimap-and-stage-polish`
- **Estado**: Completado
- **Fecha**: 2026-11-12

## 1. Objetivo y Resumen
Corregir y calibrar el feel de exploración del primer mapa (`levels/tutorial/stage_01_movement.tscn`) y del sistema global de cámara y HUD según la fidelidad original de *Final Fantasy Crystal Chronicles: Ring of Fates* (Nintendo DS):
1. **Minimapa en Diamante**: Corregir la rotación invertida del minimapa y el mapeo del dot del jugador para que coincida 1:1 con la perspectiva isométrica real y el avance Norte/Sur/Este/Oeste.
2. **Muros del Escenario**: Aumentar la altura de las paredes perimetrales (Norte, Este y Oeste) para que la cara/borde superior nunca sea visible dentro del frustum de la cámara, preservando la oclusión vertical auténtica de mazmorras de NDS y manteniendo la pared Sur baja para no obstruir la visibilidad.
3. **Cámara Dinámica e Inercia Orgánica**:
   - Ajuste dinámico de elevación/pitch de la cámara según la altura (`target_y`) del personaje (sube en pisos altos, desciende en zonas bajas).
   - Suavizado orgánico con retardo sutil (*human-like camera delay*) que emula el seguimiento analógico/elástico de *Ring of Fates* sin saltos bruscos.

---

## 2. Reglas de Negocio / Mecánicas

- **RN-01 (Orientación del Minimapa)**:
  - El pivote del minimapa debe alinearse con el ángulo de visión de la cámara sin invertir el sentido de giro (`rotation = deg_to_rad(camera_yaw)` o la transformación de coordenadas adecuada).
  - Al avanzar el jugador hacia el Norte (eje $-Z$ en mundo), el punto del jugador en el minimapa debe desplazarse hacia el portal Norte sin inversiones diagonales ni espejados de ejes.
- **RN-02 (Altura y Oclusión de Muros en Mazmorra)**:
  - Los muros perimetrales estándar que delimitan la sala (Norte, Oeste, Este) deben tener una altura mínima de `5.0m` (suficiente para que su borde superior quede fuera del campo de visión con FOV `32°-34°` y pitch `35°-45°`).
  - La pared/bordillo del borde Sur debe permanecer baja (`~0.7m`) para garantizar que la cámara isométrica Sur nunca quede tapada por geometría frontal.
  - La actualización de dimensiones debe aplicarse tanto en la escena editable `stage_01_movement.tscn` como en el valor por defecto de `WallMarker` y en las salas del tutorial.
- **RN-03 (Ajuste de Cámara por Altura del Personaje)**:
  - La cámara debe incorporar una compensación vertical reactiva a la elevación del suelo/personaje: a mayor altura del jugador ($Y > 0$), la cámara eleva suavemente su objetivo y su distancia/inclinación para evitar que el jugador tape la parte superior del encuadre.
- **RN-04 (Inercia y Retardo Sutil de Cámara - Human-Like Delay)**:
  - El seguimiento de posición de la cámara debe utilizar un amortiguador suave de segundo orden o lerp desacoplado con pesos calibrados por eje ($X/Z$ horizontal con ligero delay inercial, $Y$ vertical con amortiguación suave).
  - El movimiento resultante debe sentirse fluido y reactivo, eliminando cualquier rigidez robótica pero sin producir desfases excesivos que desorienten al jugador en saltos o combates.

---

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: El punto del jugador en el minimapa se mueve en concordancia con el mundo
- **Dado** que el jugador se encuentra en el centro del mapa en Stage 1 con la cámara a `yaw = -35.0°`,
- **Cuando** el jugador se desplaza en dirección Norte hacia la reja de salida,
- **Entonces** el dot del jugador en el minimapa se traslada visualmente hacia el marcador del portal Norte, sin inversión angular ni desvío espejado.

### Escenario 2: Los muros perimetrales no exponen su borde superior a la cámara
- **Dado** que el jugador se mueve por cualquier punto del suelo o plataforma elevada de Stage 1,
- **Cuando** la cámara enfoca el área de juego con su FOV y pitch estándar,
- **Entonces** la cara superior horizontal de los muros Norte, Este y Oeste permanece fuera del encuadre vertical de la cámara.

### Escenario 3: La cámara reacciona con elevación al subir a un nivel superior
- **Dado** que el jugador salta o asciende a la plataforma elevada de Stage 1 ($Y \ge 1.0m$),
- **Cuando** el controlador de cámara actualiza su posición,
- **Entonces** la altura de la cámara se ajusta suavemente hacia arriba preservando el encuadre isométrico del personaje y el entorno.

### Escenario 4: Retardo inercial sutil de seguimiento
- **Dado** que el jugador comienza a correr desde el reposo,
- **Cuando** el personaje cambia súbitamente de velocidad o dirección,
- **Entonces** la cámara experimenta un amortiguamiento suave con ligero desfase temporal (delay de seguimiento sutil), convergiendo hacia la posición del personaje sin tirones ni overshoot oscilatorio molesto.

---

## 4. Casos Borde y Manejo de Errores
- **Salto vertical rápido**: La cámara no debe sacudirse instantáneamente al saltar; el componente $Y$ debe filtrar las variaciones rápidas de salto con una velocidad de amortiguación independiente para mantener estabilidad visual.
- **Caída o teletransporte entre Stages**: Al transicionar entre puertas o al hacer spawn, la cámara debe soportar `snap_to_target` para reposicionarse inmediatamente sin arrastrar el retardo desde la sala anterior.
- **Mapas de dimensiones asimétricas**: El cálculo del minimapa debe basarse en el `Rect2` del bounding box real del mapa sin divisiones por cero en salas cuadradas o estrechas.

---

## 5. Fuera de Alcance (Out of Scope)
- Sistema de niebla de guerra (*fog of war*) en el minimapa.
- Party AI y compañeros controlados por computadora (se abordará en la siguiente spec tras cerrar este pulido).
- Reemplazo completo de shaders de muros con geometría decorativa compleja.
