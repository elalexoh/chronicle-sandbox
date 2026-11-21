# Especificación: Corrección de MinimapCore en Transición a Stage 2

- **ID**: `81-fix-minimap-bounds-stage-transition`
- **Estado**: Completado
- **Fecha**: 2026-11-16

## 1. Objetivo y Resumen
Corregir el error en tiempo de ejecución al cruzar la puerta norte hacia el Stage 2:
`Invalid call. Nonexistent function 'set_bounds' in base 'RefCounted (MinimapCore)'`.
En `TutorialLevel._step_tutorial_stage_progression()`, durante el cambio de sala (`do_stage_swap`), se invoca `_minimap_core.set_bounds(_layout_config.get_bounds_rect())`, pero el método canónico en `MinimapCore` es `set_world_bounds()`.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (API Robusta en MinimapCore)**: `MinimapCore` debe exponer tanto `set_world_bounds(bounds: Rect2)` como `set_bounds(bounds: Rect2)` como alias transparente, garantizando compatibilidad total con cualquier llamador.
- **RN-02 (Transición Limpia Sin Crashes)**: Al cruzar la puerta norte hacia el Stage 2, la actualización de límites del minimapa debe ejecutarse limpiamente sin errores de llamada ni interrupción de la transición.
- **RN-03 (Prueba Automatizada de Transición)**: Debe existir una prueba unitaria / de integración que simule la transición de etapa en `TutorialLevel` y certifique que `do_stage_swap` completa con éxito.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Cruce de portal hacia Stage 2
- **Dado** el jugador completando el Stage 1 y cruzando el vano norte (`z <= -1.55`).
- **Cuando** se dispara la transición de escenario (`do_stage_swap`).
- **Entonces** `_minimap_core` actualiza sus límites espaciales sin lanzar `Invalid call` y el Stage 2 se carga correctamente.

### Escenario 2: Soporte de alias en MinimapCore
- **Dado** una instancia de `MinimapCore`.
- **Cuando** se llama a `set_bounds(rect)` o `set_world_bounds(rect)`.
- **Entonces** `world_bounds` adopta el valor de `rect` en ambos casos.

## 4. Casos Borde y Manejo de Errores
- Si `_minimap_core` es nulo, la llamada está protegida por un chequeo defensivo `if _minimap_core != null:`.
