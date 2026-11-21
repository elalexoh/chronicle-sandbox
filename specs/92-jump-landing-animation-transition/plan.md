# Plan Técnico: Transición de Aterrizaje Cancelable (`STATE_LANDING`)

- **Spec Asociada**: `specs/92-jump-landing-animation-transition/spec.md`
- **Fecha**: 2026-11-18

## 1. Arquitectura y Diseño de Solución
Se extiende la máquina de estados pura `CharacterVisualCore` con el estado `STATE_LANDING` (`CharacterVisualConfig.STATE_LANDING = "LANDING"`), activado únicamente cuando la transición proviene de `STATE_JUMP_FALL` hacia reposo en suelo (`STATE_IDLE`), y cancelado instantáneamente ante cualquier input de movimiento, salto, postura mágica o combate.

En la capa de adaptador (`GodotCharacterVisualAdapter`), para los modelos Mixamo (`Durazno` y `Annia`) se extrae el tramo real de amortiguación de aterrizaje de `Jumping.fbx` (`1.04s` hasta `1.32s` o `raw_jump.length`, con `lock_hips_in_place = true` y `LOOP_NONE`) como `Durazno_Land` / `Annia_Land` / `Land` dentro de la `AnimationLibrary` aislada por instancia. Durante `STATE_LANDING` y en la salida hacia `STATE_IDLE`, se aplica `landing_blend_time` para garantizar un cross-fade suave tanto en Mixamo como en rigs sin clip dedicado (Kenney, KayKit, Orc).

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/character_visual_config.gd` | Modificar | Añadir constante `STATE_LANDING` y propiedades `landing_duration_sec`, `landing_blend_time`, `landing_clip_start_t`, `landing_clip_end_t`. |
| `game/src/core/character_visual_core.gd` | Modificar | Gestionar estado transitorio `_is_landing` cancelable al instante (`JUMP_FALL -> LANDING -> IDLE`) sin afectar `JUMP_ATTACK`. |
| `game/src/adapters/godot_character_visual_adapter.gd` | Modificar | Extraer `Durazno_Land` / `Annia_Land` / `Land` de `Jumping.fbx`, resolver `STATE_LANDING` en `_resolve_clip_name` y aplicar `landing_blend_time` al volver a `IDLE`. |
| `game/src/adapters/godot_player_controller.gd` | Modificar | Exponer `@export` `landing_duration_sec` y `landing_blend_time` en el Inspector y propagarlos a `_visual_config`. |
| `game/tests/unit/test_durazno_transitions_and_landing.gd` | Modificar | Añadir pruebas unitarias con `FakeCharacterVisual` y con `GodotPlayerController`/`GodotCharacterVisualAdapter` cubriendo RN-01 a RN-05. |
| `docs/contexto_proyecto.md` | Modificar | Documentar `92-jump-landing-animation-transition` en el historial y matriz canónica. |

## 3. Contratos, Modelos e Interfaces
- `CharacterVisualConfig.STATE_LANDING := "LANDING"`
- `CharacterVisualConfig.landing_duration_sec: float = 0.18`
- `CharacterVisualConfig.landing_blend_time: float = 0.14`
- `CharacterVisualConfig.landing_clip_start_t: float = 1.04`
- `CharacterVisualConfig.landing_clip_end_t: float = 1.32`
- `CharacterVisualCore.is_landing() -> bool`

## 4. Estrategia de Pruebas y Mocks (Obligatorio)
- **Mocks / Fakes requeridos**: Uso de `FakeCharacterVisual` (`CharacterVisualPort`) para validar de forma pura y determinista en `CharacterVisualCore` las transiciones `JUMP_FALL -> LANDING -> IDLE`, la cancelación inmediata por movimiento/salto/ataque/magia y la exclusión de `JUMP_ATTACK`.
- **Casos de prueba unitarios**:
  1. `JUMP_FALL -> LANDING -> IDLE` completando `landing_duration_sec`.
  2. Cancelación inmediata de `STATE_LANDING` ante movimiento (`WALK`/`RUN`), salto (`JUMP_FALL`), magia (`CASTING_STANCE`) o ataque (`ATTACK_1`).
  3. `JUMP_ATTACK` al aterrizar no dispara `STATE_LANDING`.
  4. `Durazno_Land` y `Land` presentes en `AnimationPlayer` (y en `PlayerCharacter/AnimationPlayer`), con pistas válidas y sin afectar `Durazno_Walking`.
  5. Exports `landing_duration_sec` y `landing_blend_time` en `GodotPlayerController` sincronizados con `CharacterVisualConfig`.
- **Verificación**: Ejecutar `.\test.cmd` completo en verde.

## 5. Riesgos y Consideraciones Técnicas
- Verificar la duración real de `Jumping.fbx` al recortar `[1.04, 1.32]`: si `raw_jump.length <= 1.04`, evitar crear un clip vacío y usar fallback a `Idle` con `landing_blend_time`.
- Asegurar que `test_durazno_full_animation_lifecycle.gd` (que valida el aterrizaje en física real tras 1 tick) siga pasando o refleje correctamente el paso por `STATE_LANDING` hacia `STATE_IDLE`.
