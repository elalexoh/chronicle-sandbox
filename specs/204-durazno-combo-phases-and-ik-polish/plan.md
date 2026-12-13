# Plan Técnico: Fases de Combate (Anticipación, Contacto, Recuperación) y Pulido IK para Durazno

- **Spec Asociada**: `specs/204-durazno-combo-phases-and-ik-polish/spec.md`
- **Fecha**: 2026-12-11

## 1. Arquitectura y Diseño de Solución

La solución combina el pipeline **Model-First** en Blender 5.2 (siguiendo `blender-combat-ik-qa` y `blender-export-pipelines`) con **Clean Core** en Godot 4:

1. **Reconstrucción y QA IK en Blender (`durazno_animations.blend` → `durazno_combo_v2.glb`):**
   - Partiendo de `PropB_FULL_COMBO_PREVIEW` y `Durazno_Idle` en `D:\Frederick\Documentos Respaldo\Blender Projects\durazno_animations.blend` (sin alterar las acciones de respaldo `Durazno_Attack_1..3` antiguas si ya no afectan al backup `durazno_lowpoly.glb`, o trabajando sobre acciones dedicadas `Durazno_V2_*` para el export limpio), un script Python reproducible en Blender:
     - Inserta transiciones limpias desde/hacia la pose base de guardia (basada en `Durazno_Idle` / guardia frontal equilibrada) para generar **Anticipación (`WINDUP`)** y **Recuperación (`RECOVERY`)** reales dentro de cada clip (`28f`, `30f`, `36f`, `28f`, `18f`).
     - Aplica cinemática de codos con flexión anatómica (`RightForeArm` / `LeftForeArm` flexionando en carga y extendiendo con *follow-through* en el corte, validado por **IK / Pole direction gate**), evitando los brazos rígidos (`< 2°`) y corrigiendo el *pop* de `144.4°` en `Durazno_Attack_3 f3`.
     - Restaura el arco vertical de salto real en `mixamorig:Hips` para `Durazno_Attack_3` mientras mantiene `Hips` lateral/frontal *in-place*, y planta los pies limpiamente al cierre de cada recuperación (`FootZ >= 0.02m` en tierra, sin hundirse bajo `z=0` ni flotar).
     - Rediseña `Durazno_Dash` (`18f`) como acelerón rasante evasivo con brazos barridos hacia atrás, diferenciándolo por completo de `Durazno_Charge_Attack` (`28f`, que arranca inmediato desde `Durazno_Charge_Stance` sin retroceso y ejecuta estocada cruzada dual + recuperación a guardia).
     - Ejecuta una compuerta automática anti-inversión sobre el 100% de frames antes de exportar `game/assets/models/characters/durazno/durazno_combo_v2.glb` y genera un *contact sheet* de verificación visual.

2. **Núcleo Puro de Mapeo de Fases (`game/src/core/combat/combat_animation_phase_core.gd` + `melee_combat_config.gd`):**
   - `CombatAnimationPhaseCore` (extiende `RefCounted`, 100% agnóstico al motor): dada la duración lógica (`total_frames`, `active_start`, `active_end`) y las proporciones de fases del clip (`windup_end_norm`, `active_end_norm`, o tiempos en frames del clip sobre `clip_total_frames`), calcula el tiempo exacto de muestreo en la animación preservando alineación 1:1 en `WINDUP`, `ACTIVE` y `FOLLOW_THROUGH`.
   - `MeleeCombatConfig` actualiza sus defaults a los nuevos ritmos ágiles (`28 / 30 / 36 / 28 / 18` frames a 60 Hz) de modo que en la configuración por defecto la relación entre lógica y clip sea exactamente `1:1`.

3. **Adaptador Visual Godot (`GodotCharacterVisualAdapter`):**
   - En `_apply_gltf_animation()`, cuando el estado es `ATTACK_1`, `ATTACK_2`, `ATTACK_3` o `CHARGE_ATTACK` con clips v2 cargados, consulta `CombatAnimationPhaseCore.compute_clip_seek_time(...)` para posicionar `AnimationPlayer.seek(...)` respetando las tres fases y el *hitstop* sin desfasar el frame visual del golpe frente a `active_start..active_end`.

## 2. Archivos a Crear / Modificar

| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `D:\Frederick\Documentos Respaldo\Blender Projects\durazno_animations.blend` *(fuente externa)* + `game/assets/models/characters/durazno/durazno_combo_v2.glb` | Modificar | Re-hornear los 6 clips v2 con 3 fases autocontenidas, codos articulados, snap `f3` corregido, salto en `Attack_3` y `Dash` diferenciado tras pasar QA anti-inversión. |
| `game/src/core/combat/combat_animation_phase_core.gd` | Crear | Núcleo puro (`RefCounted`) de mapeo por fases (`LEAD_IN` ↔ Anticipación, `ATTACK` ↔ Contacto, `FOLLOW_THROUGH` ↔ Recuperación). |
| `game/src/core/combat/melee_combat_config.gd` | Modificar | Calibrar `attack_1/2/3`, `charge_attack` y `dash` al ritmo ágil 1:1 (`28f / 30f / 36f / 28f / 18f`). |
| `game/src/adapters/godot_character_visual_adapter.gd` | Modificar | Usar `CombatAnimationPhaseCore` en `_apply_gltf_animation` para sincronizar fases del clip con `MeleeCombatConfig` (y actualizar `_get_attack_duration_sec` / fallback dash `18f`). |
| `game/tests/unit/test_melee_combat.gd` | Modificar | Añadir pruebas de: (a) mapeo determinista por fases en `CombatAnimationPhaseCore`, (b) calibración y duraciones v2 en `durazno_combo_v2.glb`, (c) ausencia de desfase entre ventana activa lógica y seek visual. |
| `docs/contexto_proyecto.md` | Modificar | Registrar `combat/combat_animation_phase_core.gd` en la Matriz Canónica (`Combate Melee`). |

## 3. Contratos, Modelos e Interfaces

### 3.1 `CombatAnimationPhaseCore` (`game/src/core/combat/combat_animation_phase_core.gd`)
```gdscript
class_name CombatAnimationPhaseCore
extends RefCounted

static func compute_phase_warped_progress(
	state_time_sec: float,
	total_frames: int,
	active_start_frame: int,
	active_end_frame: int,
	clip_windup_end_norm: float,
	clip_active_end_norm: float,
	tick_rate: float = 60.0
) -> float
```
- Tramo `LEAD_IN` (`0 <= f < active_start`): interpola `[0.0 .. clip_windup_end_norm]`.
- Tramo `ATTACK` (`active_start <= f <= active_end`): interpola `[clip_windup_end_norm .. clip_active_end_norm]`.
- Tramo `FOLLOW_THROUGH` (`f > active_end`): interpola `[clip_active_end_norm .. 1.0]`.

### 3.2 Tabla de Calibración 60 Hz (`MeleeCombatConfig` ↔ `durazno_combo_v2.glb`)
| Estado | Clip v2 (`frames`) | `total_frames` | `active_start..end` | `combo/jump_cancel` | `faf` | Fase `WINDUP` | Fase `ACTIVE` | Fase `RECOVERY` |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `ATTACK_1` | `28f` (`0.467s`) | `28` | `7..16` | `16` | `22` | `0..6f` | `7..16f` | `17..28f` |
| `ATTACK_2` | `30f` (`0.500s`) | `30` | `6..18` | `18` | `23` | `0..5f` | `6..18f` | `19..30f` |
| `ATTACK_3` | `36f` (`0.600s`) | `36` | `12..25` | `25` | `27` | `0..11f` | `12..25f` | `26..36f` |
| `CHARGE_ATTACK` | `28f` (`0.467s`) | `28` | `4..16` | `-` | `21` | `0..3f` | `4..16f` | `17..28f` |
| `DASH` | `18f` (`0.300s`) | `18` | `12` *(iframes)* | `-` | `-` | `0..2f` | `3..12f` | `13..18f` |

## 4. Estrategia de Pruebas y Mocks (Obligatorio)

- **Validación en Blender (Script Gate + Render):**
  1. Verificación frame-a-frame de todos los clips exportados en `durazno_combo_v2.glb`:
     - Codos (`15°..135°` y `dot > -0.15`), continuidad de cuaterniones (`delta < 35°/f`), altura `Hips` de salto en `Attack_3`, regreso a postura de guardia en `f_end` con pies plantados, y diferenciación vectorial entre `Dash` y `Charge_Attack`.
  2. Render headless / contact sheet de frames clave (Anticipación, Contacto, Recuperación) para inspección visual.
- **Pruebas unitarias Godot (`.\test.cmd`):**
  - `test_combat_animation_phase_core_maps_windup_active_recovery_accurately`: prueba `CombatAnimationPhaseCore` con parámetros estándar y modificados en Inspector (fake/inyección pura sin nodos).
  - `test_durazno_combo_v2_clips_match_calibrated_durations_and_phases`: verifica las nuevas duraciones (`28/30/36/24/28/18f`) y la alineación en `GodotCharacterVisualAdapter`.
  - Ejecución íntegra de `.\test.cmd` (`0` fallidos, verificando no regresión de `test_melee_combat.gd`, `test_player_locomotion.gd` y `test_editor_first_scenes_audit.gd`).

## 5. Riesgos y Consideraciones Técnicas

- **Regla de no ruptura de respaldo (`durazno_lowpoly.glb`):** nunca sobrescribir `durazno_lowpoly.glb`; todas las nuevas exportaciones van únicamente a `durazno_combo_v2.glb`.
- **Importación en Godot Editor abierto:** al actualizar `durazno_combo_v2.glb`, verificar que `durazno_combo_v2.glb.import` siga manteniendo configuración válida sin introducir cambios espurios en `.import` ajenos antes de cerrar la rama.
- **Preservación de tiempos ajustados en tests previos:** revisar si alguna aserción previa en `test_melee_combat.gd` asumía los frames exactos antiguos (`26/28/28`) y actualizar explícitamente los tests que validan los nuevos timings calibrados sin relajar ninguna aserción de combate/anti-overshoot.
