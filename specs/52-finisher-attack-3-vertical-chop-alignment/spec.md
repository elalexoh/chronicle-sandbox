# Especificación Funcional: Alineación Sagital y Corrección de Ángulo del 3er Golpe (Finisher Vertical)

- **Spec ID**: `specs/52-finisher-attack-3-vertical-chop-alignment`
- **Fecha**: 2026-11-13
- **Fase**: SDD Fase 1 (Specify)
- **Estado**: Aprobado por el usuario

---

## 1. Contexto y Problema

Durante el 3er golpe del combo terrestre (`STATE_ATTACK_3`), el usuario detectó que el modelo y la espada adoptan un ángulo anómalo:
- El socket de la mano derecha (`_right_hand_socket`) posee un roll inherente de $-45^\circ$ en el rig de Kenney, y el modelo del arma Executioner (`weapon_inst`) incluye una compensación de $-90^\circ$ en Y.
- Al animar únicamente la rotación en X de `_right_arm_node` y `_sword_pivot` con $Y=0, Z=0$, la espada no desciende perpendicular al frente sino que se retuerce diagonalmente hacia los lados.
- Adicionalmente, el brazo izquierdo imita simétricamente al derecho simulando un empuñe a dos manos inexistente, y la rotación en X de `_character_root` inclina la malla completa del personaje despegando los pies del suelo.
- El usuario solicitó expresamente: **Tajo vertical descendente centrado: la espada debe caer completamente recta y vertical hacia el frente, alineada con el centro del cuerpo y la estela sagital**.

---

## 2. Requerimientos Funcionales (RF)

- **RF-01: Tajo Sagital Vertical Puro en Brazo Derecho**:
  El brazo derecho (`_right_arm_node`) debe guiar el tajo desde arriba hacia abajo en el plano sagital, con rotaciones compensadas en $Y$ y $Z$ para que la mano se desplace hacia la línea media del pecho al descender.

- **RF-02: Alineación y Compensación Angular de la Espada (`_sword_pivot`)**:
  `_sword_pivot` debe rotar de forma calculada en $X$, $Y$ y $Z$ para neutralizar el roll de $-45^\circ$ del socket y la rotación de la malla Executioner, garantizando que el filo de la hoja apunte hacia abajo y el plano de la espada permanezca vertical durante todo el barrido descendente.

- **RF-03: Postura Atlética y Natural de Brazo Izquierdo y Torso**:
  - El brazo izquierdo debe asumir una pose atlética de guardia/equilibrio (ligeramente flexionado hacia el costado/pecho), en lugar de un espejo artificial a dos manos.
  - La inclinación en X de `_character_root` debe moderarse ($\le 0.12\text{ rad}$) para que la planta de los pies se mantenga firme sobre el suelo durante el impacto.

- **RF-04: Alineación con la Estela y Respeto a Límites de Suelo**:
  - La hoja de la espada debe coincidir milimétricamente con la estela blanca sagital `_slash_arc_mesh` ($Z = 90^\circ$, $X = 0$).
  - La punta de la espada debe respetar el tope duro con el plano del suelo ($Y \ge 0.02\text{m}$), sincronizada con la onda de choque `_ground_impact_mesh` y la dispersión de hierba/tierra `emit_grass_turf_gouge`.

---

## 3. Casos Borde y Reglas de Negocio (RN)

- **RN-01 (Scene-Agnostic)**: El ajuste es puramente visual en `GodotCharacterVisualAdapter` y aplica de manera universal en el Bosque, Showroom y Mazmorras Tutorial.
- **RN-02 (Suavizado de Transición)**: La recuperación a IDLE al concluir el 3er golpe debe mantener la amortiguación elástica sin saltos bruscos.
- **RN-03 (Headless Testing)**: La postura, ángulos en el clímax ($t_3 = 0.40$) y en el impacto deben ser auditables mediante pruebas unitarias automatizadas.

---

## 4. Criterios de Aceptación

- [ ] La espada desciende verticalmente en el centro del cuerpo con ángulo sagital recto sin torsiones diagonales.
- [ ] La punta de la espada no atraviesa el suelo ($Y \ge 0.02\text{m}$) y desata la onda de choque horizontal.
- [ ] El brazo izquierdo acompaña con pose natural de equilibrio con una sola mano.
- [ ] 100% de la suite de pruebas pasando en modo headless (`.\test.cmd`).
