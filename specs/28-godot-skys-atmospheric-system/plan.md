# Plan Técnico: Sistema de Cielo Atmosférico y Nubes Estilizadas (GodotSkys)

**Feature**: `28-godot-skys-atmospheric-system`  
**Estado**: Completado  
**Arquitectura**: Clean Architecture / Ports & Adapters / Editor-First  

---

## 1. Arquitectura y Componentes

```mermaid
graph TD
    subgraph Dominio_Core ["Dominio Core Puro (RefCounted)"]
        GSC["GodotSkyCore\n- day_night_mix\n- cloud_density, cloud_depth\n- wind_speed\n- apply_painted_valley_preset()\n- select_cloud_preset()"]
    end

    subgraph Adaptadores ["Adaptadores Godot (SceneTree & Shaders)"]
        GSA["GodotSkyAdapter (WorldEnvironment @tool)\n- Expone @export_group para Inspector\n- Asigna godot_sky.gdshader\n- Vincula Textures: clouds_01..07.tres\n- Sincroniza uniformes del ShaderMaterial"]
        SBS["SandboxSky (Node3D)\n- Cámara Orbital 360°\n- HUD Responsive\n- Atajos [1-4], [C], [D], [ESC]"]
        BS["BootSelector (Control)\n- Botón 4: Sandbox Cielo y Nubes"]
    end

    subgraph Shaders_Textures ["Recursos Visuales"]
        SH["godot_sky.gdshader (Canvas / Sky Shader)"]
        TX["clouds_01.tres ... clouds_07.tres (NoiseTexture2D)"]
    end

    GSA --> GSC
    GSA --> SH
    GSA --> TX
    SBS --> GSA
    BS --> SBS
```

---

## 2. Archivos Afectados y Creados

### Nuevos Componentes:
1. `game/src/core/sky/godot_sky_core.gd`: Lógica matemática y presets lumínicos puros sin nodos.
2. `game/src/adapters/godot_sky_adapter.gd`: Adaptador `WorldEnvironment` `@tool` con live preview en el editor de Godot.
3. `game/src/shaders/sky/godot_sky.gdshader`: Shader estilizado de cielo y nubes procedurales.
4. `game/assets/textures/clouds/clouds_01.tres` ... `clouds_07.tres`: Texturas de ruido optimizadas.
5. `game/src/scenes/sandbox_sky.tscn` y `game/src/scenes/sandbox_sky.gd`: Escena 3D interactiva de pruebas.
6. `game/tests/unit/test_godot_sky.gd`: Suite de pruebas unitarias headless.

### Componentes Modificados:
1. `game/src/scenes/boot_selector.gd`: Adición del botón 4 `[ 4 ] ☁️ Sandbox Cielo y Nubes (GodotSkys)`, constantes de ruta y ciclo de foco cuádruple.
2. `game/tests/unit/test_boot_selector.gd`: Aserción de existencia del botón de cielo y navegación.
3. `docs/contexto_proyecto.md`: Inclusión en la Matriz Canónica (Sección 4.2) y registro en Sección 5.

---

## 3. Estrategia de Verificación y Testing

1. **Unit Testing (`test_godot_sky.gd`)**:
   - Validación de inicialización y defaults de `GodotSkyCore`.
   - Modificación y clamping de parámetros (día/noche, densidad, nubes 1-7).
   - Verificación de los 4 presets de Painted Valley (`Noon`, `Afternoon`, `Golden Hour`, `Sunset`).
   - Instanciación headless de `GodotSkyAdapter` asegurando que no produce errores ni cuelgues al instanciar y configurar sin display físico.
   - Verificación de setters exportados y actualización de uniformes en el `ShaderMaterial`.
2. **Suite Global (`.\test.cmd`)**:
   - Ejecución de la suite completa de pruebas para garantizar paridad y cero regresiones.
