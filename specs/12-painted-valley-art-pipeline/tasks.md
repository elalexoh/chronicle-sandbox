# Tareas de Implementación: Pipeline Artístico "Painted Valley"

- [x] **Tarea 12.1: Generador Determinista de Pinceladas Seamless y Pruebas Unitarias**
  - [x] Implementar `PaintedStrokesGenerator` (`game/src/core/painted_valley/painted_strokes_generator.gd`) con PRNG Mulberry32 y envoltura toroidal para generar la textura de $512 \times 512$.
  - [x] Crear suite de pruebas unitarias `game/tests/unit/test_painted_strokes.gd`.
  - [x] Validar con `.\test.cmd` (85 tests pasando en verde).

- [x] **Tarea 12.2: Shaders 3D de Materiales Base (Suelo, Cel Shading y Copas de Árbol)**
  - [x] Crear `game/assets/shaders/painted_valley/painted_ground.gdshader` con muestreo multiescala de trazos.
  - [x] Crear `game/assets/shaders/painted_valley/painted_cel.gdshader` con dos tonos planos de luz/sombra, pliegues y salida de Ink ID en Alpha.
  - [x] Crear `game/assets/shaders/painted_valley/painted_tree_crown.gdshader` con normales esféricas para follaje de copas.
  - [x] Crear pruebas de compilación y carga headless en `test_painted_shaders.gd` (88 tests pasando en verde).

- [x] **Tarea 12.3: Shader y Adaptador de Post-Proceso Pictórico (Kuwahara + Inking)**
  - [x] Crear `game/assets/shaders/painted_valley/painted_post_process.gdshader` con filtro Kuwahara adaptativo de 4 sectores, detector de bordes de tinta ponderado por profundidad y curva tonal filmic/aces.
  - [x] Crear adaptador `GodotPaintedPostProcessAdapter` en `game/src/adapters/painted_valley/godot_painted_post_process_adapter.gd`.
  - [x] Validar parámetros y construcción segura en modo headless (89 tests pasando en verde).

- [x] **Tarea 12.4: Sistema de Hierba Procedural MultiMesh LOD y Shader de Viento**
  - [x] Crear `GodotPaintedGrassAdapter` con distribución concéntrica por celdas alrededor de la cámara/jugador.
  - [x] Crear `game/assets/shaders/painted_valley/painted_grass.gdshader` con curvatura por viento y fade por distancia.
  - [x] Validar renderizado seguro en headless sin memory leaks (90 tests pasando en verde).

- [x] **Tarea 12.5: Cielo Pictórico, Atmósfera y Montaje de Escena Sandbox**
  - [x] Crear `game/assets/shaders/painted_valley/painted_sky.gdshader` con gradiente pictórico gouache y nubes.
  - [x] Crear la escena aislada `game/src/scenes/sandbox_painted_valley.tscn` integrando terreno, vegetación, hierba, cielo, Clavat y post-proceso con toggle de activación.
  - [x] Ejecutar suite completa `.\test.cmd` garantizando 100% verde (91 tests pasando) y verificar limpieza de entorno.
