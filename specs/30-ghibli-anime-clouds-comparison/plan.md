# Plan Técnico: Comparativa de Nubes Studio Ghibli / Anime (Opción A vs Opción B)

- **Spec Asociada**: `specs/30-ghibli-anime-clouds-comparison/spec.md`
- **Fecha**: 2026-11-13

## 1. Arquitectura y Diseño de Solución

La solución se divide en dos módulos ortogonales y desacoplados para garantizar aislamiento limpio y facilidad de evaluación:

```
                               ┌───────────────────────────────────────────────┐
                               │           Selector de Arranque (Boot)         │
                               └───────┬───────────────────────────────┬───────┘
                                       │                               │
                       [ 5 ] Anime Sky 2D               [ 6 ] Ghibli 3D Clouds
                                       │                               │
                                       ▼                               ▼
                     ┌───────────────────────────┐   ┌───────────────────────────┐
                     │   Sandbox Anime Sky 2D    │   │ Sandbox Ghibli Clouds 3D  │
                     │  (sandbox_anime_sky_2d)   │   │(sandbox_ghibli_clouds_3d) │
                     └─────────────┬─────────────┘   └─────────────┬─────────────┘
                                   │                               │
                                   ▼                               ▼
                     ┌───────────────────────────┐   ┌───────────────────────────┐
                     │  Shader de Cúpula Anime   │   │  Mallas Cúmulo de Esferas │
                     │   (anime_sky_2d.gdshader) │   │ (ghibli_cloud_mesh.shader)│
                     │   + AnimeSky2DAdapter     │   │   + GhibliCloudMesh       │
                     └─────────────┬─────────────┘   └─────────────┬─────────────┘
                                   │                               │
                                   └───────────────┬───────────────┘
                                                   │
                                                   ▼
                                   ┌───────────────────────────────┐
                                   │   Escena Real Forest Level    │
                                   │    (Terreno, Pinos, Clavat)   │
                                   └───────────────────────────────┘
```

### Opción A: Shader de Cielo Anime 2D
- **Shader (`anime_sky_2d.gdshader`)**:
  - Gradiente vertical estilizado (azul cielo puro o naranja cálido).
  - Dos capas de cúmulos de nubes generadas mediante `FastNoiseLite` / `NoiseTexture2D` con corte `smoothstep` estricto que elimina el ruido difuso y crea bordes de dibujo animado.
  - Sombreado interno en 2 tonos cel-shading: blanco crema para la cara iluminada por el sol y sombra azul pastel/lavanda para la base.
- **Adaptador (`AnimeSky2DAdapter`)**: Nodo `WorldEnvironment` `@tool` con presets `DAY` y `SUNSET`.

### Opción B: Cúmulos 3D de Mallas Cel-Shaded (Técnica Lightning Boy Studio)
- **Generador de Malla (`GhibliCloudMesh`)**:
  - `Node3D` que agrupa un racimo de esferas 3D (`SphereMesh`) con radios y posiciones calculadas para formar siluetas de cúmulos gigantes (torres y cúmulos algodonosos).
  - Cada cúmulo expone su centro de gravedad para el cálculo de normales unificadas.
- **Shader de Malla (`ghibli_cloud_mesh.gdshader`)**:
  - `shader_type spatial; render_mode cull_back, depth_draw_opaque;`
  - Normales radiales unificadas: en lugar de la normal geométrica de cada esfera individual, calcula la normal apuntando desde el centro del racimo hacia afuera:
    `vec3 unified_normal = normalize(v_world_pos - u_cloud_center);`
    `NORMAL = mix(NORMAL, unified_normal, u_unify_factor);`
  - Deformación de vértices por función de ruido procedural para crear el contorno abultado de "coliflor".
  - Sombreado Toon/Cel de 3 bandas mediante rampa de color con bordes definidos.
  - Rim light suave en los bordes para separar las nubes del fondo celeste.

---

## 2. Archivos a Crear / Modificar

| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/shaders/sky/anime_sky_2d.gdshader` | Crear | Shader de cúpula celeste 2D con cúmulos cel-shaded procedurales |
| `game/src/adapters/anime_sky_2d_adapter.gd` | Crear | Adaptador `WorldEnvironment` `@tool` para la Opción A |
| `game/src/shaders/clouds/ghibli_cloud_mesh.gdshader` | Crear | Shader Spatial 3D de cúmulos con normales unificadas y cel-shading |
| `game/src/adapters/ghibli_cloud_mesh.gd` | Crear | Componente 3D para generar racimos de nubes con control de escala y presets |
| `game/src/scenes/sandbox_anime_sky_2d.tscn` / `.gd` | Crear | Escena sandbox dedicada para evaluar la Opción A sobre el bosque |
| `game/src/scenes/sandbox_ghibli_clouds_3d.tscn` / `.gd` | Crear | Escena sandbox dedicada para evaluar la Opción B sobre el bosque |
| `game/src/scenes/capture_clouds_comparison.gd` | Crear | Script para capturar screenshots automatizados de ambas opciones (Noon & Sunset) |
| `game/src/scenes/boot_selector.gd` | Modificar | Agregar botones `[ 5 ] Anime Sky 2D` y `[ 6 ] Ghibli Clouds 3D` |
| `game/tests/unit/test_ghibli_clouds_comparison.gd` | Crear | Pruebas unitarias automatizadas para ambas opciones |
| `docs/contexto_proyecto.md` | Modificar | Registrar la especificación 30 y actualizar la Matriz Canónica |

---

## 3. Contratos, Modelos e Interfaces

### Presets de Color Compartidos
Ambas opciones compartirán la misma paleta cromática para una comparativa 1:1 justa:
- **Día (Noon)**:
  - Cielo: Cenit `Color(0.12, 0.42, 0.85)`, Horizonte `Color(0.55, 0.78, 0.95)`
  - Nube Luz: `Color(1.0, 1.0, 1.0)`
  - Nube Sombra: `Color(0.68, 0.76, 0.88)` (Lavanda pastel)
- **Atardecer (Sunset)**:
  - Cielo: Cenit `Color(0.35, 0.22, 0.55)`, Horizonte `Color(0.95, 0.55, 0.28)`
  - Nube Luz: `Color(1.0, 0.82, 0.58)` (Dorado cálido)
  - Nube Sombra: `Color(0.48, 0.32, 0.52)` (Púrpura crepuscular)

---

## 4. Estrategia de Pruebas y Mocks

- **Mocks / Fakes**: No se requieren fakes complejos ya que son adaptadores y shaders 3D; se verificará la instanciación segura y el paso de parámetros en modo headless sin SceneTree gráfico.
- **Pruebas Unitarias (`test_ghibli_clouds_comparison.gd`)**:
  - `test_anime_sky_2d_adapter_initialization_and_presets()`: Verifica la aplicación de presets día/atardecer y actualización de uniforms.
  - `test_ghibli_cloud_mesh_builds_clusters_and_computes_center()`: Verifica que el generador de nubes 3D construya las esferas del racimo y calcule el centro de gravedad.
  - `test_both_sandbox_scenes_instantiate_safely()`: Instanciación limpia en headless sin dependencias huérfanas.
- **Verificación Visual**:
  - Ejecución de `capture_clouds_comparison.gd` para producir las 4 capturas finales y presentarlas en el chat.

---

## 5. Riesgos y Consideraciones Técnicas
- **Draw Calls**: La Opción B usará pocas esferas combinadas en una sola malla o MultiMesh por cúmulo para no impactar el rendimiento.
- **Transparencia / Orden de Dibujo**: Los cúmulos 3D de la Opción B se dibujan como geometría opaca (`render_mode depth_draw_opaque`) con borde cel-shaded para evitar artefactos de ordenamiento alfa.
