# Plan Técnico: IA de Horda, Drops de XP/Fragmentos, Level-Up Roguelike y Game Feel

- **Spec Asociada**: `specs/102-horde-ai-xp-roguelike-feel/spec.md`
- **Fecha**: 2026-12-02

## 1. Arquitectura y Diseño
1. **Core (`game/src/core/`):**
   - `HordeSteeringCore` (`enemy/horde_steering_core.gd`): calcula repulsión O(N²) ligera (con tope ≤ 35 unidades, <0.05ms) para separar enemigos cercanos en el plano XZ.
   - `EnemyBestiaryCatalog`: añade `build_horde_ai_config(archetype_id)` y `create_horde_ai_core(archetype_id, spawn_pos)`.
   - `MagicArenaWaveCore`: ajusta `max_active_enemies` (18..35), `spawn_interval_sec = 0.6` y lotes de 2..4.
   - `SpellRoguelikeProgressionCore` (`magic/spell_roguelike_progression_core.gd`): XP, niveles, fragmentos, catálogo de mejoras y aplicación sobre `SpellDeckTuning`.
2. **Adapters (`game/src/adapters/`):**
   - `GodotCombatArenaAdapter`: flag `suppress_standard_loot`, `spawn_horde_enemy(...)` usando `build_horde_ai_config`, integración de `HordeSteeringCore` en `step_bestiary_ai`, y micro-hitstop selectivo en `apply_modular_spell_hit` cuando `is_heavy`.
   - `XpShardDrop3D` (`magic/xp_shard_drop_3d.gd`): gema 3D emisiva con rebote inicial y curva de atracción acelerada hacia el jugador.
   - `GodotRoguelikeLevelUpUI` (`ui/godot_roguelike_level_up_ui.gd`): modal con 3 botones/tarjetas de mejora.
   - `TestArena` (`test_arena.gd`): barra de XP en el HUD, spawn de `XpShardDrop3D` al derrotar enemigos y conexión con `GodotRoguelikeLevelUpUI`.
