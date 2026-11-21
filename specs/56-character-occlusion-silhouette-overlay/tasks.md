# Tareas: Shader y Pase de Oclusión / Silueta X-Ray del Personaje

- **Spec**: `specs/56-character-occlusion-silhouette-overlay/spec.md`
- **Plan**: `specs/56-character-occlusion-silhouette-overlay/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Preparación, Shader y Configuración
- [x] **T01**: Crear el shader espacial `game/assets/shaders/occlusion_silhouette.gdshader` con `render_mode unshaded, depth_test_disabled, blend_mix, cull_back`, uniformes de color blanco puro (`silhouette_color`), sesgo (`occlusion_bias` = 0.85m para eliminar auto-oclusión en perfil e inclinaciones), umbral de altura local (`min_silhouette_height` = 0.35m para filtrar pasto del suelo), `character_root_y`, habilitador (`silhouette_enabled = false` por defecto para evitar bugs en gameplay) y lectura de `depth_texture` con reconstrucción de profundidad lineal en vista y descarte condicional.
- [x] **T02**: Actualizar `game/src/core/character_visual_config.gd` agregando las propiedades de configuración `silhouette_enabled`, `silhouette_color`, `silhouette_occlusion_bias`, `silhouette_min_height` y `silhouette_shader_path`.

## Fase 2: Implementación en Adaptadores Visuales y Controller
- [x] **T03**: Modificar `game/src/adapters/godot_character_visual_adapter.gd` para inicializar el `_silhouette_material`, asignarlo como `next_pass` en los materiales del rig del personaje en `_apply_retro_shader_to_hierarchy`, en las mallas de armas en `_build_sword_and_shield_meshes`, actualizar dinámicamente `character_root_y` en `apply_blob_shadow` y mantenerlo tras llamadas a `switch_model`. Exponer métodos `get_silhouette_material()`, `set_silhouette_enabled()`, `is_silhouette_enabled()`, `set_silhouette_color()`, `get_silhouette_color()`, `set_silhouette_occlusion_bias()`, `get_silhouette_occlusion_bias()`, `set_silhouette_min_height()` y `get_silhouette_min_height()`.
- [x] **T04**: Modificar `game/src/adapters/godot_player_controller.gd` exponiendo el grupo `@export_group("Occlusion Silhouette")` con `@export var silhouette_enabled: bool`, `@export var silhouette_color: Color`, `@export var silhouette_occlusion_bias: float` y `@export var silhouette_min_height: float` con setters reactivos que sincronicen en caliente con `_visual_adapter`.

## Fase 3: Pruebas Unitarias, Integración y Cierre
- [x] **T05**: Crear la suite de pruebas unitarias `game/tests/unit/test_character_occlusion_silhouette.gd` cubriendo:
  - Valores por defecto y reactividad en `CharacterVisualConfig` (incluyendo `min_silhouette_height` y `occlusion_bias`).
  - Creación y parámetros de `ShaderMaterial` en `GodotCharacterVisualAdapter`.
  - Asignación de `next_pass` en mallas de cuerpo y arma (`ExecutionerPSXWeapon` y procedural).
  - Preservación de `next_pass` tras cambio de modelo en `switch_model`.
  - Propagación de propiedades `@export` desde `GodotPlayerController`.
- [x] **T06**: Ejecutar suite completa con `.\test.cmd`, verificar cero regresiones (269 pruebas pasando en verde) y registrar la especificación 56 y el nuevo shader en `docs/contexto_proyecto.md`.
