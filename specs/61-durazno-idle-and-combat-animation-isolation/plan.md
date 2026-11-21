# Plan Técnico: Aislamiento Estricto de Caminata e Integración de Idle para Durazno

- **ID**: `61-durazno-idle-and-combat-animation-isolation`
- **Fase SDD**: Plan (Fase 2)
- **Fecha**: 2026-11-15

---

## 1. Arquitectura Técnica y Flujo de Animación

```mermaid
flowchart TD
    StateInput["Estado de Animación (state_name)"] --> MatchState{"¿Qué estado es?"}

    MatchState -->|STATE_WALK / STATE_RUN| WalkBranch["Candidatos: Durazno_Walking, Walk, etc.\nReproducir animación de marcha\nRebote vertical armónico Y = bob"]
    MatchState -->|STATE_IDLE| IdleBranch["Candidatos: Durazno_Idle, Idle, etc.\nReproducir reposo cíclico\nPosición Y = 0.0"]
    MatchState -->|COMBATE / CARGA / MAGIA| ActionBranch{"¿Tiene clip específico de ataque/magia?"}

    ActionBranch -->|Sí| PlayAction["Reproducir clip de ataque\nPosición Y = 0.0"]
    ActionBranch -->|No (Fallback Seguro)| PlayIdlePost["Fallback a IDLE (Durazno_Idle / Idle)\nNUNCA reproducir WALK\nPosición Y = 0.0"]
```

---

## 2. Modificaciones Específicas en Archivos

### 2.1 [game/src/core/character_visual_config.gd](file:///e:/www/Deeply/clone-ffcc/game/src/core/character_visual_config.gd)
- Actualizar `durazno_idle_animation_path` para apuntar a:
  `"res://assets/models/characters/durazno/Durazno_Breathing_Idle.fbx"`.
- Añadir fallback para buscar `Durazno_Idle.fbx` si el archivo principal no existiera.

### 2.2 [game/src/adapters/godot_character_visual_adapter.gd](file:///e:/www/Deeply/clone-ffcc/game/src/adapters/godot_character_visual_adapter.gd)
1. **Inyección en `_load_external_animations_if_present()`**:
   - Cargar `Durazno_Breathing_Idle.fbx` (o `durazno_idle_animation_path`) e inyectar el clip en el `AnimationPlayer` con nombres canónicos `"Durazno_Idle"` e `"Idle"` con `loop_mode = Animation.LOOP_LINEAR`.
   - Renombrar el clip base si `mixamo_com` estaba presente para evitar ambigüedades.
2. **Refactorización de `_resolve_clip_name(state_name)`**:
   - Para estados de combate y magia (`STATE_CHARGING`, `STATE_CHARGE_READY`, `STATE_CASTING_STANCE`, `STATE_ATTACK_1`, etc.), la lista de candidatos prioriza animaciones de ataque, pero su fallback en caso de no existir es la postura de reposo (`Durazno_Idle`, `Idle`).
   - Eliminar `return list[0]` ciego. Si ningún candidato coincide:
     - Si el estado es de combate/magia/idle, buscar un clip de reposo (`"Durazno_Idle"`, `"Idle"`).
     - Si no hay ningún clip de reposo, retornar `""` (detener animación) en lugar de reproducir arbitrariamente la marcha.
   - Retirar `"mixamo_com"` de los candidatos de estados no-caminata para evitar resoluciones no deseadas.
3. **Control del Rebote Vertical ($Y$) en `apply_animation_state`**:
   - Garantizar que `_model_instance.position.y` sea estrictamente `0.0` fuera de `STATE_WALK` y `STATE_RUN`.

---

## 3. Plan de Pruebas Unitarias

Actualizar y crear tests en [game/tests/unit/test_durazno_walking_animation.gd](file:///e:/www/Deeply/clone-ffcc/game/tests/unit/test_durazno_walking_animation.gd):
1. Verificar que `Durazno_Breathing_Idle.fbx` se carga e inyecta `"Durazno_Idle"` e `"Idle"`.
2. Verificar que en `STATE_IDLE` se resuelve `"Durazno_Idle"` o `"Idle"`, y nunca `"Durazno_Walking"`.
3. Verificar que en `STATE_CHARGING`, `STATE_CHARGE_READY`, `STATE_CASTING_STANCE`, `STATE_ATTACK_1`, `STATE_ATTACK_2`, `STATE_ATTACK_3` y `STATE_CHARGE_ATTACK`, la animación resuelta es `"Durazno_Idle"` o `"Idle"` (o `""`) y **NUNCA** `"Durazno_Walking"` ni `"Walk"`.
4. Verificar que en `STATE_WALK` y `STATE_RUN` se resuelve `"Durazno_Walking"` / `"Walk"`.
5. Ejecutar `.\test.cmd` para asegurar cero regresiones.
