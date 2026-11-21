# Plan Técnico: Calibración de Impulsos de Combo Melee y Animaciones KayKit NDS

- **Spec Asociada**: `specs/15-melee-combo-and-animations/spec.md`
- **Fecha**: 2026-11-12

---

## 1. Arquitectura y Diseño de Solución

La solución aborda la reactividad del combate y la animación respetando estrictamente el desacoplamiento Core (`RefCounted`) vs Adaptadores Godot (`Node3D`).

```
                    [Botón A / Input Polling]
                               │
                               ▼
                    ┌─────────────────────┐
                    │   MeleeCombatCore   │
                    │   (Física FX32      │
                    │    a 60 Hz)         │
                    └──────────┬──────────┘
                               │
         ┌─────────────────────┴─────────────────────┐
         ▼                                           ▼
┌──────────────────────────┐             ┌──────────────────────────┐
│  MeleeCombatConfig       │             │ GodotCharacterVisual     │
│  - Golpe 1: step = 0     │             │ - Normalización de clip  │
│  - Golpe 2: step = 650   │             │   (progress * length)    │
│  - Golpe 3: step = 1800  │             │ - Stepped 15 FPS ágil    │
│  - Cancel window activo  │             │ - Sockets universales    │
└──────────────────────────┘             └──────────────────────────┘
```

### 1.1 Curva de Impulso Progresiva en `MeleeCombatConfig`
- **Golpe 1 (Slash 1)**: `attack_1_step_fx32 = 0` (0.0 m/s). No desplaza al personaje en el primer golpe.
- **Golpe 2 (Slash 2)**: `attack_2_step_fx32 = 650` (~9.5 m/s durante sus frames de impulso).
- **Golpe 3 (Finisher)**: `attack_3_step_fx32 = 1800` (~26.3 m/s, lunge notable y potente).
- **Cancel Window para combo fluido**:
  - Se añade `attack_1_combo_cancel_frame = 12` y `attack_2_combo_cancel_frame = 12` (inmediatamente después de la fase activa del hitbox).
  - Si el jugador bufferiza el siguiente golpe, el ataque encadena fluidamente sin tener que esperar frames muertos de recuperación pasiva.

### 1.2 Encadenamiento y Reseteo en `MeleeCombatCore`
- Si no hay pulsación de `[A]` durante la ventana activa, `_buffered_next_combo` permanece falso. Al expirar `attack_total_frames`, el personaje transiciona limpiamente a `STATE_IDLE`.
- Cualquier ataque posterior parte desde cero en `STATE_ATTACK_1` estático.

### 1.3 Normalización de Animación en `GodotCharacterVisualAdapter`
- **Problema de tosquedad resuelto**: Las animaciones GLTF de 0.8s se reproducían a tiempo real durante un ataque de solo 0.3s, cortándose al 30% del recorrido.
- **Solución**: Mapear el tiempo transcurrido en el estado de ataque a la duración esperada del ataque (`progress = clampf(stepped_time / attack_duration, 0.0, 1.0)`), escalando `seek_pos = progress * anim.length`.
- Esto garantiza que el swing completo de espada de KayKit (`Slice Horizontal`, `Slice Diagonal`, `Chop`) se ejecute al 100% en sincronía con el hitbox y el impulso frontal a 15 FPS stepped.
- Compatibilidad universal de sockets: garantizar que tanto `RightHandSocket` como `handslot_r` se expongan y reconozcan sin romper ninguna prueba de integración.

---

## 2. Archivos a Modificar

| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/combat/melee_combat_config.gd` | **Modificar** | Ajustar `attack_1_step_fx32 = 0`, impulsos progresivos y frames de cancel window. |
| `game/src/core/combat/melee_combat_core.gd` | **Modificar** | Permitir encadenamiento inmediato al terminar fase activa cuando hay buffer. |
| `game/src/adapters/godot_character_visual_adapter.gd` | **Modificar** | Normalización de reproducción de animaciones de ataque y sockets universales. |
| `game/tests/unit/test_melee_combat.gd` | **Modificar** | Pruebas unitarias de RN-01 (impulso progresivo 0 -> moderado -> fuerte) y RN-02 (reseteo a Golpe 1). |

---

## 3. Contratos y Métricas

### 3.1 Nuevos Campos en `MeleeCombatConfig`
```gdscript
var attack_1_step_fx32: int = 0      # 0 m/s (estático)
var attack_2_step_fx32: int = 650    # ~9.5 m/s
var attack_3_step_fx32: int = 1800   # ~26.3 m/s

var attack_1_combo_cancel_frame: int = 12
var attack_2_combo_cancel_frame: int = 12
```

---

## 4. Estrategia de Pruebas y Mocks (Obligatorio)

### Pruebas Unitarias Automatizadas (`.\test.cmd`)
1. **`test_melee_combat.gd`**:
   - `test_attack_1_step_forward_is_completely_static`: Verifica que en Golpe 1 `get_step_forward_velocity` sea estrictamente `Vector3.ZERO`.
   - `test_attack_2_step_forward_is_moderate_and_attack_3_is_large_lunge`: Verifica que el paso 2 sea > 0 y que el paso 3 sea notablemente mayor (más del doble) que el paso 2.
   - `test_spaced_out_attacks_reset_to_static_attack_1`: Comprueba que esperar sin presionar [A] resetea a IDLE y que el siguiente ataque vuelve a ser el Golpe 1 estático.
   - `test_early_combo_chain_cancels_recovery_when_buffered`: Comprueba que presionar [A] en fase activa transiciona inmediatamente al paso 2 en el cancel frame.
2. **Suite Completa de Regresión**:
   - Validar que las 99 pruebas existentes sigan pasando al 100%.

---

## 5. Riesgos y Consideraciones Técnicas
- El ajuste de `attack_1_step_fx32 = 0` no debe alterar el micro-impulso de las pruebas existentes que asumían desplazamiento en el golpe 1; se actualizarán las aserciones de `test_melee_combat.gd` para reflejar la nueva regla de negocio formal (RN-01).
