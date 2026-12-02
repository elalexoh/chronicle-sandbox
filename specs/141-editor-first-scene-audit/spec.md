# Especificación: Auditoría Automatizada Editor-First de Escenarios y Refactorización

- **ID**: `141-editor-first-scene-audit`
- **Estado**: Completado
- **Fecha**: 2026-12-02

## 1. Objetivo y Resumen
Garantizar que todos los escenarios jugables del proyecto (`poc_sandbox.tscn`, `hub_level.tscn`, `hub_town_prototype.tscn`, `forest_level.tscn`, `tutorial_level.tscn` y `stage_01..05`) cumplan la arquitectura **Editor-First**:
1. Crear una prueba automatizada (`test_editor_first_scenes_audit.gd`) que inspeccione los scripts y escenas `.tscn` de cada nivel para detectar modelos, props, enemigos, cajas o elementos de layout instanciados dinámicamente en código (`MeshInstance3D.new()`, `PackedScene.instantiate()` de `.glb`/`.tscn` de mundo, `spawn_bestiary_enemy(...)` hardcoded, etc.) en lugar de existir como nodos explícitos o markers editables en el `.tscn`.
2. Refactorizar cada violación detectada en los escenarios auditados hasta que la prueba automatizada pase al 100%.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Cobertura de Escenarios)**: La prueba audita los 5 niveles jugables principales:
  - `res://levels/poc_sandbox/poc_sandbox.tscn` + `.gd`
  - `res://levels/hub/hub_level.tscn` + `.gd`
  - `res://levels/hub_town_prototype/hub_town_prototype.tscn` + `.gd`
  - `res://levels/forest/forest_level.tscn` + `.gd`
  - `res://levels/tutorial/tutorial_level.tscn` + `.gd` (y `stage_01..05`)
- **RN-02 (Prohibición de Layout/Modelos Hardcoded en Scripts de Nivel)**:
  - Los scripts `.gd` de nivel no deben instanciar mallas de mundo (`MeshInstance3D.new()`, `BoxMesh.new()`, `CylinderMesh.new()`, `SphereMesh.new()`), ni cargar/instanciar modelos `.glb` de props/edificios/NPCs/enemigos con posiciones hardcoded en `_ready()`, ni llamar a `spawn_bestiary_enemy(...)` con coordenadas hardcoded fuera de markers explícitos en el `.tscn`.
  - Se exceptúan nodos de UI/HUD, cámara, orquestadores universales (`GodotLevelGameplayBootstrap`), sistemas de ambiente/shader (`WorldEnvironment`, partículas de viento/clima) y la lectura de markers explícitos ya presentes en el `.tscn`.
- **RN-03 (Nodos Explícitos en `.tscn`)**:
  - Todo elemento visual/interactivo de escenario (enemigos, cajas, NPCs, props, edificios, portales, pedestales, baldosas) debe existir como nodo o marker explícito en el `.tscn` correspondiente para que el Level Designer pueda moverlo y ajustarlo en el viewport 3D del editor.

## 3. Escenarios y Criterios de Aceptación
### Escenario 1: Auditoría estática y estructural pasa en verde
- **Dado** la suite `test_editor_first_scenes_audit.gd` ejecutada con `.\test.cmd`
- **Cuando** analiza los scripts `.gd` y escenas `.tscn` de todos los niveles jugables
- **Entonces** reporta `0` violaciones Editor-First en los 5 niveles.

### Escenario 2: Paridad funcional tras refactorización
- **Dado** que los elementos detectados fueron movidos a nodos/markers explícitos en su `.tscn`
- **Cuando** se ejecuta toda la suite `.\test.cmd`
- **Entonces** todos los tests existentes de cada nivel (`test_poc_sandbox`, `test_central_hub_level`, `test_hub_town_prototype`, `test_forest_level`, `test_tutorial_level`, etc.) pasan sin regresiones.
