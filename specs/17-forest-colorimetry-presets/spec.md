# Especificación: Presets de Colorimetría e Iluminación Cinemática para el Bosque (Painted Valley)

- **ID**: `17-forest-colorimetry-presets`
- **Estado**: Completado
- **Fecha**: 2026-11-12

## 1. Objetivo y Resumen
El proyecto cuenta con el **Nivel Bosque (`forest_level.tscn`)** orientado a la experimentación artística y shaders de vegetación. El objetivo de esta especificación es integrar un sistema de **presets de colorimetría cinemática** inspirados directamente en la paleta y fórmulas lumínicas de *Painted Valley* (`E:\www\Deeply\Game Dev\painted-valley\src\valley\sky.js`). 

El sistema permitirá alternar en tiempo de ejecución entre 4 estados lumínicos clave (**Noon**, **Afternoon**, **Golden Hour**, **Sunset**), transformando de manera armónica e integral tanto la atmósfera global (`DirectionalLight3D` y `WorldEnvironment`) como el tintado de la vegetación (suelo, árboles, hierba y flores), sentando al mismo tiempo las bases en la capa Core (`RefCounted`) para soportar un ciclo horario continuo en el futuro.

---

## 2. Reglas de Negocio / Mecánicas

- **RN-01 (Presets Inspirados en Painted Valley)**:
  Se definen 4 presets canónicos basados en la elevación solar ($e$):
  1. **Noon ($e = 50°$)**: Luz cenital neutra/blanca (`rgb(2.7, 2.55, 2.2)`), ambiente balanceado, cielo azul cenit claro, niebla diurna limpia, vegetación verde esmeralda viva.
  2. **Afternoon ($e = 27°$)**: Luz diurna cálida natural (`rgb(2.75, 2.4, 1.8)`), cielo azul profundo en cenit con horizonte suave, niebla atmosférica azulada, tonos de hierba y hojas naturales.
  3. **Golden Hour ($e = 11°$)**: Sol rasante dorado intenso (`rgb(3.0, 1.9, 0.9)`), ambiente azul-cálido (`rgb(0.3, 0.36, 0.62)`), horizonte ambarino, niebla dorada, vegetación con tinte oliva/dorado cálido.
  4. **Sunset ($e = 2°$)**: Sol crepuscular rojo/naranja ardiente (`rgb(2.5, 0.95, 0.34)`), sombras y ambiente violáceo crepuscular (`rgb(0.2, 0.24, 0.5)`), horizonte terracota/naranja, niebla rojiza, vegetación con tintes profundos de atardecer.

- **RN-02 (Afectación Integral y Mimetización de Vegetación)**:
  Al aplicar un preset, la transformación debe ser global:
  - **Luz Solar (`DirectionalLight3D`)**: Ángulo de inclinación según elevación $e$, color e intensidad.
  - **Atmósfera (`WorldEnvironment`)**: Colores de cenit, horizonte y fondo del cielo, color y energía de luz ambiental, y color/densidad de niebla de distancia.
  - **Vegetación y Entorno**: Tintado armónico de parámetros de shader en tiempo de ejecución:
    - Suelo (`ground_color` en `ground_shader.gdshader`).
    - Hojas de árboles (`color` en `leaves_mat.tres` / `tree_leaves.gdshader`).
    - Hierba MultiMesh (`grass_color` en `grass.tres` y `grassTall.tres`).
    - Partículas de hojas flotantes (`albedo_color` en `leaf_particle.tres`).

- **RN-03 (Bases Arquitecturales para Ciclo Horario Futuro)**:
  - La lógica matemática, estructura de datos de presets, cálculo de colores y función de mezcla `blend_preset(elevation_degrees: float) -> Dictionary` deben vivir en una clase pura `RefCounted` dentro de `game/src/core/forest/forest_colorimetry_core.gd`, sin acoplamiento a nodos ni a la escena.
  - Esto garantiza que en futuras iteraciones un ciclo día/noche continuo solo requiera avanzar el valor de $e$ en el Core sin reescribir la lógica visual.

- **RN-04 (Control Rápido por Teclado y Feedback en HUD)**:
  - En `forest_level.gd`, se habilitan atajos directos en tiempo real:
    - Tecla `[7]`: Preset 1 (Noon / Mediodía).
    - Tecla `[8]`: Preset 2 (Afternoon / Tarde).
    - Tecla `[9]`: Preset 3 (Golden Hour / Atardecer Dorado).
    - Tecla `[0]`: Preset 4 (Sunset / Crepúsculo).
    - Tecla `[G]` (opcional/alternativa): Ciclar hacia el siguiente preset de colorimetría.
  - El HUD de depuración (accesible con `[TAB]`) debe mostrar el nombre del preset activo y la elevación solar actual junto a los FPS y escala de resolución.

- **RN-05 (Aislamiento al Nivel Bosque)**:
  - La colorimetría es exclusiva de `game/levels/forest/forest_level.tscn`.
  - La Mazmorra Tutorial (`main.tscn`) permanece inalterada en su estética limpia de mazmorra.

---

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Inicialización por defecto en el Bosque
- **Dado** que el jugador inicia el nivel Bosque desde el selector o directamente,
- **Cuando** la escena `forest_level.tscn` carga,
- **Entonces** el preset activo por defecto es **Noon** (o **Golden Hour** según configuración inicial),
- **Y** el sol, el entorno, el cielo y los materiales de vegetación tienen asignados los valores cromáticos del preset.

### Escenario 2: Cambio de preset en tiempo de ejecución
- **Dado** que el jugador se encuentra explorando el Bosque,
- **Cuando** presiona la tecla `9` (Golden Hour) o `0` (Sunset),
- **Entonces** la luz solar rota a la elevación correspondiente ($11°$ o $2°$),
- **Y** el color del sol, la luz ambiental, el color de la niebla y el tinte del suelo y los árboles se actualizan de inmediato de forma armónica,
- **Y** el HUD refleja el nuevo preset activo.

### Escenario 3: Pureza e interpolación del Core (Cimiento para ciclo horario)
- **Dado** un valor de elevación solar arbitrario (ej. $e = 20°$, intermedio entre Afternoon $27°$ y Golden Hour $11°$),
- **Cuando** se invoca `blend_preset(20.0)` en `ForestColorimetryCore`,
- **Entonces** la función retorna un diccionario de parámetros con la interpolación lineal proporcional (`lerp`) entre ambos presets sin errores y de forma determinista.

---

## 4. Casos Borde y Manejo de Errores
- Si se solicita un preset fuera del rango (ej. índice menor a 0 o mayor a 3), el sistema debe acotar (*clamp*) al preset válido más cercano sin lanzar excepciones.
- Si la elevación $e$ solicitada es menor a $2°$ o mayor a $50°$, la interpolación debe retornar los extremos Sunset o Noon respectivamente.
- Si los nodos visuales (`DirectionalLight3D`, `WorldEnvironment`) no están instanciados (como en tests unitarios headless puros), el Core debe poder ejecutarse y probarse al 100% sin depender de ellos.

---

## 5. Fuera de Alcance (Out of Scope)
- Ciclo de tiempo continuo automático por reloj (tick por frame / time-of-day simulation).
- Clima dinámico (lluvia, tormenta o viento variable).
- Aplicación de colorimetría en la Mazmorra Tutorial (`main.tscn`).
