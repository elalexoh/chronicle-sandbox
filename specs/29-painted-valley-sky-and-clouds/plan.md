# Plan Técnico: Cielo y Nubes de Painted Valley (Sky Shader Procedural)

**Feature**: `29-painted-valley-sky-and-clouds`  
**Estado**: Planificado  
**Arquitectura**: Clean Architecture / Ports & Adapters / Editor-First  

---

## 1. Arquitectura y Componentes

```mermaid
graph TD
    subgraph Dominio_Core ["Dominio Core Puro (RefCounted)"]
        PSC["PaintedSkyCore\n- KEYS (e=2, 11, 27, 50)\n- set_hour(hour: 12.0..20.4)\n- sun_direction, elevation\n- zenith, mid, horizon, glow\n- cloud_lit, mid, shade, under\n- apply_preset(0..3)"]
    end

    subgraph Adaptadores ["Adaptadores Godot (SceneTree & Shaders)"]
        PSA["PaintedSkyAdapter (WorldEnvironment @tool)\n- @export hour (12.0..20.4)\n- @export cloud_coverage, scale\n- ShaderMaterial con painted_sky.gdshader\n- Live Preview"]
        SBPS["SandboxPaintedSky (Node3D)\n- Cámara Orbital 360°\n- Slider/Atajos de Hora [← / →]\n- Presets [1-4]"]
        BS["BootSelector (Control)\n- Botón 5: Sandbox Painted Valley Sky"]
        FL["ForestLevel (Node3D @tool)\n- @export sky_mode (Native / GodotSkys / PaintedValley)"]
    end

    subgraph Shaders ["Shader de Cielo"]
        SH["painted_sky.gdshader (shader_type sky)\n- Gradiente tri-tonal continuo\n- Resplandor solar triple sd^6, sd^90, sd^1400\n- Nubes cúmulo analíticas con sombreado pictórico"]
    end

    PSA --> PSC
    PSA --> SH
    SBPS --> PSA
    BS --> SBPS
    FL -.-> PSA
```

---

## 2. Archivos Afectados y Creados

### Nuevos Componentes:
1. `game/src/core/sky/painted_sky_core.gd`: Lógica de claves horarias analíticas de `sky.js` y cálculo solar.
2. `game/src/adapters/painted_sky_adapter.gd`: Adaptador `WorldEnvironment` `@tool`.
3. `game/src/shaders/sky/painted_sky.gdshader`: Shader de cielo `shader_type sky` reproduciendo fielmente la iluminación y nubes de Painted Valley.
4. `game/src/scenes/sandbox_painted_sky.tscn` y `game/src/scenes/sandbox_painted_sky.gd`: Escena interactiva de pruebas.
5. `game/tests/unit/test_painted_sky.gd`: Suite de pruebas unitarias.

### Componentes Modificados:
1. `game/src/scenes/boot_selector.gd`: Botón 5 `[ 5 ] 🎨 Sandbox Cielo Painted Valley (Procedural)` y foco pentagonal.
2. `game/levels/forest/forest_level.gd`: Selector `@export` `sky_mode` para alternar entre Procedural Godot, GodotSkys y Painted Valley.
3. `game/tests/unit/test_boot_selector.gd`: Validación del botón 5.
4. `docs/contexto_proyecto.md`: Actualización de la Matriz Canónica y registro de Spec 29.

---

## 3. Estrategia de Pruebas

1. **Pruebas de Core (`PaintedSkyCore`)**:
   - Verificar interpolación horaria continua entre 12.0 y 20.4.
   - Validar que a las 12.0h la elevación solar sea ~64°-50° y a las 20.4h sea ~2° (Sunset).
   - Validar los 4 presets canónicos y su acotamiento ante entradas fuera de rango.
2. **Pruebas de Adaptador (`PaintedSkyAdapter`)**:
   - Comprobar que en modo headless el nodo se instancia, crea su `Environment`, asigna el `Sky` con `ShaderMaterial` y sincroniza uniformes sin colapsar.
3. **Pruebas de Integración y Regresión (`.\test.cmd`)**:
   - Asegurar que todas las suites anteriores (150 pruebas) sigan pasando al 100%.
