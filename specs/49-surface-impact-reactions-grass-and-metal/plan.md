# Plan Técnico: Reacciones de Impacto por Superficie (Chispas Metálicas vs Efectos de Pasto Distintivos)

- **Spec ID**: `specs/49-surface-impact-reactions-grass-and-metal`
- **Fecha**: 2026-11-13
- **Fase**: SDD Fase 2 (Plan)

---

## 1. Arquitectura y Módulos Afectados

```mermaid
flowchart TD
    subgraph CORE["game/src/core/combat/"]
        CTC["CombatTargetCore\n- surface_material ('metal', 'flesh', 'wood')"]
        CRC["CombatResolverCore\n- resolve_active_hitbox(..., surface_material)"]
        CFP["CombatFeedbackPort\n- on_hit_landed(..., surface_material)"]
    end

    subgraph ADAPTERS["game/src/adapters/"]
        GCA["GodotCombatArenaAdapter\n- on_hit_landed -> disparador de chispas en metal"]
        GPC["GodotPlayerController\n- puente entre eventos de impacto y visual adapter"]
        GCVA["GodotCharacterVisualAdapter\n- RetroSparksParticles (solo metal)\n- GrassBladesParticles (Golpes 1 y 2)\n- GrassTurfParticles (Golpe 3 finisher)\n- GrassSwirlParticles (Ataque giratorio 360°)\n- detect_ground_surface_type()"]
    end

    subgraph TESTS["game/tests/unit/"]
        TST["test_surface_impact_reactions.gd\n- verifica aire limpio\n- verifica chispas en metal\n- verifica 3 variantes de pasto"]
    end

    CRC --> CFP
    CTC --> CRC
    CFP --> GCA
    GCA --> GCVA
    GPC --> GCVA
    TST --> CORE
    TST --> ADAPTERS
```

---

## 2. Archivos a Modificar y Crear

1. **`game/src/core/combat/combat_target_core.gd`**:
   - Añadir variable `_surface_material: String = "metal"`.
   - Exponer `get_surface_material() -> String` y `set_surface_material(mat: String) -> void`.
2. **`game/src/core/combat/combat_feedback_port.gd`**:
   - Actualizar firma de `on_hit_landed`:
     `on_hit_landed(target_id: String, damage: int, world_position: Vector3, is_heavy_hit: bool, surface_material: String = "metal")`.
3. **`game/src/core/combat/combat_resolver_core.gd`**:
   - Pasar `target.get_surface_material()` en la llamada a `_feedback_port.on_hit_landed`.
4. **`game/src/adapters/godot_combat_arena_adapter.gd`**:
   - Adaptar `on_hit_landed` para recibir `surface_material` y disparar chispas de impacto cuando sea `"metal"`.
5. **`game/src/adapters/godot_character_visual_adapter.gd`**:
   - Retirar la llamada incondicional a `emit_slash_sparks` durante los giros al aire.
   - Implementar `detect_ground_surface_type() -> String` evaluando el collider del `_ground_raycast` o el tipo de mapa (`"grass"` para césped, `"metal"`, `"stone"`).
   - Crear emisores de partículas dedicados en `_character_root`:
     - `_grass_blades_particles` (`CPUParticles3D`): Briznas verdes direccionales con velocidad y dispersión angular hacia adelante para Golpe 1 y 2.
     - `_grass_turf_particles` (`CPUParticles3D`): Estallido vertical de tierra/polvo marrón + briznas para el impacto de suelo del Golpe 3.
     - `_grass_swirl_particles` (`CPUParticles3D`): Vórtice anular 360° de hojas verdes a radio $1.85\text{m}$ con emisión tangencial para el Spin Attack.
   - Métodos públicos de activación: `emit_metal_sparks()`, `emit_grass_slash()`, `emit_grass_turf_gouge()`, `emit_grass_spin_swirl()`.
6. **`game/tests/unit/test_surface_impact_reactions.gd`**:
   - Suite unitaria para validar aislamiento de tajos en el aire, activación exclusiva de chispas en metal y las tres respuestas diferenciadas en pasto.

---

## 3. Estrategia de Verificación y Clean CLI

- Ejecutar `.\test.cmd` garantizando que pasen las pruebas anteriores (239) más las nuevas pruebas de superficies (>243 tests).
- Comprobar que no haya errores de transformaciones fuera de árbol (`is_inside_tree()`).
