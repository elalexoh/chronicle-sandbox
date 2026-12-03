# Plan Técnico: Corrección de Enums en `s_fire_burst.tres`

- **Spec Asociada**: `specs/156-fix-fire-burst-visualshader-enums/spec.md`
- **Fecha**: 2026-12-02

## 1. Cambios
- `game/src/scenes/showroom/s_fire_burst.tres`:
  - `VisualShaderNodeFloatFunc_fract`: `function = 17` (`FUNC_FRACT`).
  - `VisualShaderNodeSwitch_progress`: `op_type = 0` (`OP_TYPE_FLOAT`).
- `game/tests/unit/test_vfx_fire_burst_shader.gd`:
  - Validar en el `VisualShader` cargado que el nodo `34` tiene `function == VisualShaderNodeFloatFunc.FUNC_FRACT` y el nodo `37` tiene `op_type == VisualShaderNodeSwitch.OP_TYPE_FLOAT`.
