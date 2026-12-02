# Especificación: Previews 3D Reales en Markers (@tool) y Prefab ReturnCrystalPortal

- **ID**: `142-editor-first-real-previews`
- **Estado**: Completado
- **Fecha**: 2026-12-02

## 1. Objetivo y Resumen
1. Convertir `ReturnCrystalPortal` en un prefab `.tscn` explícito (`res://src/scenes/props/return_crystal_portal.tscn`) con `ArchMesh`, `CrystalMesh`, `PortalLabel` y `TriggerArea` ya guardados en la escena, e instanciarlo en `forest_level.tscn`, `hub_town_prototype.tscn`, `poc_sandbox.tscn` y `tutorial_level.tscn`.
2. Dotar a todos los markers `@tool` de `StageMapRoot` (`CombatTargetMarker`, `CarryableMarker`, `WeightSwitchMarker`, `CrystalPedestalMarker`, `MagicAltarMarker`, `GateMarker`) de **previews 3D reales en el Editor de Godot** (modelos `.glb` reales / `chronicle_prop.tscn` en lugar de cilindros placeholder), visibles tanto en `poc_sandbox.tscn` como en `stage_01..05`.
3. Ampliar `test_editor_first_scenes_audit.gd` para auditar también `stage_01..05` y verificar que los portales usen el prefab y los markers tengan preview real.
