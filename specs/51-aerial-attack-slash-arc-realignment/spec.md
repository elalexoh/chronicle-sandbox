# Especificación: Realineación Sagital del After Image en Ataque Aéreo

- **Spec ID**: `specs/51-aerial-attack-slash-arc-realignment`
- **Fecha**: 2026-11-13
- **Fase**: SDD Fase 1 (Specify)
- **Estado**: Aprobado por el usuario (Aclaraciones completadas vía `ask_question`)

---

## 1. Visión y Justificación

El arco de corte (after image / estela) del ataque aéreo (`STATE_JUMP_ATTACK`) se mostraba desalineado y mal ubicado:
1. **Orientación Incorrecta**: Estaba rotado $-90^\circ$ en el eje $X$, situando el arco atravesado transversalmente en el pecho ($XY$) en lugar de acompañar la trayectoria vertical en picada de la espada.
2. **Ubicación Desfasada**: La posición estaba retrasada dentro de la cabeza/pecho del personaje ($Z = 0.30\text{m}$) en vez de proyectarse sobre la hoja del mandoble hacia adelante y abajo.
3. **Visibilidad en Anticipación**: La estela debe estar oculta durante los 5 frames de anticipación aérea (hangtime) y desplegarse con fuerza vertical únicamente en la fase activa de descenso en picada hacia el suelo.

---

## 2. Requerimientos Funcionales (RF)

- **RF-01 (Alineación Sagital Vertical)**: El arco de corte en `STATE_JUMP_ATTACK` debe rotarse en el plano sagital vertical ($Z = 90^\circ$, idéntico al corte overhead del Golpe 3), envolviendo el recorrido vertical de la espada de arriba hacia el suelo.
- **RF-02 (Posicionamiento Focal en Hoja)**: La posición del arco debe centrarse sobre la trayectoria de la hoja en el frente del personaje ($Y \approx 0.65\text{m}$, $Z \approx 0.45\text{m}$).
- **RF-03 (Exclusión de Hangtime)**: Durante la fase de anticipación/hangtime ($tj < 0.18$), el arco debe permanecer estrictamente invisible (`visible = false`). Solo se activa cuando la espada desciende en picada activa ($tj \ge 0.18$).
- **RF-04 (Desvanecimiento Suave)**: La opacidad de la estela debe mantenerse nítida durante el descenso y desvanecerse suavemente al aproximarse al impacto con el suelo.

---

## 3. Criterios de Aceptación (DoD)

1. Durante los primeros 5 frames de anticipación en el aire, el arco `SlashArcMesh` está completamente oculto.
2. Al iniciar la picada hacia abajo, el arco aparece alineado verticalmente de arriba a abajo en el mismo plano de la espada (rotación $Z \approx 90^\circ$ sagital).
3. El arco se proyecta frente al personaje acompañando la espada hacia el suelo, sin atravesar el torso ni estar torcido horizontalmente.
4. Las pruebas unitarias nuevas y existentes pasan al 100% en verde con `.\test.cmd`.
