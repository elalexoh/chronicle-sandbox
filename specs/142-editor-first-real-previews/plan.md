# Plan Técnico: Previews 3D Reales en Markers (@tool) y Prefab ReturnCrystalPortal

- **Spec Asociada**: `specs/142-editor-first-real-previews/spec.md`
- **Fecha**: 2026-12-02

## 1. Archivos
- `game/src/scenes/props/return_crystal_portal.tscn` (Crear)
- `game/levels/forest/forest_level.tscn`, `game/levels/hub_town_prototype/hub_town_prototype.tscn`, `game/levels/poc_sandbox/poc_sandbox.tscn`, `game/levels/tutorial/tutorial_level.tscn` (Modificar: usar prefab `return_crystal_portal.tscn`)
- `game/src/adapters/stage_map/markers/stage_marker_base.gd` y subclases (`combat_target_marker.gd`, `carryable_marker.gd`, `weight_switch_marker.gd`, `crystal_pedestal_marker.gd`, `magic_altar_marker.gd`, `gate_marker.gd`) (Modificar: `_create_editor_preview_node()` con `.glb` reales)
- `game/tests/unit/test_editor_first_scenes_audit.gd` (Modificar: auditar `stage_01..05` y verificar prefabs/previews)
