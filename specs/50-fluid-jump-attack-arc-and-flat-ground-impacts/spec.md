# Especificación: Arco Fluido de Ataque Aéreo y Desacoplamiento Plano de Impactos en Suelo

- **Spec ID**: `specs/50-fluid-jump-attack-arc-and-flat-ground-impacts`
- **Fecha**: 2026-11-13
- **Fase**: SDD Fase 1 (Specify)
- **Estado**: Aprobado por el usuario (Aclaraciones completadas vía `ask_question`)

---

## 1. Visión y Justificación

Al probar el ataque aéreo y los impactos en el suelo, se detectaron dos deficiencias mecánicas y estéticas:
1. **Corte Abrupto del Salto (Frenazo Seco)**:
   - Al presionar `[A]` en el aire, la velocidad del personaje se ponía en `Vector3.ZERO`, frenando en seco toda la inercia del salto horizontal ($X/Z$) en lugar de permitir que la parábola del salto continuara con fluidez.
   - **Solución**: Conservar la inercia horizontal completa del salto durante el ataque aéreo. El personaje sigue desplazándose fluidamente hacia adelante en el aire mientras ejecuta el tajo, eliminando cualquier frenazo artificial en seco.
2. **Impactos en Suelo Inclinados al Plano**:
   - `GroundImpactShockwaveMesh` y las partículas de impacto estaban ancladas bajo `_character_root`.
   - Cuando el personaje inclina el torso hacia adelante en el Finisher ($X \approx 0.22\text{ rad}$) o en el ataque aéreo ($X \approx 0.30\text{ rad}$), los efectos heredaban la inclinación del cuerpo, atravesando el suelo en un extremo y flotando en el otro.
   - **Solución**: Desacoplar los efectos de suelo de la inclinación del torso anclándolos directamente en `_visual_pivot` (cuyo cabeceo $X/Z$ es estrictamente cero). La onda de choque y el polvo se proyectan estrictamente paralelos y horizontales al plano del suelo ($Y = 0.02\text{m}$).

---

## 2. Requerimientos Funcionales (RF)

- **RF-01 (Inercia Horizontal Preservada en Ataque Aéreo)**: En `GodotPlayerController`, la inercia horizontal ($X/Z$) acumulada durante el salto no debe ser forzada a cero durante el ataque aéreo ni en hangtime. El personaje continúa su trayectoria en el aire.
- **RF-02 (Transición Vertical Suave en Ataque Aéreo)**: Durante la fase de anticipación/hangtime, la caída vertical se suaviza sin congelar los ejes horizontales. Al entrar en picada, el descenso se acopla suavemente con el avance inercial.
- **RF-03 (Desacoplamiento Angular de Impactos en Suelo)**: `GroundImpactShockwaveMesh` y `GrassTurfParticles` deben anclarse a un nodo sin rotación en $X/Z$ (`_visual_pivot`), garantizando que la normal del disco sea estrictamente vertical `Vector3.UP` ($X = 0, Z = 0$) paralela a la superficie del césped.
- **RF-04 (Posicionamiento Preciso en Suelo)**: La posición vertical de los efectos de impacto en suelo se fija en $Y = 0.02\text{m}$ relativo a la base del personaje, eliminando cualquier desfase visual de penetración o flotación con el césped.
- **RF-05 (Compatibilidad de Control y Escenas)**: El comportamiento debe operar de manera 1:1 en el Bosque, Mazmorras y Showroom.

---

## 3. Criterios de Aceptación (DoD)

1. Al correr, saltar y presionar `[A]` en el aire, el personaje mantiene su avance horizontal en parábola sin frenarse en seco ni trabarse en un punto fijo del aire.
2. Tanto en el Finisher (Golpe 3) como en el aterrizaje del ataque aéreo, el disco de impacto `GroundImpactShockwaveMesh` se visualiza perfectamente plano sobre el césped, con rotación $X=0, Z=0$, sin importar cuánto se incline el torso del personaje.
3. Las partículas de tierra y socavón (`GrassTurfParticles`) estallan verticalmente hacia arriba desde la superficie del suelo, sin inclinarse hacia el cuerpo del personaje.
4. Las suites de prueba existentes y la nueva suite `test_jump_attack_arc_and_flat_impacts.gd` pasan al 100% en verde con `.\test.cmd`.
