# Especificación: Portal Explícito e Interacción Completa en AnimationShowroom

- **ID**: `144-showroom-explicit-portal-and-interaction`
- **Estado**: Completado
- **Fecha**: 2026-12-02

## 1. Objetivo y Resumen
1. Instanciar explícitamente `res://src/scenes/props/return_crystal_portal.tscn` como `HubReturnPortal` dentro de `game/src/scenes/showroom/animation_showroom_level.tscn` (en lugar de crearlo por código con `ReturnCrystalPortal.new()`).
2. Hacer que `HubReturnPortal` en `animation_showroom_level.gd` responda a los mismos controles de interacción que el resto de niveles (`KEY_E`, `KEY_ENTER`, `JOY_BUTTON_B`, `JOY_BUTTON_X`) cuando `portal.is_player_near()` sea `true`, conectando su señal `return_requested` a `_return_to_hub()` y mostrando el aviso de interacción en el HUD cuando el jugador se acerque.
3. Incluir `animation_showroom_level.tscn` y `animation_showroom_level.gd` en `test_editor_first_scenes_audit.gd` para que la auditoría automatizada detecte cualquier portal no explícito también en el Showroom.

## 2. Criterios de Aceptación
- `animation_showroom_level.tscn` instancia `return_crystal_portal.tscn` como `HubReturnPortal`.
- `animation_showroom_level.gd` no llama a `ReturnCrystalPortal.new()` ni a `return_crystal_portal.gd` por código.
- Al acercarse a `HubReturnPortal` en el Showroom y pulsar `E`, `Enter`, `JOY_BUTTON_B` o `JOY_BUTTON_X`, se ejecuta `_return_to_hub()`.
- `test_editor_first_scenes_audit.gd` audita `animation_showroom_level.tscn` y `animation_showroom_level.gd`, y `.\test.cmd` pasa al 100%.
