# Especificación: Reacciones de Impacto por Superficie (Chispas Metálicas vs Efectos de Pasto Distintivos)

- **Spec ID**: `specs/49-surface-impact-reactions-grass-and-metal`
- **Fecha**: 2026-11-13
- **Fase**: SDD Fase 1 (Specify)
- **Estado**: Aprobado por el usuario (Aclaraciones completadas vía `ask_question`)

---

## 1. Visión y Justificación

Actualmente, las chispas retro se emiten automáticamente en cada balanceo de la espada en el aire, sin importar si conecta o no con un objeto. El usuario requiere:
1. **Chispas exclusivamente en contacto con metal**: Cuando la hoja impacte objetivos, armaduras, maniquíes o props metálicos.
2. **Reacción visual al golpear pasto en el bosque/escenarios**: Cortar césped debe generar efectos visuales reactivos acordes al terreno.
3. **Diferenciación marcada de efectos en pasto**:
   - **Golpes de Combo 1 y 2**: Ráfagas direccionales de briznas de hierba verde proyectadas en la tangente del tajo.
   - **Finisher (Golpe 3)**: Impacto vertical contra el suelo con socavón de tierra, levantando polvo marrón y trozos de césped.
   - **Ataque Giratorio 360° (Spin Attack)**: Vórtice circular expansivo 360° de hojas, briznas y viento verde luminoso alrededor del personaje.
4. **Aire Limpio**: Al abanicar en el vacío (sin tocar suelo ni objetivos), la espada solo muestra su estela blanca translúcida (`SlashArcMesh` / `SpinDiscMesh`), sin chispas ni partículas.

---

## 2. Requerimientos Funcionales (RF)

- **RF-01 (Aire Limpio)**: Desactivar la emisión incondicional de chispas en `GodotCharacterVisualAdapter`. Los tajos en el aire solo proyectan la estela procedural sin partículas.
- **RF-02 (Impacto en Metal)**: Disparar la emisión de chispas retro (`RetroSparksParticles`) únicamente cuando:
  - Un objetivo con material `"metal"` sea impactado a través de `CombatFeedbackPort.on_hit_landed` / `CombatResolverCore`.
  - Se golpee un elemento metálico (dummys, maniquíes, armaduras, rejas).
- **RF-03 (Briznas Direccionales en Combo 1 y 2)**: Cuando el personaje esté sobre pasto (`surface == "grass"`) y ejecute Golpe 1 o Golpe 2, se emitirá una ráfaga direccional de partículas de hierba verde (`GrassBladesParticles`) alineada con el arco del tajo.
- **RF-04 (Socavón e Impacto de Tierra en Golpe 3)**: En el golpe descendente contra el suelo (Finisher / Golpe 3), emitir una ráfaga combinada de tierra y césped (`GrassTurfParticles`: briznas verdes + polvo marrón) acompañada de la onda de choque y micro-sacudida de pantalla.
- **RF-05 (Torbellino 360° de Hojas en Ataque Giratorio)**: Durante el Spin Attack sobre pasto, emitir un anillo de viento y hojas verdes (`GrassSwirlParticles`) que se expande circularmente en $360^\circ$ a un radio de $1.85\text{m}$.
- **RF-06 (Detección Agnóstica de Superficie)**: `GodotCharacterVisualAdapter` detecta el tipo de superficie en el suelo mediante el raycast de sombra/suelo o metadatos del nodo suelo (`"grass"`, `"stone"`, `"wood"`), permitiendo que funcione idénticamente en el Bosque, Showroom y Mazmorras sin hardcodeo de escena.

---

## 3. Criterios de Aceptación (DoD)

1. Al blandir la espada al aire, no se emite ninguna chispa ni partícula de pasto (solo la estela blanca).
2. Al golpear un objetivo con material `"metal"`, se emiten chispas retro doradas en el punto de contacto.
3. Al ejecutar el combo sobre el césped del Bosque o Showroom:
   - Golpe 1 y 2 disparan briznas verdes hacia el frente/tangente del corte.
   - Golpe 3 genera dispersión de tierra/césped vertical al chocar la hoja contra el suelo.
   - El ataque giratorio (mantener [A] y soltar) produce un vórtice circular 360° de hojas verdes.
4. `test_surface_impact_reactions.gd` verifica la lógica de detección de superficies, la emisión condicional de chispas solo en metal y los distintos disparadores de pasto.
5. `.\test.cmd` ejecuta y pasa el 100% de las pruebas unitarias con cero regresiones.
