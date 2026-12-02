# Plan Técnico: Portal Explícito e Interacción Completa en AnimationShowroom

## 1. Archivos Afectados
- `game/src/scenes/showroom/animation_showroom_level.tscn`: Añadir `ext_resource` `9_return_portal` (`res://src/scenes/props/return_crystal_portal.tscn`) e instanciar `HubReturnPortal` en `Vector3(0, 0, 4.5)` con `portal_color = Color(0.85, 0.3, 0.9, 1)`.
- `game/src/scenes/showroom/animation_showroom_level.gd`:
  - Eliminar el fallback `ReturnCrystalPortal.new()` y conectar `return_requested` del nodo explícito `HubReturnPortal`.
  - Soportar `KEY_E`, `KEY_ENTER`, `JOY_BUTTON_B` y `JOY_BUTTON_X` cuando `portal.is_player_near()`.
  - Mostrar un `Label` de prompt en `_hud_layer` cuando `portal.is_player_near()` sea `true`.
- `game/tests/unit/test_editor_first_scenes_audit.gd`: Incluir `animation_showroom_level.tscn` en `portal_scenes` y verificar que `animation_showroom_level.gd` no llame a `ReturnCrystalPortal.new()`.
- `game/tests/unit/test_animation_showroom.gd`: Verificar que `HubReturnPortal` existe como instancia explícita en el showroom.
