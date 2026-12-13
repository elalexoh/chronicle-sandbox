# Tareas: Revisión de Bugs de Gameplay, Puzzles, Animación y Pantalla Final (PoC)

- **Spec**: `specs/206-poc-dungeon-and-interaction-bugfixes/spec.md`
- **Plan**: `specs/206-poc-dungeon-and-interaction-bugfixes/plan.md`

## Lista de Tareas Secuenciales

- [x] **T01 (Blender + Visual):** Crear animación `Durazno_Carry_Walk` en `blender/durazno_animations.blend`, exportar a `durazno_combo_v2.glb`, añadir `STATE_CARRY_WALK` en `CharacterVisualConfig` / `CharacterVisualCore` y mapear en `GodotCharacterVisualAdapter` (Bug 1).
- [x] **T02 (Player Bloqueo):** Bloquear magia (Target Ring) y ataque melee en `GodotPlayerController` cuando `_is_carrying_object == true` (Bug 2).
- [x] **T03 (Zarza 2u + Target Ring):** Ajustar altura mínima `2.0u` de la zarza en `stage_03.tscn` y añadir `allow_target_ring_snap_on_top` configurable en `GodotElementalReceptor` + raycast iterativo en `GodotMagicVisualAdapter` (Bugs 3 y 5).
- [x] **T04 (Cajas Proximidad vs Agarre):** Quitar bloqueo de magia por proximidad (`_push_box_near` / `any_near`) en `GodotPushBoxOrchestrator` y `GodotPlayerController`, manteniendo el bloqueo solo al estar trabado/agarrando (`_push_box_active` / `should_couple`) (Bug 4).
- [x] **T05 (Cajas Apiladas):** Implementar `has_box_on_top` en `PushableBoxCore` y bloqueo de movimiento de caja inferior en `PushBoxInteractionCore` hasta separar la superior (Bug 7).
- [x] **T06 (Recargador de Elementos con B):** Suprimir ataque melee y magia mientras el jugador está en rango de `GodotNacarFountain`, permitiendo recargar con `B` (`JOY_BUTTON_B` / `J` / `Clic Izquierdo`) sin disparar animación de ataque (Bug 6).
- [x] **T07 (Salto ~2u + Pedestal):** Estabilizar `compute_dynamic_collider_step` / `_update_dynamic_jump_collider` ante apilamientos de `~2u` y rechazar/rebotar bloques apilables en `CrystalPedestalMarker` dentro de `GodotPuzzleOrchestrator` (Bugs 8 y 9).
- [x] **T08 (Pantalla Final Prod/Dev):** Añadir `@export_enum` Prod/Dev en `PocDungeonLevel`, ocultar `HubReturnPortal` y su celda en modo Prod/Demo, y dejar solo el botón `"Cerrar el juego"` sin permitir quitar la pantalla final (Bug 10).
- [x] **T09 (Pruebas Unitarias y Verificación):** Agregar/actualizar tests unitarios en `game/tests/unit/` cubriendo todos los casos de core/interacción y ejecutar `.\test.cmd` en verde.
