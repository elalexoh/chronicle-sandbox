# Plan Técnico: Escena de Crónica Mística Editor-Friendly (.tscn)

- **ID**: `specs/38-editor-friendly-chronicle-prop-scene`
- **Fase**: Planificación Técnica
- **Fecha**: 2026-11-13

## 1. Arquitectura de Escenas y Adaptadores
- **Nueva Escena**:
  - `game/src/scenes/props/chronicle_prop.tscn`: Escena base empaquetada que instancia `GodotChronicleProp` con su jerarquía visual fija, lista para arrastrar y soltar desde el FileSystem de Godot.
- **Nivel del Bosque (`forest_level.tscn` y `forest_level.gd`)**:
  - Instanciar `chronicle_prop.tscn` directamente en `SubViewportContainer/SubViewport/World/ChronicleProp` en `forest_level.tscn`.
  - En `forest_level.gd`: añadir `@export var chronicle_prop: GodotChronicleProp` o buscar el nodo existente. Eliminar `_chronicle_prop = GodotChronicleProp.new()`.
- **Adaptador de Arena / Tutorial (`godot_combat_arena_adapter.gd` y `main.gd`)**:
  - Si la escena contiene una instancia de la crónica o del altar, reutilizarla prioritariamente en lugar de invocar `.new()`.
- **Pruebas Automatizadas**:
  - `game/tests/unit/test_chronicle_prop_scene.gd`: Valida que la escena `.tscn` carga limpiamente, se instancia con su jerarquía completa, se vincula en `ForestLevel` como nodo de escena y todas sus variables `@export` aplican en tiempo de diseño.

## 2. Archivos Afectados
1. `game/src/scenes/props/chronicle_prop.tscn` (Crear)
2. `game/levels/forest/forest_level.tscn` (Modificar para instanciar `chronicle_prop.tscn`)
3. `game/levels/forest/forest_level.gd` (Modificar para vincular la instancia de escena)
4. `game/tests/unit/test_chronicle_prop_scene.gd` (Crear)
5. `game/tests/unit/test_chronicle_prop.gd` y `test_seven_arcane_spells.gd` (Alinear si aplica)
6. `docs/contexto_proyecto.md` (Documentar en matriz y registro)

## 3. Estrategia de Verificación
1. `test_chronicle_prop_scene.gd` verifica que `chronicle_prop.tscn` existe y es un `PackedScene` válido.
2. `forest_level.tscn` contiene `ChronicleProp` como nodo de escena.
3. Ejecución de `.\test.cmd` garantizando 0 errores y paridad absoluta.
