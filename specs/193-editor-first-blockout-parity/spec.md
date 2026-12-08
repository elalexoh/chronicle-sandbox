# Especificación: Paridad 1:1 de Maqueta Editor-First en Elementos Interactivos

- **ID**: `193-editor-first-blockout-parity`
- **Estado**: Completado
- **Fecha**: 2026-12-08

## 1. Objetivo y Resumen
Unificar 1:1 la representación visual en el editor 3D de Godot y en tiempo de ejecución (*in-game*) para todos los elementos interactivos de los stages (`CarryableMarker`, `WeightSwitchMarker`, `CrystalPedestalMarker`), eliminando modelos externos de Kenney y marcadores translúcidos/semienterrados para mostrar exactamente los bloques de maqueta con su código de color, dimensiones, posición al suelo y etiqueta `Label3D`.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Paridad 1:1 de Geometría y Color Editor ↔ In-Game)**:
  - **Barril (`CarryableMarker` `kind == "BARREL"`)**: Bloque sólido `BoxMesh(0.7, 0.75, 0.7)` centrado en `y = 0.375`, color `Color(0.85, 0.58, 0.24, 1.0)` con `SHADING_MODE_PER_VERTEX`.
  - **Llave de Cristal (`CarryableMarker` `kind == "CRYSTAL_KEY"`)**: Bloque sólido `BoxMesh(0.45, 0.7, 0.45)` centrado en `y = 0.35`, color `Color(0.25, 0.85, 1.0, 1.0)` y emisión `Color(0.15, 0.65, 0.85, 1.0)`.
  - **Placa de Peso (`WeightSwitchMarker`)**: Bloque sólido `BoxMesh(1.35, 0.14, 1.35)` centrado en `y = 0.07`, color `Color(0.75, 0.52, 0.22, 1.0)`.
  - **Pedestal de Cristal (`CrystalPedestalMarker`)**: Bloque sólido `BoxMesh(0.95, 0.65, 0.95)` centrado en `y = 0.325`, color `Color(0.32, 0.48, 0.68, 1.0)`.
- **RN-02 (Eliminación de Modelos Kenney y Marcadores Translúcidos)**:
  - Ninguno de los tres marcadores debe instanciar `.glb` de Kenney ni cilindros translúcidos `SHADING_MODE_UNSHADED`.
- **RN-03 (Etiquetas `Label3D` Editor-First)**:
  - Cada elemento expone `@export var show_label: bool = true` y muestra su `Label3D` con el color correspondiente en el editor 3D (`__EditorPreview` sigue limpiándose en runtime para no duplicar las vistas de `GodotPuzzleOrchestrator`).
- **RN-04 (Coherencia en Todos los Stages)**:
  - Al abrir cualquier `stage_*.tscn` (`poc_dungeon`, `tutorial`, etc.) en el editor 3D, todos los elementos interactivos se ven inmediatamente con su bloque sólido y color correcto (`_enter_tree()` + `_ready()`).

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Barriles y Llaves visibles como maqueta sólida en el Editor
- **Dado** un `CarryableMarker` en cualquier `stage_*.tscn` con `kind = "BARREL"` o `"CRYSTAL_KEY"`
- **Cuando** se carga en el editor (`Engine.is_editor_hint() == true`)
- **Entonces** crea `__EditorPreview` con un `MeshInstance3D` de `BoxMesh` opaco (`SHADING_MODE_PER_VERTEX`), apoyado en `y = 0` (sin semienterrar), con el color y `Label3D` correspondientes.

### Escenario 2: Placas de Peso y Pedestales idénticos al Runtime
- **Dado** un `WeightSwitchMarker` o `CrystalPedestalMarker` en cualquier `stage_*.tscn`
- **Cuando** se carga en el editor
- **Entonces** muestra su `BoxMesh` sólido (`1.35x0.14x1.35` dorado o `0.95x0.65x0.95` azul acero) y `Label3D`, sin cargar `trap.glb` ni `column.glb`.

### Escenario 3: Limpieza en Runtime
- **Dado** cualquier `StageMarkerBase` en ejecución (`Engine.is_editor_hint() == false`)
- **Cuando** inicia la escena
- **Entonces** `__EditorPreview` se elimina y `GodotPuzzleOrchestrator` renderiza la vista interactiva de runtime sin duplicados.

## 4. Casos Borde y Manejo de Errores
- Si el diseñador cambia `kind`, `display_name` o `show_label` en el Inspector, el preview se actualiza inmediatamente vía setters reactivos.

## 5. Fuera de Alcance (Out of Scope)
- Marcadores puramente lógicos de layout (`PlayerSpawnMarker`, `GateMarker`, `FloorAreaMarker`, `GoalZoneMarker`).
