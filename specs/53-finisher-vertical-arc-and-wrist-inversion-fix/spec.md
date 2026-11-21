# Especificación Funcional: Corrección de Inversión de Espada y Orientación del After-Image en Golpes Verticales

- **Spec ID**: `specs/53-finisher-vertical-arc-and-wrist-inversion-fix`
- **Fecha**: 2026-11-13
- **Fase**: SDD Fase 1 (Specify)
- **Estado**: Aprobado por el usuario

---

## 1. Contexto y Diagnóstico

El usuario reportó: *"la espada sigue rotandose extraño no sigue al after image de hecho se invierte hacia atras en la mano del personaje, revisalo bien"*.

Tras una auditoría geométrica profunda del grafo de transformaciones, se descubrieron dos causas raíz críticas:
1. **Inversión de la Malla de Estela (`_slash_arc_mesh`)**:
   - La función generadora `_generate_slash_arc_mesh` mapea el inicio de la estela (cola, $\alpha = 0$) en ángulo negativo y el final (cabeza activa de impacto, $\alpha = 1$) en ángulo positivo.
   - Al rotarla con $Z = +90^\circ$, la cabeza activa apuntaba hacia arriba ($Y = +0.94$) y la cola hacia el suelo ($Y = -0.94$), dibujando la estela al revés (de abajo hacia arriba).
   - Con $Z = -90^\circ$, la cola se ubica arriba en el cielo ($Y = +0.94$) y la cabeza activa desciende hacia el suelo ($Y = -0.94$), acompañando el sentido físico del tajo.
2. **Inversión Anatómica hacia Atrás de la Espada**:
   - En la anticipación de `STATE_ATTACK_3`, `_right_arm_node.rotation.x` alcanzaba $-2.15\text{ rad}$ (-123°) y `_sword_pivot.rotation.x` alcanzaba $-1.35\text{ rad}$ (-77°).
   - La suma acumulada entre el hombro y la muñeca alcanzaba $-200^\circ$ ($> 180^\circ$), provocando que la hoja se diera la vuelta 180° hacia atrás por la espalda del personaje ($Z = -0.68$).
   - Con una articulación anatómica natural, el brazo se alza overhead ($-1.45\text{ rad}$) y la muñeca sostiene la espada apuntando al cielo ($-0.15\text{ rad}$), guiando el corte descendentemente hacia el suelo ($+0.25\text{ rad}$) sin girar jamás hacia atrás ($Z > 0$).

---

## 2. Requerimientos Funcionales (RF)

- **RF-01: Orientación Top-to-Bottom de la Estela (`_slash_arc_mesh`)**:
  Configurar la rotación en Z de `_slash_arc_mesh` en $\text{deg\_to\_rad}(-90.0)$ tanto en `STATE_ATTACK_3` como en `STATE_JUMP_ATTACK`, garantizando que la estela dibuje su arco de arriba hacia abajo.

- **RF-02: Erradicación de la Inversión en la Muñeca (`_sword_pivot`)**:
  - En `STATE_ATTACK_3`, la rotación en $X$ de `_sword_pivot` debe calibrarse en el rango $[-0.15, 0.25]\text{ rad}$.
  - El vector longitudinal de la hoja debe mantener en todo momento una proyección frontal positiva ($Z \ge 0.0$), erradicando cualquier inversión hacia atrás.

- **RF-03: Elevación y Descenso Natural del Brazo Derecho (`_right_arm_node`)**:
  Calibrar la rotación en $X$ de `_right_arm_node` en $[-1.45, 0.22]\text{ rad}$, elevándose sobre el hombro sin dislocación y descendiendo al frente en sincronía con la curva de latigazo elástico.

---

## 3. Criterios de Aceptación

- [ ] La espada apunta hacia arriba en la preparación ($Y > 0.90$) y hacia abajo en el impacto ($Y < 0.0$), sin apuntar hacia atrás en ningún frame ($Z \ge 0.0$).
- [ ] La estela blanca del after-image se proyecta de arriba hacia abajo ($Z = -90^\circ$).
- [ ] Las pruebas unitarias confirman la trayectoria monótona sagital y el 100% de la suite pasa en verde.
