# Tareas: Orquestación Universal de Magia, VFX Idénticos entre Escenas, Orientación Dinámica al Glifo y Tutorial Infinito

- **Spec**: `specs/35-scene-agnostic-magic-vfx-and-targeting/spec.md`
- **Plan**: `specs/35-scene-agnostic-magic-vfx-and-targeting/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

---

## Fase 1: Magia Infinita y Orientación Corporal hacia el Glifo
- [x] **T01**: Implementar soporte de `infinite_magicite: bool = true` en `InventoryCore` (`game/src/core/loot/inventory_core.gd`) para que en modo de desarrollo no se agoten las esferas mágicas.
- [x] **T02**: Implementar en `GodotPlayerController` (`game/src/adapters/godot_player_controller.gd`) la orientación corporal continua hacia el centro del Target Ring mientras se canaliza magia (`Face Target Ring`).

## Fase 2: Potenciación y Contraste de los Modos de Visibilidad de Glifo
- [x] **T03**: Ajustar `GodotMagicVisualAdapter` (`game/src/adapters/godot_magic_visual_adapter.gd`) para que los modos de visibilidad sean hiper-diferenciados:
  - `OVERLAY`: `render_priority = 12` y sin test de profundidad.
  - `LEVITATING`: Elevación clara de `0.60m` con oscilación senoidal visible de `0.09m`.
  - `LIGHT_BEAM`: Columna cilíndrica vertical de `3.6m` con emisión aditiva intensa de luz celeste/dorada (`blend_mode = BLEND_MODE_ADD`, alpha 0.45).
  - `ALL_COMBINED`: Fusión total simultánea.

## Fase 3: Paridad Total de Magia en el Tutorial (`main.gd`) y Menú Clásico
- [x] **T04**: Integrar `GodotMagicVisualAdapter` en `main.gd` (`game/src/scenes/main.gd`), conectando el bucle de sincronización del anillo activo, ring locks y VFX de detonación idénticos al Bosque.
- [x] **T05**: Actualizar el menú de configuración de `main.gd` para incluir la opción interactiva `Visibilidad del Glifo` exactamente igual que en `forest_level.gd`.
- [x] **T06**: Implementar el reinicio en bucle del Tutorial en `main.gd`: al abrir y cruzar la puerta norte del Stage 5 (Altar), transportar suavemente al jugador de regreso al Stage 1.

## Fase 4: Pruebas Automatizadas y Verificación
- [x] **T07**: Actualizar y ampliar las suites de pruebas unitarias (`test_magic_target_ring.gd`, `test_tutorial_main_scene.gd`) cubriendo magia infinita, encarado hacia el anillo y paridad del tutorial.
- [x] **T08**: Ejecutar `.\test.cmd`, validar que los 186 tests pasen en verde al 100% y actualizar `docs/contexto_proyecto.md`.
