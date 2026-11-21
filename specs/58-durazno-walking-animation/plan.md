# Plan Técnico: Animación de Caminar de Durazno y Soporte de Locomoción

- **Spec Asociada**: `specs/58-durazno-walking-animation/spec.md`
- **Fecha**: 2026-11-15

## 1. Arquitectura y Diseño de Solución
El objetivo técnico es integrar de forma desacoplada la animación externa `Durazno_Walking.fbx` en el modelo humanoide Chibi `durazno_lowpoly_nohair.glb`, manteniendo el principio de **Clean Core** y la compatibilidad con los sistemas existentes:

```mermaid
flowchart TD
    subgraph Core["Core Puro (game/src/core/)"]
        CVC["CharacterVisualConfig\n(STATE_WALK, durazno paths)"]
        CVCore["CharacterVisualCore\n(15 FPS Stepped Quantization)"]
    end

    subgraph Adapters["Adaptadores (game/src/adapters/)"]
        GCVA["GodotCharacterVisualAdapter\n(_load_external_animations_if_present)"]
        FBX["Durazno_Walking.fbx\n(Mixamo Clip Extractor)"]
        AP["AnimationPlayer\n('Durazno_Walking' / Loop Linear)"]
    end

    subgraph Scenes["Escenas de Testeo (game/src/scenes/)"]
    SHOWROOM["AnimationShowroomLevel\n(Botón Walk + Cámara Orbital)"]
    GAME["ForestLevel / InicioLevel\n(Locomoción Jugable)"]
    end

    CVC --> CVCore
    CVCore --> GCVA
    FBX -->|"Instancia y Clona Clip"| GCVA
    GCVA --> AP
    GCVA --> SHOWROOM
    GCVA --> GAME
```

### Flujo de Datos
1. `CharacterVisualConfig` expone `STATE_WALK` y las rutas canónicas del modelo y animación de Durazno.
2. Al inicializar `GodotCharacterVisualAdapter` con el modelo de Durazno, `_load_external_animations_if_present()` detecta el FBX de caminata, extrae el clip Mixamo en memoria, ajusta `loop_mode = Animation.LOOP_LINEAR`, opcionalmente neutraliza cualquier desplazamiento de raíz indeseado en $X/Z$, y lo registra en el `AnimationPlayer` con `"Durazno_Walking"` y `"Walk"`.
3. `_resolve_clip_name(state_name)` mapea `STATE_WALK` y `STATE_RUN` priorizando `"Durazno_Walking"`.
4. `AnimationShowroomLevel` expone el botón `🚶 Caminar (Walk)` en la botonera de animaciones para pruebas inmediatas con rotación orbital 360° y zoom.
5. `GodotPlayerController` permite seleccionar el modelo de Durazno para probar la locomoción física a 60 Hz en el Bosque o Nivel Inicio.

---

## 2. Archivos a Crear / Modificar

| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/character_visual_config.gd` | Modificar | Agregar `const STATE_WALK: String = "WALK"` y rutas de recursos de Durazno. |
| `game/src/adapters/godot_character_visual_adapter.gd` | Modificar | Implementar extracción del clip FBX en `_load_external_animations_if_present()`, mapeo en `_resolve_clip_name()` y soporte `STATE_WALK`. |
| `game/src/scenes/showroom/animation_showroom_level.gd` | Modificar | Agregar botón de prueba para animación de Caminata / `STATE_WALK` con atajo directo. |
| `game/src/adapters/godot_player_controller.gd` | Modificar | Añadir selector `@export_enum` o soporte para alternar fácilmente a Durazno como avatar activo. |
| `game/tests/unit/test_durazno_walking_animation.gd` | Crear | Pruebas unitarias para validar `STATE_WALK`, resolución de clips y extracción de animación con dobles de prueba. |
| `docs/contexto_proyecto.md` | Modificar | Registrar la Spec 58 y actualizar la Matriz Canónica con el nuevo módulo y test. |

---

## 3. Contratos, Modelos e Interfaces

### `CharacterVisualConfig`
```gdscript
const STATE_WALK: String = "WALK"

var durazno_model_resource_path: String = "res://assets/models/characters/durazno/durazno_lowpoly_nohair.glb"
var durazno_walk_animation_path: String = "res://assets/models/characters/durazno/Durazno_Walking.fbx"
```

### Extracción de Animación en `GodotCharacterVisualAdapter`
```gdscript
# En _load_external_animations_if_present():
var is_durazno_model: bool = _config != null and _config.model_resource_path.to_lower().contains("durazno")
if is_durazno_model:
    _load_mixamo_animation_into_player(
        "res://assets/models/characters/durazno/Durazno_Walking.fbx",
        "Durazno_Walking",
        Animation.LOOP_LINEAR
    )
```

---

## 4. Estrategia de Pruebas y Mocks (Obligatorio)

- **Mocks / Fakes requeridos**:
  - `FakeAnimationPlayer`: Para verificar registro y consulta de nombres de clips sin dependencias externas pesadas.
  - `FakeCharacterVisual`: Doble de prueba existente que implementa `CharacterVisualPort`.
- **Casos de prueba unitarios (`test_durazno_walking_animation.gd`)**:
  - Verificar existencia y valor no nulo de `CharacterVisualConfig.STATE_WALK`.
  - Verificar que `_resolve_clip_name` resuelva `"Durazno_Walking"` cuando dicho clip está presente en la biblioteca de animaciones tanto para `STATE_WALK` como para `STATE_RUN`.
  - Verificar que el clip extraído de Mixamo se configure con `LOOP_LINEAR`.
  - Verificar robustez si el archivo FBX no existe o el AnimationPlayer está vacío (cero crash).
- **Verificación en el motor / Clean CLI**:
  - Ejecutar `.\test.cmd` en terminal y confirmar 100% de tests en verde con cero fugas de memoria.
  - Ejecutar Showroom (`animation_showroom_level.tscn`) para validación visual de la caminata con cámara orbital.

---

## 5. Riesgos y Consideraciones Técnicas
- **Compatibilidad de Rigs en Godot 4.x con FBX Mixamo**: Godot 4 importa FBX a través de ufbx. Al instanciar `Durazno_Walking.fbx`, las pistas de animación apuntan a nombres de huesos específicos (ej. `mixamorig:Hips`, `mixamorig:Spine`). Debemos verificar que la jerarquía de huesos de `durazno_lowpoly_nohair.glb` coincida con la del FBX para que las pistas afecten correctamente al modelo.
- **Root Motion**: Si el FBX contiene desplazamiento en $Z$ en `mixamorig:Hips`, se puede aislar o dejar fija la posición $X/Z$ para garantizar animación `In-Place`.
