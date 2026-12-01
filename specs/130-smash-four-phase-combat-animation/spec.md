# Especificación: Ciclo de Combate de 4 Fases Estilo Smash Bros (Standby, Lead-in, Attack, Follow-through)

- **ID**: `130-smash-four-phase-combat-animation`
- **Estado**: Aprobado para Planificación
- **Fecha**: 2026-11-29

## 1. Objetivo y Resumen
Implementar un ciclo de ataque de cuatro fases obligatorias estilo *Super Smash Bros.* tanto en la máquina de estados pura (`MeleeCombatCore`) como en las animaciones de Durazno en Blender (`Durazno_Attack_1/2/3`), priorizando la respuesta inmediata en el primer frame (*Lead-in*), la claridad de hitbox y peso en el impacto (*Attack* + *hitstop*) y la cancelación temprana en *Follow-through* (FAF - *First Actionable Frame*).

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Las 4 Fases Deterministas a 60 Hz)**:
  - `PHASE_STANDBY`: Estado `IDLE` / locomoción neutra, pose base sólida de anclaje.
  - `PHASE_LEAD_IN`: Frames `1 .. active_start - 1` (`5-7` frames). Entra de forma instantánea en el frame `1` (`blend = 0.0` en animación) para confirmar el input y telegrafiar el golpe.
  - `PHASE_ATTACK`: Frames `active_start .. active_end` (`8-14` frames). Hitbox activo con pose clara y contundente, sincronizada con `hitstop`.
  - `PHASE_FOLLOW_THROUGH`: Frames `active_end + 1 .. total_frames`. Fase de inercia y retorno hacia `Standby`.
  - `MeleeCombatCore.get_attack_phase() -> String` expone la fase actual de forma pura y determinista.
- **RN-02 (Cancel Frames / FAF Tempranos en Follow-through)**:
  - `MeleeCombatConfig` define `attack_1_faf_frame = 20`, `attack_2_faf_frame = 21` y `attack_3_faf_frame = 28` (`4-6` frames tras `active_end`).
  - A partir de `state_frame >= faf_frame` en `ATTACK_1`, `ATTACK_2` y `ATTACK_3`, el jugador puede cancelar el *Follow-through* inmediatamente con:
    1. Movimiento direccional (`dpad.length() > dpad_deadzone`),
    2. Salto `[B]` (incluyendo *jump buffer* de `6` frames),
    3. Nuevo ataque `[A]` (reiniciando a `ATTACK_1` en `ATTACK_3` o encadenando combo en `ATTACK_1/2`).
- **RN-03 (Autoría de Clips en Blender sobre `Armature` de `durazno_lowpoly.fbx`)**:
  - Se autorizan `Durazno_Attack_1` (`1..26`), `Durazno_Attack_2` (`1..28`) y `Durazno_Attack_3` (`1..38`) en Blender sobre el esqueleto exacto de `durazno_lowpoly.fbx` (cumpliendo la regla Model-First sin deformaciones de malla), sincronizados frame a frame con `Lead-in`, `Attack` y `Follow-through`, y se muestran en Blender antes de exportar a `durazno_animations.fbx`.

## 3. Escenarios y Criterios de Aceptación (BDD)
### Escenario 1: Transición de las 4 Fases
- **Dado** Durazno en `Standby`
- **Cuando** pulsa `[A]` y avanzan los frames de `ATTACK_1`
- **Entonces** `get_attack_phase()` reporta `LEAD_IN` en el frame `1`, `ATTACK` en `active_start..active_end`, `FOLLOW_THROUGH` tras `active_end` y vuelve a `STANDBY` al terminar.

### Escenario 2: Cancelación por Movimiento y Salto en FAF
- **Dado** Durazno en `ATTACK_1`, `ATTACK_2` o `ATTACK_3` en la fase `FOLLOW_THROUGH`
- **Cuando** alcanza `faf_frame` y hay input de D-Pad o salto `[B]`
- **Entonces** `MeleeCombatCore` cancela el ataque a `STATE_IDLE` en ese mismo tick liberando el control de inmediato.

## 4. Fuera de Alcance (Out of Scope)
- Modificar los tiempos de `CHARGE_ATTACK` o `JUMP_ATTACK` (conservan su comportamiento actual).
