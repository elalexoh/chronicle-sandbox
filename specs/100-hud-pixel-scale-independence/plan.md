# Plan Técnico: Independencia de Escala del HUD respecto al Pixelado 3D

- **Spec Asociada**: `specs/100-hud-pixel-scale-independence/spec.md`
- **Fecha**: 2026-11-20

## 1. Arquitectura y Diseño de Solución
Para evitar duplicar lógica de resolución de viewport entre `GodotPlayerController` y `GodotWyvernBoss`, se introduce un helper estático compartido en la capa de adaptadores UI: `HudViewportHostHelper` (`game/src/adapters/ui/hud_viewport_host_helper.gd`).

### Flujo de Resolución de Anfitrión (`resolve_hud_host`)
1. Partiendo de `owner_node`, recorre su cadena de ancestros (`get_parent()`).
2. Cada vez que encuentra un `SubViewport` (que no sea `Window`), busca su contenedor `SubViewportContainer` (o el propio `SubViewport`) y toma el padre de dicho contenedor como candidato anfitrión externo (`outer_host`).
3. Al llegar al `Window` raíz o `null`, si encontró al menos un `SubViewport` intermedio y `outer_host != null`, devuelve `outer_host` (por ejemplo, `HubLevel`, `ForestLevel` o `TutorialLevel`).
4. Si no hay ningún `SubViewport` intermedio (escena sin pixelado o test aislado), devuelve `owner_node` como fallback.

### Flujo de Adjunto y Limpieza (`attach_hud_layer` / `detach_hud_layer`)
- `attach_hud_layer(owner_node: Node, hud_layer: CanvasLayer) -> Node`: resuelve `host := resolve_hud_host(owner_node)`. Si `hud_layer.get_parent() != host`, lo re-adjunta a `host`.
- `detach_hud_layer(hud_layer: CanvasLayer) -> void`: si `is_instance_valid(hud_layer)`, lo desvincula de su padre si tiene uno y llama a `queue_free()`.
- En `GodotPlayerController._exit_tree()` y `GodotWyvernBoss._exit_tree()`, se llama a `HudViewportHostHelper.detach_hud_layer(...)` y se limpian las referencias (`null`) para evitar nodos huérfanos y fugas de memoria.

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/adapters/ui/hud_viewport_host_helper.gd` | Crear | Helper estático `HudViewportHostHelper` para resolver el anfitrión fuera de `SubViewport`, adjuntar y limpiar `CanvasLayer`s |
| `game/src/adapters/godot_player_controller.gd` | Modificar | Usar `HudViewportHostHelper.attach_hud_layer` en `_ensure_player_hp_hud()` y limpiar `_player_hp_hud` en `_exit_tree()` |
| `game/src/adapters/boss/godot_wyvern_boss.gd` | Modificar | Usar `HudViewportHostHelper.attach_hud_layer` en `_ensure_health_bar()` y `_ensure_reset_debug_label()`, y limpiar en `_exit_tree()` |
| `game/tests/unit/test_hud_pixel_scale_independence.gd` | Crear | Suite de pruebas unitarias cubriendo RN-01..RN-04, `SubViewport` anidados y limpieza sin fugas |
| `game/tests/run_tests.gd` | Modificar | Registrar `test_hud_pixel_scale_independence.gd` en el runner |
| `docs/contexto_proyecto.md` | Modificar | Documentar `100-hud-pixel-scale-independence` y actualizar la Matriz Canónica |

## 3. Contratos, Modelos e Interfaces
```gdscript
class_name HudViewportHostHelper
extends RefCounted

static func resolve_hud_host(owner_node: Node) -> Node
static func attach_hud_layer(owner_node: Node, hud_layer: CanvasLayer) -> Node
static func detach_hud_layer(hud_layer: CanvasLayer) -> void
```

## 4. Estrategia de Pruebas y Mocks
- **Fakes / Escenario de Prueba**: Construcción programática en test headless de una jerarquía `Root -> SubViewportContainer (stretch_shrink = 4) -> SubViewport -> World -> Entity`, además de un escenario con `SubViewport` anidados y un escenario sin `SubViewport`.
- **Casos de prueba unitarios**:
  1. `resolve_hud_host` devuelve el padre del `SubViewportContainer` cuando la entidad está dentro de un `SubViewport`.
  2. `resolve_hud_host` maneja `SubViewport` anidados devolviendo el anfitrión más externo.
  3. `resolve_hud_host` devuelve la propia entidad cuando no hay `SubViewport`.
  4. `GodotPlayerController` dentro de `SubViewportContainer` (`stretch_shrink = 4`) adjunta `GodotPlayerHealthHud` fuera del `SubViewport` y lo libera al hacer `remove_child` / `queue_free`.
  5. `GodotWyvernBoss` dentro de `SubViewportContainer` adjunta `GodotBossHealthBar` fuera del `SubViewport` y lo libera al salir del árbol.
- **Verificación**: Ejecución completa de `.\test.cmd` con `0 failed`.

## 5. Riesgos y Consideraciones Técnicas
- En Godot 4, `CanvasLayer` dentro de `Window` raíz hereda el escalado `canvas_items` (`1280×720`) de `project.godot`, garantizando paridad visual con `HubHUD`, `ForestHUD` y `DebugHud`.
- Si una entidad se instancia antes de entrar al `SceneTree` y llama a `_ensure_*`, se adjuntará cuando entre al árbol (`_ready()`), donde `resolve_hud_host` ya tiene acceso completo a los ancestros.
