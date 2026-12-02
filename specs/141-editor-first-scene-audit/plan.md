# Plan Técnico: Auditoría Automatizada Editor-First de Escenarios y Refactorización

- **Spec Asociada**: `specs/141-editor-first-scene-audit/spec.md`
- **Fecha**: 2026-12-02

## 1. Estrategia de Implementación
1. **Fase A — Prueba de Auditoría (`test_editor_first_scenes_audit.gd`)**:
   - Inspección estática de los `.gd` de los 5 niveles buscando patrones prohibidos de layout/modelos en código:
     - `MeshInstance3D.new()`, `BoxMesh.new()`, `CylinderMesh.new()`, `SphereMesh.new()`, `PlaneMesh.new()`
     - `load("...glb")`, `load("...tscn")` de props/edificios/entidades en código de nivel (excepto `PATH_HUB_SCENE` / escenas de transición)
     - `spawn_bestiary_enemy(` con `Vector3(...)` hardcoded en el script de nivel
     - `GodotNpcInteractable.new()` / `GodotPushableBox.new()` / `ReturnCrystalPortal.new()` instanciados en código de nivel en vez de nodos en `.tscn`
   - Verificación estructural de que cada `.tscn` tenga sus nodos explícitos (`StageMapRoot` o nodos directos).
2. **Fase B — Ejecución y Diagnóstico**:
   - Ejecutar `.\test.cmd` para obtener el listado exacto de violaciones en cada uno de los 5 niveles.
3. **Fase C — Refactorización por Nivel**:
   - Mover cada elemento detectado a su `.tscn` correspondiente (o usar `CombatTargetMarker` / nodos `@tool` explícitos en el `.tscn`), manteniendo 100% la funcionalidad y tests existentes.
4. **Fase D — Verificación**:
   - `.\test.cmd` completo en verde (`0` violaciones).

## 2. Archivos a Crear / Modificar
- `game/tests/unit/test_editor_first_scenes_audit.gd` (Crear)
- Escenas `.tscn` y scripts `.gd` de los niveles que presenten violaciones (`poc_sandbox`, `hub_level`, `hub_town_prototype`, `forest_level`, `tutorial_level`).
- `docs/contexto_proyecto.md` (Actualizar Matriz Canónica).
