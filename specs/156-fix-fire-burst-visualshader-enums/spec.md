# Especificación: Corrección de Enums en `s_fire_burst.tres` (`Switch` FLOAT y `FloatFunc` FRACT)

- **ID**: `156-fix-fire-burst-visualshader-enums`
- **Estado**: Completado
- **Fecha**: 2026-12-02

## 1. Objetivo y Resumen
Corregir los dos valores de enum en `game/src/scenes/showroom/s_fire_burst.tres` detectados contra Godot 4.7.2:
- `VisualShaderNodeSwitch`: `op_type = 0` (`OP_TYPE_FLOAT`, antes `1` = `INT`).
- `VisualShaderNodeFloatFunc`: `function = 17` (`FUNC_FRACT`, antes `18`).

## 2. Reglas de Negocio / Mecánicas
- **RN-01**: `Switch` debe operar en modo `OP_TYPE_FLOAT` (`0`) para no truncar el progreso `0.0..1.0`.
- **RN-02**: `FloatFunc` debe usar `FUNC_FRACT` (`17`) para ciclar `TIME / BurstDuration` entre `0.0` y `1.0`.
- **RN-03**: El test `test_vfx_fire_burst_shader.gd` debe validar ambos enums explícitamente y pasar en `.\test.cmd`.
