# Especificación: Comparativa de Nubes Studio Ghibli / Anime (Opción A vs Opción B)

- **ID**: `30-ghibli-anime-clouds-comparison`
- **Estado**: Aprobado
- **Fecha**: 2026-11-13

## 1. Objetivo y Resumen
El usuario busca lograr una estética auténtica de **nubes estilo Studio Ghibli / Anime / Cel Shading** sin montañas de fondo, evaluadas directamente sobre el **nivel de bosque real del proyecto**. Para determinar el mejor enfoque, se implementarán y compararán dos técnicas punteras de la industria en dos escenas sandbox independientes accesibles desde el selector de arranque:
- **Opción A (Shader de Cielo Anime 2D)**: Inspirado en los shaders estilizados de GDQuest y ProfesorShader, utilizando textura procedural `FastNoiseLite`, corte cel-shaded nítido, paleta de colores anime y gradientes limpios en el `WorldEnvironment` de la escena.
- **Opción B (Cúmulos 3D de Mallas Cel-Shaded)**: Técnica estándar de la industria (Lightning Boy Studio / Kristof Dedene), modelando cúmulos mediante racimos de esferas 3D con normales esféricas unificadas, deformación por ruido y material cel-shaded de 3 tonos con *rim lighting*, flotando en el cielo del nivel de bosque.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Opción A - Shader de Cielo Anime 2D)**:
  - Shader de cielo (`anime_sky_2d.gdshader`) con gradiente cenit/horizonte anime limpio.
  - Generación de cúmulos de borde nítido mediante ruido procedural con `smoothstep` cerrado (cero ruido difuso).
  - Sombreado cel-shaded de 2 a 3 tonos con seguimiento de la posición solar.
  - Modos Día (azul cerúleo / blanco / sombra lavanda) y Atardecer (naranja / melocotón / sombra violeta).
- **RN-02 (Opción B - Cúmulos 3D de Mallas Cel-Shaded)**:
  - Componente `GhibliCloud3D` (`Node3D`) compuesto por un racimo orgánico de esferas 3D (icospheres/spheres).
  - Shader de material 3D (`ghibli_cloud_mesh.gdshader`) con normales radiales unificadas (la luz trata al racimo como una sola masa gigante).
  - Deformación de vértices por ruido para generar protuberancias de "coliflor".
  - Sombreado Toon/Cel de 3 tonos (Highlight blanco/dorado, Midtone azul/lila pastel, Shadow lavanda profundo) y Rim Light a contraluz.
- **RN-03 (Fondo con Nivel de Bosque Real)**:
  - Ambas opciones renderizan de fondo el terreno real del bosque (`forest_level`) con vegetación, colinas y el Clavat Knight, permitiendo evaluar la escala y la interacción visual con el mundo del juego sin montañas lejanas.
- **RN-04 (Escenas Sandbox Separadas)**:
  - `res://src/scenes/sandbox_anime_sky_2d.tscn`: Escena dedicada para probar la Opción A.
  - `res://src/scenes/sandbox_ghibli_clouds_3d.tscn`: Escena dedicada para probar la Opción B.
  - Ambas escenas cuentan con cámara orbital 360°, selector Día / Atardecer, toggle de HUD y botón [ESC] para volver al selector.
- **RN-05 (Integración en Selector de Arranque)**:
  - `boot_selector.gd` incluye botones directos para lanzar ambas escenas sandbox con navegación por teclado y gamepad.
- **RN-06 (Captura Automatizada para Evaluación)**:
  - Script automatizado para capturar screenshots de ambas opciones en Mediodía y Atardecer para entrega visual y comparativa directa al usuario.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Carga y renderizado de la Opción A (Shader Anime 2D)
- **Dado** que el usuario selecciona la escena `sandbox_anime_sky_2d.tscn`.
- **Cuando** la escena se instancia sobre el nivel de bosque.
- **Entonces** se visualiza el cielo anime con cúmulos de borde cel-shaded sin montañas, con presets de Día y Atardecer funcionales.

### Escenario 2: Carga y volumen 3D de la Opción B (Cúmulos de Mallas 3D)
- **Dado** que el usuario selecciona la escena `sandbox_ghibli_clouds_3d.tscn`.
- **Cuando** la cámara gira 360° en torno al nivel.
- **Entonces** las nubes cúmulo exhiben volumen tridimensional real con perspectiva, normales unificadas y rampa cel-shaded sin verse planas.

### Escenario 3: Acceso unificado desde el Selector de Arranque
- **Dado** el selector de arranque `boot_selector.tscn`.
- **Cuando** el usuario navega con teclado o gamepad.
- **Entonces** existen botones independientes para acceder a la Opción A y a la Opción B.

## 4. Casos Borde y Manejo de Errores
- Si la máquina no tiene GPU de gama alta, el shader de malla 3D y el shader de cielo 2D deben operar a 60 FPS estables sin costo excesivo de draw calls.
- En modo headless (`.\test.cmd`), las escenas deben instanciarse, inicializarse y liberarse sin errores ni bloqueos.

## 5. Fuera de Alcance (Out of Scope)
- Montañas del horizonte (descartadas explícitamente por el usuario).
- Simulación física de lluvia o tormentas dinámicas.
