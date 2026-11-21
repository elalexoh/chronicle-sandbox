# Plan de Implementación: Sala de Pruebas Toon Hatching Shader (Blanco y Negro)

- **ID**: `84-toon-hatching-shader-sandbox`
- **Spec**: [spec.md](file:///e:/www/Deeply/clone-ffcc/specs/84-toon-hatching-shader-sandbox/spec.md)
- **Fecha**: 2026-11-16

## 1. Arquitectura Técnica y Diseño

### 1.1 Lógica Core Pura (`game/src/core/shaders/toon_hatching_sandbox_core.gd`)
- Clase `ToonHatchingSandboxCore` que extiende `RefCounted`:
  - Gestiona el estado determinista de rotación del cubo (`cube_rotation: Vector3`) y la órbita esférica de la luz (`light_yaw: float`, `light_pitch: float`, `light_orbit_radius: float`).
  - `step_rotation(left_stick: Vector2, right_stick: Vector2, dt: float) -> void`:
    - Aplica deadzone (`0.12`).
    - Incrementa `cube_rotation.y` (yaw) con `left_stick.x` y `cube_rotation.x` (pitch) con `left_stick.y`.
    - Incrementa `light_yaw` con `right_stick.x` y `light_pitch` con `right_stick.y` (clampeado entre `deg_to_rad(-85.0)` y `deg_to_rad(85.0)`).
  - `get_light_position() -> Vector3`: Calcula la posición orbital 3D de la fuente de luz a partir de `light_yaw`, `light_pitch` y `light_orbit_radius`.
  - `get_light_direction() -> Vector3`: Vector unitario desde la posición de la luz hacia el origen `(0, 0, 0)`.
  - `reset() -> void`: Restaura los ángulos iniciales por defecto.

### 1.2 Shader Spatial (`game/assets/shaders/toon_hatching.gdshader`)
- Basado en *Toon Hatching Shader* (CaptainProton42 / GodotShaders) adaptado a **Godot 4.x** y estilizado en **blanco y negro**:
  - **Coordenadas Triplanares**:
    - Calculadas en `vertex()` en espacio local del objeto (`use_local_triplanar = true` por defecto) o espacio de mundo (`MODEL_MATRIX`), garantizando que las líneas de hatching permanezcan adheridas a las caras del cubo cuando éste rota.
  - **Cálculo Toon y Bandas (`light()`)**:
    - `NdotL` con `wrap` y `steepness`.
    - Cuantización en `cuts` niveles discretos (`floor(diffuse_amount * float(cuts)) / float(cuts)`).
  - **Generación de Hatching / Cross-Hatching en Blanco y Negro**:
    - En la banda completamente iluminada: color `paper_color` (blanco puro).
    - En bandas intermedias de sombra:
      - Nivel 1 (sombra suave): líneas paralelas en ángulo `hatch_angle_deg` (`45°`).
      - Nivel 2 (sombra media): cross-hatching sumando líneas perpendiculares (`hatch_angle_deg + 90°`).
      - Nivel 3 (sombra profunda): cross-hatching denso sumando trazo horizontal/vertical o mayor grosor de línea.
      - Nivel más oscuro (umbra): tinta sólida `ink_color` (si `darkest_solid_ink = true`) o cross-hatching triple.
    - Si `use_hatch_texture = true`, muestrea `hatch_texture` mediante proyección triplanar (`triplanar_texture`) y la combina con las bandas de sombra.
    - Soporte opcional para `use_rim` (borde de luz blanca o tinta) y `use_specular`.

### 1.3 Escena y Adaptador Editor-Friendly (`game/src/scenes/sandbox_toon_hatching.gd` y `.tscn`)
- `@tool` `class_name ToonHatchingSandbox` extiende `Node3D`:
  - **Nodos explícitos en el `.tscn` (Editor-First)**:
    - `WorldEnvironment`: Fondo oscuro neutro para resaltar el cubo en blanco y negro.
    - `Camera3D`: Apuntando al origen `(0, 0, 0)` desde `(0, 1.4, 4.2)`.
    - `HatchingCube` (`MeshInstance3D` con `BoxMesh` `1.8x1.8x1.8` y `ShaderMaterial` con `toon_hatching.gdshader`).
    - `LightRig` (`Node3D`):
      - `DirectionalLight3D`: Fuente de luz principal.
      - `LightIndicator` (`MeshInstance3D`): Esfera brillante + cono/línea apuntando hacia el cubo para visualizar el ángulo de incidencia.
    - `HUDLayer` (`CanvasLayer`): Panel informativo superior/inferior con ángulos actuales y guía de controles adaptativa (Gamepad / Teclado).
  - **Propiedades `@export` en el Inspector**:
    - `@export_group("Paleta Blanco y Negro")`: `paper_color`, `ink_color`.
    - `@export_group("Bandas Toon (Cuts & Wrap)")`: `cuts`, `wrap`, `steepness`, `use_attenuation`.
    - `@export_group("Patrón de Hatching")`: `hatch_scale`, `hatch_thickness`, `hatch_angle_deg`, `darkest_solid_ink`, `use_local_triplanar`, `triplanar_sharpness`, `use_hatch_texture`, `hatch_texture`.
    - `@export_group("Rim & Specular")`: `use_rim`, `rim_width`, `use_specular`, `specular_shininess`.
    - `@export_group("Controles de Rotación")`: `cube_rotation_speed`, `light_rotation_speed`, `light_orbit_radius`.

### 1.4 Integración con `BootSelector` y `CentralHubLevel`
- `game/src/scenes/boot_selector.gd`:
  - Constante `PATH_TOON_HATCHING_SANDBOX = "res://src/scenes/sandbox_toon_hatching.tscn"`.
  - Nuevo botón `_btn_toon_hatching` y atajo de teclado `[T]`.
- `game/levels/hub/hub_level.gd`:
  - Constante `PATH_TOON_HATCHING_SCENE = "res://src/scenes/sandbox_toon_hatching.tscn"`.
  - Quinto portal `toon_hatching` ("SALA TOON HATCHING") en `Vector3(6.5, 0.0, -6.5)`.

## 2. Estrategia de Pruebas Automatizadas
- `game/tests/unit/test_toon_hatching_sandbox.gd`:
  - Prueba del `ToonHatchingSandboxCore`: rotación del cubo con Stick Izquierdo, rotación orbital de la luz con Stick Derecho, deadzone, límites de pitch y `reset()`.
  - Prueba de la escena `sandbox_toon_hatching.tscn`: instanciación limpia, ausencia de suelo/paredes, presencia única de `HatchingCube` con `toon_hatching.gdshader`, `DirectionalLight3D` + `LightIndicator`, y sincronización reactiva de `@export` con los parámetros del `ShaderMaterial`.
- Actualización de `game/tests/unit/test_central_hub_level.gd` y `game/tests/unit/test_boot_selector.gd`.
