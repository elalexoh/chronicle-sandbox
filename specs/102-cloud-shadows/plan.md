# Plan Técnico: Sombras de Nubes en Movimiento sobre el Bosque

- **Spec Asociada**: `specs/102-cloud-shadows/spec.md`
- **Fecha**: 2026-11-19

## 1. Arquitectura y Diseño de Solución

La solución separa la matemática pura de desplazamiento y envoltura toroidal del adaptador 3D `@tool`:

1. **Núcleo Puro (`CloudShadowCore` en `src/core/environment/`)**:
   - Clase `RefCounted` sin dependencias de `SceneTree`.
   - Resuelve el vector de dirección 2D (`resolve_direction_xz`) a partir de `WindControllerCore` (`wind_direction`) o de un ángulo manual (`cloud_direction_degrees`), con fallback seguro ante vectores nulos.
   - Calcula el siguiente paso de posición en el plano `XZ` (`step_position_xz`) con envoltorio toroidal continuo (`wrapf` en `[-wrap_extent, +wrap_extent]`).

2. **Proyector 3D Editor-First (`GodotCloudShadowCaster` en `src/adapters/props/`)**:
   - Nodo `@tool` (`Node3D`) sin colisiones físicas.
   - Genera mallas internas con `cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY`, invisibles para la cámara pero proyectando sombras reales de `DirectionalLight3D` sobre suelo, pasto, árboles, rocas y personaje.
   - Soporta 3 siluetas (`Nube Lobulada` compuesta de varios lóbulos orgánicos, `Elipse` y `Disco`) y un gizmo translúcido visible **únicamente en el editor** (`Engine.is_editor_hint()`).

3. **Orquestación en `ForestLevel` (`levels/forest/forest_level.gd` y `.tscn`)**:
   - Expone `@export_group("Sombras de Nubes")` con setters reactivos (`@tool`) para Live Preview de altura, escala global, visibilidad, velocidad y dirección.
   - En ejecución (`not Engine.is_editor_hint()`), avanza suavemente cada `GodotCloudShadowCaster` en `_process(delta)` mediante `step_cloud_shadows(delta)`.
   - Se colocan 3 nubes iniciales (`CloudShadow_1`..`3`) en `forest_level.tscn` listas para ajustar o duplicar.

## 2. Archivos a Crear / Modificar

| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/environment/cloud_shadow_core.gd` | Crear | Lógica pura `RefCounted`: resolución de dirección y deriva con wrap toroidal `XZ`. |
| `game/src/adapters/props/godot_cloud_shadow_caster.gd` | Crear | Proyector `@tool` con mallas `SHADOWS_ONLY` (lobulada/elipse/disco) y gizmo solo de editor. |
| `game/levels/forest/forest_level.gd` | Modificar | `@export_group("Sombras de Nubes")`, sincronización `@tool` y actualización en `_process(delta)`. |
| `game/levels/forest/forest_level.tscn` | Modificar | Instanciar 3 nodos `GodotCloudShadowCaster` iniciales sobre el bosque. |
| `game/tests/unit/test_cloud_shadows.gd` | Crear | Suite unitaria headless para `CloudShadowCore`, `GodotCloudShadowCaster` y `ForestLevel`. |
| `docs/contexto_proyecto.md` | Modificar | Actualizar Matriz Canónica e historial `102-cloud-shadows`. |

## 3. Contratos, Modelos e Interfaces

### `CloudShadowCore` (`class_name CloudShadowCore extends RefCounted`)
- `static func resolve_direction_xz(follow_wind: bool, wind_dir_3d: Vector3, manual_degrees: float) -> Vector2`
- `static func step_position_xz(current_xz: Vector2, direction_xz: Vector2, speed: float, delta: float, wrap_extent: float) -> Vector2`

### `GodotCloudShadowCaster` (`@tool class_name GodotCloudShadowCaster extends Node3D`)
- `enum CloudShape { LOBED = 0, ELLIPSE = 1, DISC = 2 }`
- `@export var cloud_shape: CloudShape`, `size_xz: Vector2`, `speed_multiplier: float`, `enabled: bool`, `show_editor_gizmo: bool`.
- `func apply_global_settings(global_enabled: bool, altitude_y: float, global_scale: float) -> void`

## 4. Estrategia de Pruebas y Mocks (Obligatorio)
- **Casos de prueba unitarios (`game/tests/unit/test_cloud_shadows.gd`)**:
  1. `resolve_direction_xz`: sigue viento cuando `follow_wind = true`, usa ángulo manual cuando `false`, y hace fallback seguro ante `Vector3.ZERO`.
  2. `step_position_xz`: avanza linealmente, envuelve al cruzar `+wrap_extent` y `-wrap_extent`, y maneja `speed == 0` o `wrap_extent <= 0`.
  3. `GodotCloudShadowCaster`: todas sus mallas de sombra tienen `SHADOW_CASTING_SETTING_SHADOWS_ONLY`, el gizmo no proyecta sombras ni es visible fuera del editor, y no existen cuerpos de colisión.
  4. `ForestLevel`: `sync_cloud_shadows()` y `step_cloud_shadows(delta)` actualizan altura, visibilidad, escala y desplazamiento de los nodos en headless sin fugas.
- **Verificación**: Ejecutar `.\test.cmd` tras la implementación.

## 5. Riesgos y Consideraciones Técnicas
- **Rango de sombras de `DirectionalLight3D`**: `forest_level.tscn` ya usa `directional_shadow_pancake_size = 400.0`, por lo que nubes a `Y = 18.0 m` proyectan sombra correctamente sobre todo el bosque sin recortarse por el plano cercano de sombra.
- **Limpieza en Editor (`@tool`)**: Los nodos internos de malla y gizmo se crean sin asignar `owner`, evitando serializar subnodos internos en `forest_level.tscn`.
