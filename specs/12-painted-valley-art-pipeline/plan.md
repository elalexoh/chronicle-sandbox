# Plan Técnico: Pipeline Artístico "Painted Valley" en Godot 4

## 1. Arquitectura de Integración

```mermaid
flowchart TD
    subgraph SANDBOX["Escena de Pruebas Aislada (res://src/scenes/sandbox_painted_valley.tscn)"]
        PV_ROOT["PaintedValleySandboxRoot"]
        GPC["GodotPlayerController (Clavat 60Hz FX32)"]
        CAM["FollowCamera / FreeCamera"]
        ENV["WorldEnvironment (Painted Sky + Fog)"]
        
        subgraph VISUAL_ADAPTERS["Adaptadores Visuales Painted Valley (src/adapters/painted_valley/)"]
            GRASS["GodotPaintedGrassAdapter (MultiMeshInstance3D Rings)"]
            GROUND["GodotPaintedGroundAdapter (Procedural Mesh + Strokes)"]
            TREES["GodotPaintedTreeAdapter (Spherical Normals Crown)"]
            POST["GodotPaintedPostProcessAdapter (Kuwahara + Inking)"]
        end
        
        subgraph SHADERS["Shaders GDScript (assets/shaders/painted_valley/)"]
            SH_POST["painted_post_process.gdshader (Kuwahara + Ink + Aces)"]
            SH_GRASS["painted_grass.gdshader (Wind + LOD Fade + 2-Tone)"]
            SH_GROUND["painted_ground.gdshader (Multi-scale Strokes)"]
            SH_CEL["painted_cel.gdshader (2-Tone + Folds + Alpha ID)"]
            SH_SKY["painted_sky.gdshader (Gouache Gradient + Clouds)"]
            SH_CROWN["painted_tree_crown.gdshader (Spherical Normals Foliage)"]
        end
    end

    subgraph CORE_CLEAN["Capa Core Intacta (src/core/)"]
        PLC["PlayerLocomotionCore"]
        MCC["MeleeCombatCore"]
        CVC["CharacterVisualCore"]
    end

    PV_ROOT --> GPC
    GPC --> PLC
    GPC --> MCC
    GPC --> CVC
    PV_ROOT --> GRASS
    PV_ROOT --> GROUND
    PV_ROOT --> TREES
    PV_ROOT --> POST
    GRASS --> SH_GRASS
    GROUND --> SH_GROUND
    POST --> SH_POST
    TREES --> SH_CROWN
```

---

## 2. Estrategia del Pipeline de Render en Godot 4.7 (Forward+)

### 2.1 Post-Proceso: Kuwahara Adaptativo y Pase de Entintado
En Painted Valley (Three.js), el post-proceso se ejecutaba en pases de render fullscreen sobre RenderTargets HDR.
En Godot 4.7 Forward+, disponemos de dos rutas de implementación de alto nivel:

1. **Ruta SubViewport + CanvasItem Post-Process**:
   - La escena 3D se renderiza dentro de un `SubViewport`.
   - Un `SubViewportContainer` o `ColorRect` fullscreen aplica el shader `painted_post_process.gdshader` leyendo `hint_screen_texture` y `hint_depth_texture`.
   - **Ventajas**: 100% compatible con todos los drivers (Vulkan, D3D12, Compatibility, Headless sin crashes), altamente predecible y permite pasar el canal Alpha sin que el compositor del motor lo descarte.
2. **Ruta CompositorEffect (Forward+)**:
   - `CompositorEffect` registrado en `WorldEnvironment.compositor`. Ejecuta un compute shader directamente sobre los buffers de render de Godot.
   - **Evaluación**: La arquitectura se diseñará con un shader `canvas_item` para el SubViewport como base universal y robusta, con interfaz desacoplada para habilitar `CompositorEffect` opcional.

### 2.2 Gestión de IDs para el Entintado (Ink Lines)
- En `painted-valley`, los materiales del personaje escriben identificadores discretos en el canal Alpha:
  - `0.03` = CLOAK, `0.06` = HAT, `0.09` = HAIR, `0.12` = BOOTS, `0.15` = TROUSERS, `0.18` = SHIRT, `0.21` = SKIN.
  - Fondos y geometría inanimada escriben `Alpha >= 0.23` o `1.0`.
- El pase de entintado busca diferencias entre píxeles vecinos en Alpha:
  - Si $\min(a, b) < 0.23$ y $|a - b| > 0$, se genera borde.
  - Si hay discontinuidad de profundidad donde el objeto frontal no es el personaje (ej. brizna de hierba con $db < da$), se descarta la línea para evitar que la hierba quede delineada contra el cuerpo.
- En Godot 4, el material `painted_cel.gdshader` emitirá su ID asignado en `ALPHA = u_ink_id;` con modo de renderizado que preserve el valor en el viewport (`blend_mix`).

---

## 3. Conversión de Shaders: GLSL WebGL2 a Godot Shading Language

| Concepto GLSL (Painted Valley) | Equivalente GDShader (Godot 4) | Notas de Conversión |
| :--- | :--- | :--- |
| `layout(location = 0) out vec4 outC;` | `COLOR = vec4(...);` o `ALBEDO = ...;` | `canvas_item` para post-proceso, `spatial` para 3D. |
| `uniform sampler2D tDepth;` | `uniform sampler2D depth_texture : hint_depth_texture, filter_nearest;` | Lectura de buffer de profundidad linealizado. |
| `uniform sampler2D tHdr;` | `uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;` | Buffer de color HDR. |
| `vUv` (0 a 1) | `SCREEN_UV` | Coordenadas UV normalizadas de pantalla. |
| `textureLod(tDepth, uv, 0.0).r` | `texture(depth_texture, SCREEN_UV).r` | Mapeo inverso de profundidad de proyección a metros de cámara. |
| `gl_Position = vec4(pos, 1.0);` | `VERTEX = ...;` | Espacio de vértices. |
| `fract(52.9829 * ...)` | Misma sintaxis matemática | Dithering por pixel determinista. |

---

## 4. Mapeo de la Hierba Procedural a `MultiMeshInstance3D`

- En `blades.js`, Painted Valley define 4 anillos con densidades variables:
  - `near`: espaciado 0.05m, 8 filas de vértices, fade hasta 6m.
  - `mid`: espaciado 0.09m, 4 filas, fade de 2.8m a 21.6m.
  - `wide`: espaciado 0.20m, 3 filas, fade de 13m a 48m.
  - `far`: espaciado 0.625m, quads en penacho (tufts), fade hasta 120m.
- En Godot 4:
  - Implementaremos `GodotPaintedGrassAdapter` con un `MultiMeshInstance3D` concéntrico.
  - Las posiciones se calculan mediante un grid celular procedural con jitter pseudo-aleatorio basado en hash 2D, exactamente igual a `cellRand` de Painted Valley.
  - El shader `painted_grass.gdshader` aplicará la deformación sinusoidal de viento multiescala y el desvanecimiento alfa suave entre distancias.

---

## 5. Textura de Pinceladas Seamless (`painted_strokes_generator.gd`)

- Algoritmo fiel a `strokes.js`:
  - PRNG determinista `Mulberry32` con semilla fija (`8128`).
  - Fondo base gris-neutro (`rgb(128, 0, 0)`).
  - 70 elipses anchas y suaves para manchas zonales.
  - 420 trazos medios con rotación aleatoria para definir la dirección de la pincelada.
  - 900 dabs pequeños para textura de grano de óleo/gouache.
  - 9 cúmulos de piedras en el canal azul.
  - Envoltura toroidal (wrapping con offsets $[-size, 0, size]$) para garantizar que la textura sea 100% seamless (tiling perfecto).
  - Generada en tiempo de ejecución o precacheada como `ImageTexture` de $512 \times 512$.

---

## 6. Fases de Implementación Propuestas

1. **Fase 1: Utilidades Matemáticas, Textura de Pinceladas y Pruebas Unitarias**
   - Implementar `PaintedStrokesGenerator` (`Mulberry32` PRNG determinista + generación de imagen $512 \times 512$ seamless).
   - Pruebas unitarias en `game/tests/unit/test_painted_strokes.gd` validando determinismo, dimensiones y límites de canal.
2. **Fase 2: Shaders 3D Base (Suelo, Cel Shading y Follaje)**
   - `painted_ground.gdshader`: Shader de pradera con muestreo multiescala de strokes.
   - `painted_cel.gdshader`: Shader cel de 2 tonos con pliegues procedurales y asignación de Ink ID en Alpha.
   - `painted_tree_crown.gdshader`: Follaje con normales esféricas agrupadas.
3. **Fase 3: Post-Proceso Pictórico (Kuwahara + Inking + Curva Tonal)**
   - `painted_post_process.gdshader`: Implementación de los 4 sectores de Kuwahara con pesos de varianza mínima + Sobel depth-aware de tinta.
   - `GodotPaintedPostProcessAdapter`: Wrapper de viewport/material con parámetros ajustables (`paint_radius`, `ink_width`, `bloom`, `exposure`).
4. **Fase 4: Hierba Procedural con MultiMeshInstance3D**
   - Malla de brizna optimizada y distribución en anillos concéntricos alrededor del jugador/cámara.
   - `painted_grass.gdshader` con oleaje de viento procedural.
5. **Fase 5: Atmósfera y Escena de Pruebas Aislada (`sandbox_painted_valley.tscn`)**
   - Shader de cielo pictórico (`painted_sky.gdshader`) con nubes estilizadas.
   - Montaje de la escena de pruebas con terreno, árboles, casas primitivas, hierba, post-proceso y el Clavat jugable.
   - HUD mínimo de alternancia (toggle) de efectos para comparar visualmente en tiempo real.
