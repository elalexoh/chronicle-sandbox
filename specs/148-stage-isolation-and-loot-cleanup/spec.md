# Especificación: Aislamiento Completo entre Stages y Limpieza de Drops/Estado al Cambiar de Stage

- **ID**: `148-stage-isolation-and-loot-cleanup`
- **Estado**: Completado
- **Fecha**: 2026-12-02

## 1. Objetivo y Resumen
Garantizar que cada Stage de la Mazmorra Tutorial sea completamente independiente en estado de botín, enemigos, puzzles, magia y puertas al transicionar entre Stages, evitando que drops caídos en un Stage anterior (ej. Stage 2) reaparezcan en el siguiente Stage (ej. Stage 3) y corrigiendo el orden de inicialización en `tutorial_level.gd`.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Limpieza de Drops en `LootSystemCore`)**:
  - `LootSystemCore` debe exponer `clear_active_drops()` para vaciar `_active_drops` al cambiar de Stage o reconstruir la arena.
  - Los ítems ya recogidos por el jugador en `InventoryCore` se conservan intactos; únicamente se eliminan los drops sueltos en el suelo del Stage anterior.
- **RN-02 (Limpieza Integral en `GodotCombatArenaAdapter.setup_targets_from_config()`)**:
  - Al llamar a `setup_targets_from_config()`, se debe invocar `_loot_system.clear_active_drops()` si `_loot_system != null`, además de limpiar `_drop_views`, `_carryables`, `_carryable_views` y `_floating_numbers`.
- **RN-03 (Orden Correcto y Cancelación Mágica en `tutorial_level.gd`)**:
  - En `do_stage_swap()` (y en `_ready()`), `setup_targets_from_config(_layout_config)` debe ejecutarse **antes** de `set_tutorial_stage_state(new_stage_idx, _tutorial_director.is_north_gate_open())`, para que `_tutorial_gate_controlled` y el estado de la puerta Cyclops queden correctamente aplicados.
  - Al cambiar de Stage, cancelar cualquier canalización/anillos pendientes en `_magic_caster_core` (`cancel_channeling()`) y resetear acciones activas del jugador.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Drops del Stage 2 no aparecen en Stage 3
- **Dado** que el jugador derrota enemigos en el Stage 2 y estos sueltan drops en el suelo sin recoger,
- **Cuando** el jugador cruza la Puerta Norte hacia el Stage 3 y se ejecuta `setup_targets_from_config()`,
- **Entonces** `_loot_system.get_active_drops()` está vacío (`0` drops) y no aparece ningún drop visual del Stage 2 en el Stage 3.

### Escenario 2: Inventario del jugador se conserva al cambiar de Stage
- **Dado** que el jugador recogió Guiles o Magicite en el Stage 2,
- **Cuando** pasa al Stage 3,
- **Entonces** su `InventoryCore` conserva todo lo recolectado.

### Escenario 3: Puerta Cyclops del Stage 3 mantiene control del director tras el swap
- **Dado** que el jugador pasa del Stage 2 (puerta abierta) al Stage 3 (puerta cerrada hasta abrir cofre),
- **Cuando** `do_stage_swap()` finaliza,
- **Entonces** `ClosedWall` Cyclops está visible y bloqueando la Puerta Norte del Stage 3.

## 4. Casos Borde y Manejo de Errores
- Si `_loot_system == null` en `GodotCombatArenaAdapter`, `setup_targets_from_config()` no debe fallar.

## 5. Fuera de Alcance (Out of Scope)
- Persistencia de drops en el suelo al regresar a un Stage ya visitado.
