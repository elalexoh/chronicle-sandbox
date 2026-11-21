# Especificación Funcional: Ráfagas de Viento e Impacto en Pasto para Ataques Físicos

- **Spec ID**: `specs/54-grass-impact-wind-gust-effects`
- **Fecha**: 2026-11-13
- **Fase**: SDD Fase 1 (Specify)
- **Estado**: Aprobado por el usuario

---

## 1. Contexto y Visión

El usuario requiere que los ataques que impactan contra el suelo o rozan el césped produzcan un efecto reactivo de viento saliendo del centro del golpe:
> *"los golpes que tienen impacto deben tener efectos en el pasto como de viento saliendo del medio del golpe como una rafaga de viento puntual que se desvanece sutilmente"*

Tras la consulta interactiva, se definieron dos componentes complementarios:
1. **Ráfaga de Viento Visual en el Suelo**:
   - Malla de anillo / ráfaga de aire translúcido (`WindGustRingMesh` y partículas `GrassWindPuffParticles`) horizontal, nítida y suave, que se expande radialmente a ras del suelo ($Y = 0.02\text{m}$) desde el epicentro del golpe y se desvanece con sutileza.
2. **Flexión Física en el Shader de Hierba (`grass_billboard.gdshader`)**:
   - Reacción dinámica en las mallas de hierba (`_grass_mat` y `_grass_tall_mat`) mediante `u_shockwave_pos`, `u_shockwave_radius` y `u_shockwave_strength`, apartando y doblando radialmente las briznas de pasto hacia afuera en sincronía con la ráfaga de viento.

---

## 2. Requerimientos Funcionales (RF)

- **RF-01: Ráfaga de Viento Visual Desacoplada (`WindGustRingMesh`)**:
  - Implementada en `GodotCharacterVisualAdapter` anclada a `_visual_pivot` a nivel de suelo ($Y = 0.02\text{m}$, rotación $X=0, Z=0$).
  - Anillo con gradiente de transparencia (alpha máximo $\approx 0.65$ desvaneciéndose hacia 0.0) y expansión radial suave.
  - Partículas de viento sutiles (`GrassWindPuffParticles`) que se desplazan tangencial/radialmente hacia el exterior.

- **RF-02: Activación y Proporción según el Tipo de Ataque**:
  - **3er Golpe (Finisher Vertical)**: Ráfaga frontal en $(0.0, 0.02, 0.70)$, radio de viento $2.2\text{m}$, fuerza de flexión en hierba $0.85$, duración $0.28\text{s}$.
  - **Golpe Aéreo (Jump Attack Landing)**: Ráfaga centrada en $(0.0, 0.02, 0.45)$, radio $2.5\text{m}$, fuerza $0.95$, duración $0.30\text{s}$.
  - **Ataque Giratorio (Spin Attack 360°)**: Ráfaga concéntrica total a $360^\circ$ en $(0.0, 0.02, 0.0)$, radio $3.0\text{m}$, fuerza $0.80$, duración $0.32\text{s}$.
  - **Golpes 1 y 2 (Combos Básicos)**: Micro-ráfaga direccional en el punto de barrido, radio $1.2\text{m}$, fuerza $0.45$, duración $0.18\text{s}$.

- **RF-03: Sincronización con el Shader de Pasto en Bosque (`forest_level.gd`)**:
  - `GodotCharacterVisualAdapter` emite la señal `ground_impact_wind_triggered(global_pos, radius, strength, duration)` cuando la superficie detectada sea césped (`detect_ground_surface_type() == "grass"`).
  - `forest_level.gd` recibe la señal y actualiza suavemente los parámetros `u_shockwave_pos`, `u_shockwave_radius` y `u_shockwave_strength` en `_grass_mat` y `_grass_tall_mat`, garantizando que las briznas se aparten con la ráfaga de aire.

- **RF-04: Paridad Agnóstica a la Escena**:
  - En escenas sin shader de hierba (ej. Showroom o Mazmorras), la ráfaga visual y las partículas se ejecutan limpiamente de forma autónoma sin arrojar errores ni dependencias duras.

---

## 3. Criterios de Aceptación

- [ ] La ráfaga de viento visual se expande a ras del suelo en cada golpe que roza o impacta el césped y se desvanece sutilmente.
- [ ] En el Bosque, el pasto 3D se aparta y dobla radialmente empujado por el viento en sincronía con el golpe.
- [ ] Los 4 tipos de ataques (Finisher, Golpe Aéreo, Spin Attack y Combos 1-2) tienen radios y fuerzas proporcionadas.
- [ ] 100% de la suite de pruebas unitarias pasando en verde (`.\test.cmd`).
