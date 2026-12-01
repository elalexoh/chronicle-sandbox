# Plan Técnico: Ciclo de Combate de 4 Fases Estilo Smash Bros

- **Spec Asociada**: `specs/130-smash-four-phase-combat-animation/spec.md`
- **Fecha**: 2026-11-29

## 1. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/combat/melee_combat_config.gd` | Modificar | Añadir `attack_1_faf_frame`, `attack_2_faf_frame`, `attack_3_faf_frame` |
| `game/src/core/combat/melee_combat_core.gd` | Modificar | Constantes `PHASE_*`, `get_attack_phase()` y cancelación temprana por movimiento/salto/ataque en FAF |
| `game/src/adapters/godot_character_visual_adapter.gd` | Modificar | Asegurar `blend = 0.0` al entrar en ataques para `Lead-in` instantáneo en frame 1 |
| `game/assets/models/characters/durazno/durazno_animations.fbx` | Modificar (vía Blender) | Clips `Durazno_Attack_1/2/3` con 4 fases limpias sobre `Armature` de `durazno_lowpoly.fbx` |
| `game/tests/unit/test_smash_four_phase_combat.gd` | Crear | Validar RN-01 y RN-02 |
| `docs/contexto_proyecto.md` | Modificar | Registrar Spec 130 |
