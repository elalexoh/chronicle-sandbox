# Plan Técnico: Paridad Model-First de Durazno en Blender ↔ Godot

- **Spec Asociada**: `specs/137-durazno-model-first-blender-parity/spec.md`
- **Fecha**: 2026-12-01

## 1. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `blender/durazno_master.blend` | Crear | Archivo maestro de Blender con malla, materiales, esqueleto y NLA tracks de Durazno. |
| `game/assets/models/characters/durazno/durazno_lowpoly.glb` | Modificar (re-exportar) | GLB unificado con escala `1.0`, pies en `Y=0` y animaciones embebidas. |
| `game/src/core/character_visual_config.gd` | Modificar | Cambiar `durazno_model_scale` default a `1.0` y usar `durazno_lowpoly.glb` como ruta por defecto. |
| `game/src/adapters/godot_player_controller.gd` | Modificar | Cambiar `durazno_model_scale` default a `1.0`. |
| `game/src/adapters/godot_character_visual_adapter.gd` | Modificar | Priorizar clips embebidos de `durazno_lowpoly.glb` sin parches de escala/flip/grounding cuando ya están en el modelo. |
| `game/tests/unit/test_durazno_model_first_parity.gd` | Crear | Validar escala `1.0`, clips embebidos en `durazno_lowpoly.glb` y ausencia de parches de escala. |

## 2. Estrategia de Verificación
- Inspección de dimensiones y clips en Blender + reimportación headless en Godot (`.\test.cmd`).
