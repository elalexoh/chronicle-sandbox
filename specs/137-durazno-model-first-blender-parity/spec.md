# Especificación: Paridad Model-First de Durazno en Blender ↔ Godot

- **ID**: `137-durazno-model-first-blender-parity`
- **Estado**: Completado
- **Fecha**: 2026-12-01

## 1. Objetivo y Resumen
Unificar el modelo 3D y todas las animaciones de **Durazno** directamente en Blender (partiendo del respaldo `archive/backup_durazno/`), guardando el `.blend` fuente (`blender/durazno_master.blend`) y exportando un único `game/assets/models/characters/durazno/durazno_lowpoly.glb` limpio con escala `1.0`, pies apoyados en `Y = 0` y nombres de huesos/clips consistentes. Como resultado, retirar los parches de código para Durazno en `GodotCharacterVisualAdapter` (`durazno_model_scale = 1.0`, sin cálculo de escala/flip Y ni grounding de `Hips` en runtime para el pack unificado).

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Fuente Maestra `.blend`)**: Se conserva `blender/durazno_master.blend` como fuente editable con la malla y el esqueleto único de Durazno.
- **RN-02 (Escala, Pivote y Rest Pose 1:1)**:
  - Escala aplicada (`1.0, 1.0, 1.0`) en objeto y armature, con altura final equivalente a la actual en juego (`~0.68x` del modelo original).
  - Origen en `(0, 0, 0)` con las plantas de los pies en `Y = 0` (`Z = 0` en Blender).
  - Todas las acciones/animaciones comparten exactamente el mismo `Armature` y nombres de huesos (`mixamorig_Hips`, etc.) sin necesidad de normalizar `:` vs `_` en GDScript.
- **RN-03 (Unificación en `durazno_lowpoly.glb`)**:
  - Todas las animaciones (`Idle`, `Walk`, `Jump`, `Land`, `Attack_1`, `Attack_2`, `Attack_3`, `Charge_Stance`, `Charge_Walk`, etc.) se exportan embebidas en `game/assets/models/characters/durazno/durazno_lowpoly.glb` mediante NLA tracks.
- **RN-04 (Retiro de Parches en GDScript para Durazno)**:
  - `CharacterVisualConfig.durazno_model_scale` y `GodotPlayerController.durazno_model_scale` pasan a `1.0` por defecto.
  - `GodotCharacterVisualAdapter` carga las animaciones directamente desde el `AnimationPlayer` nativo de `durazno_lowpoly.glb` sin aplicar remapeo de `Hips` ni compensación de altura/escala cuando los clips ya vienen embebidos.

## 3. Escenarios y Criterios de Aceptación
- **Escenario 1**: `durazno_lowpoly.glb` se importa en Godot sin errores y contiene malla + esqueleto + clips embebidos con escala `1.0`.
- **Escenario 2**: Todos los tests de Durazno y la suite completa `.\test.cmd` pasan en verde.
