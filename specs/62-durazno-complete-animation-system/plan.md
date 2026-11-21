# Plan Técnico: Sistema Integral de Animaciones de Durazno

- **ID**: `62-durazno-complete-animation-system`
- **Fase SDD**: Plan (Fase 2)
- **Fecha**: 2026-11-15

---

## 1. Arquitectura Técnica

### 1.1 Módulos Afectados
1. `game/src/core/character_visual_config.gd`:
   - Añadir `walk_speed_threshold: float = 0.1` (frente a `run_speed_threshold: float = 3.5`).
   - Añadir `durazno_jump_animation_path: String = "res://assets/models/characters/deeply/Jumping.fbx"`.
   - Añadir `walk_animation_speed: float = 0.75` y `run_animation_speed: float = 1.15`.

2. `game/src/core/character_visual_core.gd`:
   - En `_resolve_target_state`:
     Soportar tanto `STATE_RUN` como `STATE_WALK` según el umbral de velocidad.

3. `game/src/adapters/godot_character_visual_adapter.gd`:
   - En `_load_external_animations_if_present()`:
     Cargar `Jumping.fbx` para Durazno e inyectar `"Durazno_Jump"` y `"Jump"` con `LOOP_NONE`.
   - En `_resolve_clip_name(STATE_JUMP_FALL)`:
     Priorizar `["Durazno_Jump", "Jump", "Jump_Idle", ...]` antes del fallback a Idle.
   - En `_apply_gltf_animation`:
     Habilitar la reproducción continua del reproductor con `speed_scale` dinámico (evitando congelar en 0.0), asignando cadencia de paso adecuada a cada estado.

4. `game/src/scenes/showroom/animation_showroom_level.gd`:
   - Desactivar `lock_horizontal_movement = false` por defecto para permitir desplazamiento libre.
   - Cambiar atajo de Pausa de `KEY_SPACE` a `KEY_P` para no interceptar el botón de salto `KEY_SPACE`.

5. `game/tests/unit/test_durazno_full_animation_lifecycle.gd`:
   - Nueva suite exhaustiva de pruebas unitarias cubriendo IDLE, WALK, RUN, JUMP, COMBATE y SHOWROOM.
