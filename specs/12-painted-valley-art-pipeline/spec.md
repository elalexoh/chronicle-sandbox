# Especificación Técnica SDD: Migración del Pipeline Artístico de "Painted Valley" a Godot 4

## 1. Visión General y Objetivo
Integrar el estilo visual pictórico y técnicas de renderizado del proyecto **Painted Valley** (WebGL2/Three.js) dentro de **Clone FFCC** (Godot Engine 4.7+, Forward+), emulando la estética de fondos al óleo/gouache de la animación tradicional combinados con personajes cel-shaded entintados.

Esta integración se desarrollará dentro de un **entorno de pruebas aislado (Sandbox Scene)** en `res://src/scenes/sandbox_painted_valley.tscn`, garantizando **cero impacto** y **cero regresiones** sobre la Mazmorra Tutorial, Test Arena, el jugador y los 81 tests existentes.

---

## 2. Requerimientos Funcionales (RF)

### RF-01: Escena de Pruebas Aislada (Painted Valley Sandbox)
- Una escena 3D independiente `res://src/scenes/sandbox_painted_valley.tscn` que contendrá:
  - Un terreno de prueba con prado, árboles pictóricos y edificios primitivos.
  - El Clavat jugable (reutilizando `GodotPlayerController` y controles 60 Hz existentes) o una cámara orbital de inspección.
  - Switch en HUD/tecla para alternar en tiempo real entre render estándar NDS y el nuevo pipeline pictórico Painted Valley.
- No modifica `res://src/scenes/main.tscn` ni interfiere con `levels/tutorial/`.

### RF-02: Pipeline de Post-Proceso Pictórico (Kuwahara + Inking)
- **Filtro Kuwahara Adaptativo**:
  - Shader de post-proceso que evalúa 4 cuadrantes alrededor de cada píxel, calcula la media y varianza de color, y selecciona el cuadrante más homogéneo ($1 / (10^{-7} + v^4 \cdot 10^{12})$).
  - Radio adaptativo según profundidad: radio fino de cerca para no destruir las briznas individuales, radio amplio en la distancia media para aplanar como masa de pintura, y radio nulo para elementos que ya posean textura pictórica.
- **Pase de Entintado (Ink Line)**:
  - Detección de discontinuidades en el canal de ID asignado al personaje/objetos cel-shading.
  - Respeto del Depth Buffer: las líneas no deben dibujarse si una brizna de hierba o elemento frontal ocluye al personaje.
  - Tono de tinta cálido y orgánico (oscurecimiento del color subyacente $\times (0.2, 0.14, 0.15)$), evitando líneas negras artificiales.
- **Curva Tonal y Dithering**:
  - Curva de pintor con compresión de altas luces, viñeteado suave y micro-dithering para evitar banding.

### RF-03: Suelo Texturizado y Textura de Pinceladas (Strokes)
- Generador determinista de textura de pinceladas (`painted_strokes_generator.gd`):
  - Canvas procedural de $512 \times 512$ con repetición seamless basado en generador PRNG determinista (Mulberry32).
  - Pinceladas anchas suaves, trazos medios orientados y pequeñas manchas (dabs), con canal azul para dispersión de piedras.
- Shader de suelo (`painted_ground.gdshader`):
  - Mapeo multiescala de la textura de pinceladas con color de tierra y pradera, integrando marcas de pisadas/caminos.

### RF-04: Hierba Procedural (Blades) con MultiMeshInstance3D
- Anillos concéntricos de LOD (`near`, `mid`, `wide`, `far`) anclados o sincronizados con la cámara:
  - Densidad variable: alta densidad y geometría detallada en el anillo cercano, densidad reducida y quads agrupados en anillos lejanos.
  - Transición suave (smooth fade) entre anillos basada en distancia para eliminar el efecto popping.
- Shader de briznas (`painted_grass.gdshader`):
  - Deformación por viento con oleaje continuo.
  - Gradiente de color de dos tonos (raíz en sombra gouache, punta iluminada).

### RF-05: Cielo Pictórico, Atmósfera y Montañas Lejanas
- **Sky Shader Pictórico (`painted_sky.gdshader`)**:
  - Gradiente vertical cenit-horizonte modulable según la posición del sol.
  - Cúmulos de nubes estilizadas con iluminación de volumen simulada.
- **Backdrop de Montañas**:
  - Silueta lejana de cordilleras estilizadas con canales separados de luz, sombra y niebla pictórica.

### RF-06: Cel Shading y Follaje de Árboles
- **Cel Shading (`painted_cel.gdshader`)**:
  - Sombreado de 2 tonos con transición neta (estilo gouache/celulóide).
  - Pliegues de ropa acentuados proceduralmente.
  - Escritura del ID numérico de entintado en el canal Alpha.
- **Copas de Árboles (`painted_tree_crown.gdshader`)**:
  - Esferización de normales de las hojas para agrupar el follaje en masas volumétricas uniformes con luz y sombra cohesiva.

---

## 3. Arquitectura y Restricciones Técnicas

1. **Aislamiento Total del Core**:
   - Toda la lógica visual reside exclusivamente en `game/src/adapters/painted_valley/` y `game/assets/shaders/painted_valley/`.
   - `game/src/core/` no se modifica. Ninguna clase `RefCounted` depende de shaders o nodos.
2. **Compatibilidad Headless**:
   - La suite de pruebas `.\test.cmd` debe continuar pasando al 100% (81/81 + nuevos tests de generadores matemáticos y recursos).
   - Los shaders y texturas deben instanciarse y validarse de forma segura en modo headless sin crashear el servidor de render.
3. **Rendimiento**:
   - Meta de 60 FPS estables a resolución nativa en hardware estándar con Godot Forward+.

---

## 4. Criterios de Aceptación (Definition of Done)
1. [ ] Existe la escena aislada `res://src/scenes/sandbox_painted_valley.tscn` ejecutable desde el editor o mediante parámetro CLI.
2. [ ] El shader de post-proceso Kuwahara genera el aplanamiento pictórico característico respetando bordes.
3. [ ] El entintado dibuja líneas orgánicas alrededor del personaje sin artefactos con la hierba frontal.
4. [ ] La hierba corre con `MultiMeshInstance3D` en anillos concéntricos con viento sin caídas de framerate.
5. [ ] El cielo y horizonte presentan la atmósfera pictórica de Painted Valley.
6. [ ] La suite completa de pruebas unitarias (`.\test.cmd`) pasa en verde sin errores ni advertencias de memoria.
7. [ ] La experiencia principal del juego (`main.tscn`) permanece inalterada y 100% funcional.
