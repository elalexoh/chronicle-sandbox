# Plan Técnico: Showroom de Animaciones Editable en Editor (Editor-First & Designer-Friendly)

- **ID**: `59-editor-friendly-animation-showroom`
- **Fase SDD**: Plan (Fase 2)
- **Fecha**: 2026-11-15

---

## 1. Arquitectura Técnica y Objetivos

El objetivo es transformar [animation_showroom_level.tscn](file:///e:/www/Deeply/clone-ffcc/game/src/scenes/showroom/animation_showroom_level.tscn) y [animation_showroom_level.gd](file:///e:/www/Deeply/clone-ffcc/game/src/scenes/showroom/animation_showroom_level.gd) para cumplir cabalmente con la regla **Editor-First & Designer-Friendly Architecture** de [AGENTS.md](file:///e:/www/Deeply/clone-ffcc/.agents/AGENTS.md).

```mermaid
flowchart TD
    subgraph Editor3D ["Godot 3D Editor Viewport (@tool)"]
        SceneRoot["AnimationShowroomLevel (@tool)"]
        WorldEnv["WorldEnvironment (ProceduralSky)"]
        Sun["DirectionalLight3D ('ShowroomSun')"]
        Platform["MeshInstance3D ('ShowroomPlatform')"]
        ColBody["StaticBody3D ('PlatformStaticBody')"]
        Player["GodotPlayerController ('ShowroomPlayer')"]
        Camera["Camera3D ('ShowroomOrbitCamera')"]
        HUD["CanvasLayer ('ShowroomHUD')"]
    end

    SceneRoot --> WorldEnv
    SceneRoot --> Sun
    SceneRoot --> Platform
    Platform --> ColBody
    SceneRoot --> Player
    SceneRoot --> Camera
    SceneRoot --> HUD

    subgraph InspectorProps ["Inspector (@export)"]
        P1["@export_group('Platform')\nradius, height, color"]
        P2["@export_group('Lighting & Environment')\nsun_energy, sun_color, ambient_energy"]
        P3["@export_group('Player Model')\ndefault_model_index"]
    end

    InspectorProps -.->|Reactive Setters| SceneRoot
```

---

## 2. Cambios en la Escena Declarativa (`animation_showroom_level.tscn`)

La escena `.tscn` pasa de tener 6 líneas con solo el nodo raíz a contener el árbol de nodos 3D completo y serializado:
1. `AnimationShowroomLevel` (`Node3D`): Nodo raíz con el script en modo `@tool`.
2. `ShowroomWorldEnvironment` (`WorldEnvironment`): Con recurso `Environment` y `ProceduralSkyMaterial` precargados.
3. `ShowroomSun` (`DirectionalLight3D`): Con rotación (-45°, 35°, 0°), sombras activadas y luz solar cálida.
4. `ShowroomPlatform` (`MeshInstance3D`): Con recurso `CylinderMesh` (radio 6.0, altura 0.4) y `StandardMaterial3D` verde bosque (`Color(0.24, 0.52, 0.28)`).
5. `PlatformStaticBody` (`StaticBody3D`) y `PlatformCollisionShape` (`CollisionShape3D`): Con `CylinderShape3D` sincronizado.
6. `ShowroomPlayer` (`CharacterBody3D`): Con script `GodotPlayerController` apuntando a `Durazno_Walking.fbx` y modo cinemático anclado.
7. `ShowroomOrbitCamera` (`Camera3D`): Con posición y FOV (42.0°) orientados al centro.
8. `ShowroomHUD` (`CanvasLayer`): Contenedor de la interfaz de usuario para tiempo de ejecución.

---

## 3. Refactorización del Script (`animation_showroom_level.gd`)

### 3.1. Modo `@tool` y Guardas de Entorno
```gdscript
@tool
class_name AnimationShowroomLevel
extends Node3D
```
- En `_ready()`:
  - Si `Engine.is_editor_hint()`: Solo inicializa la apariencia visual básica (aplica parámetros exportados a la malla, luz y modelo) y **omite** la creación de lógica de input de juego, cámara y bucles de HUD interactivos.
  - Si NO es editor hint (runtime): Inicializa `_camera_core`, conecta las señales del HUD y arranca la lógica normal de juego.
- En `_process()` y `_unhandled_input()`:
  - `if Engine.is_editor_hint(): return` para garantizar cero interferencias con el flujo de trabajo del editor.

### 3.2. Parámetros `@export` con Setters Reactivos
- `@export_group("Platform")`:
  - `platform_radius: float = 6.0: set = _set_platform_radius`
  - `platform_height: float = 0.4: set = _set_platform_height`
  - `platform_color: Color = Color(0.24, 0.52, 0.28): set = _set_platform_color`
- `@export_group("Lighting & Environment")`:
  - `sun_energy: float = 1.25: set = _set_sun_energy`
  - `sun_color: Color = Color(1.0, 0.96, 0.88): set = _set_sun_color`
  - `ambient_energy: float = 0.85: set = _set_ambient_energy`
- `@export_group("Player Model")`:
  - `default_model_index: int = 0: set = _set_default_model_index`

Cada setter comprueba si los nodos existen en el árbol (`get_node_or_null`) y actualiza inmediatamente las propiedades (`mesh.top_radius`, `material_override.albedo_color`, `light_energy`, etc.), permitiendo que el diseñador vea cambios en tiempo real en la ventana 3D.

### 3.3. Resolución Segura de Nodos Hijos (Zero-Duplication)
En lugar de instanciar con `WorldEnvironment.new()` o `MeshInstance3D.new()` en cada `_ready()`, el script busca los nodos existentes en el árbol (`get_node_or_null`). Si no existieran (fallback defensivo), los crea. Si ya existen en `.tscn`, los reutiliza directamente.

---

## 4. Archivos Afectados

1. [game/src/scenes/showroom/animation_showroom_level.tscn](file:///e:/www/Deeply/clone-ffcc/game/src/scenes/showroom/animation_showroom_level.tscn): Re-autoría declarativa con los nodos 3D, entorno, plataforma, sol y cámara.
2. [game/src/scenes/showroom/animation_showroom_level.gd](file:///e:/www/Deeply/clone-ffcc/game/src/scenes/showroom/animation_showroom_level.gd): Modo `@tool`, `@export_group` tipados, setters reactivos y desacople de lógica editor vs runtime.
3. [game/tests/unit/test_animation_showroom.gd](file:///e:/www/Deeply/clone-ffcc/game/tests/unit/test_animation_showroom.gd): Actualización de tests unitarios para verificar la presencia de los nodos de la escena `.tscn`, la reactividad de los setters `@tool` y la persistencia de los controles runtime.
4. [docs/contexto_proyecto.md](file:///e:/www/Deeply/clone-ffcc/docs/contexto_proyecto.md): Actualización de la Matriz Canónica y Roadmap.

---

## 5. Estrategia de Verificación

1. **Pruebas Automatizadas**:
   - `.\test.cmd` para verificar la suite completa de tests de Godot en modo headless.
   - Tests específicos que verifiquen:
     - Instanciación de `animation_showroom_level.tscn` sin errores de parseo.
     - Presencia de nodos declarativos: `ShowroomWorldEnvironment`, `ShowroomSun`, `ShowroomPlatform`, `PlatformStaticBody`, `ShowroomPlayer`, `ShowroomOrbitCamera`.
     - Modificación de `platform_radius`, `platform_color` y `sun_energy` reflejadas en las propiedades de los nodos hijos.
     - Operatividad en runtime (órbita, botones de HUD, cambio de modelo y caminata).
2. **Cero regresiones**: Mantener 282/282 tests pasando o más.
