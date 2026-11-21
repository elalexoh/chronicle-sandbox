# Plan Técnico: Arco Fluido de Ataque Aéreo y Desacoplamiento Plano de Impactos en Suelo

- **Spec ID**: `specs/50-fluid-jump-attack-arc-and-flat-ground-impacts`
- **Fecha**: 2026-11-13
- **Fase**: SDD Fase 2 (Plan)

---

## 1. Arquitectura y Módulos Afectados

```mermaid
flowchart TD
    subgraph CONTROLLER["game/src/adapters/godot_player_controller.gd"]
        JARC["Inercia Horizontal Preservada en Salto\n- Hangtime: preserva velocity.x / velocity.z\n- Plunge: conserva magnitud horizontal máxima"]
    end

    subgraph VISUAL["game/src/adapters/godot_character_visual_adapter.gd"]
        PIVOT["_visual_pivot\n(Pitch X=0, Roll Z=0 estricto)"]
        GIMP["GroundImpactShockwaveMesh\n(Hijo de _visual_pivot, Y=0.02, plano horizontal)"]
        TURF["GrassTurfParticles\n(Hijo de _visual_pivot, Y=0.02, eyección vertical UP)"]
        ROOT["_character_root\n(Solo inclina torso/brazos/espada)"]
    end

    subgraph TESTS["game/tests/unit/"]
        TST["test_jump_attack_arc_and_flat_impacts.gd"]
    end

    JARC --> VISUAL
    PIVOT --> GIMP
    PIVOT --> TURF
    PIVOT --> ROOT
    TST --> CONTROLLER
    TST --> VISUAL
```

---

## 2. Modificaciones Concretas

1. **`game/src/adapters/godot_player_controller.gd`**:
   - En `step_physics`:
     - Al entrar en `is_jump_attack_hangtime()`, no anular `velocity = Vector3.ZERO`. Mantener los componentes `velocity.x` y `velocity.z`, y amortiguar suavemente la componente vertical `velocity.y = maxf(velocity.y * 0.7, -2.0)`.
     - En `is_jump_attack_plunging()`, conservar la magnitud de avance horizontal acumulada del salto `horiz_mag = maxf(Vector2(velocity.x, velocity.z).length(), step_vel.length())`, guiándola hacia adelante sin frenar la carrera previa.
2. **`game/src/adapters/godot_character_visual_adapter.gd`**:
   - En `_build_ground_impact_mesh`:
     - Agregar `_ground_impact_mesh` a `_visual_pivot` en lugar de `_character_root`.
     - Fijar `position.y = 0.02` y `rotation = Vector3.ZERO` absoluto respecto al plano del suelo.
   - En `_build_grass_particles`:
     - Agregar `_grass_turf_particles` a `_visual_pivot` en lugar de `_character_root`, situándolo en `position = Vector3(0.0, 0.02, 0.60)` para que su dispersión hacia arriba sea vertical (`Vector3.UP`) y perfectamente nivelada.
   - En `apply_animation_state`:
     - En `STATE_ATTACK_3` y `STATE_JUMP_ATTACK`, actualizar la posición $Z$ del disco plano en `_visual_pivot` sin alterar sus rotaciones $X$ y $Z$ que deben permanecer estrictamente en `0.0`.
3. **`game/tests/unit/test_jump_attack_arc_and_flat_impacts.gd`**:
   - Test unitario que valida que el salto en carrera con ataque no anula la velocidad horizontal ($> 2.0\text{ m/s}$).
   - Test unitario que valida que `_ground_impact_mesh` tiene rotación $X = 0, Z = 0$ y normal perpendicular al suelo incluso cuando el torso/root del personaje está inclinado.

---

## 3. Estrategia de Verificación y Clean CLI

- Ejecutar `.\test.cmd` garantizando que los 244 tests previos pasen sin regresión y la nueva suite verifique la física fluida y el plano horizontal.
