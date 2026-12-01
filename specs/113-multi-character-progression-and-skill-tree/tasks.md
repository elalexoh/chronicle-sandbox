# Tareas: Stats Multi-Personaje, XP/Niveles y Árbol de Habilidades

- **Spec**: `specs/113-multi-character-progression-and-skill-tree/spec.md`
- **Plan**: `specs/113-multi-character-progression-and-skill-tree/plan.md`

## Lista de Tareas
- [x] **T-01**: Crear `ProgressionCore` (`game/src/core/rpg/progression_core.gd`) con roles (`durazno`, `cruzado`), curva de XP hasta Nivel 10, `1 SP` por nivel y subidas múltiples.
- [x] **T-02**: Crear `SkillTreeCore` (`game/src/core/rpg/skill_tree_core.gd`) con 3 ramas (`COMBAT`, `SURVIVAL`, `MAGIC`) por personaje, validación de prerequisitos, bonos y `mechanic_flags`.
- [x] **T-03**: Extender `ClavatStatsCore` y crear `PartyRosterCore` (`game/src/core/rpg/party_roster_core.gd`) para fichas independientes y `grant_party_xp()`.
- [x] **T-04**: Añadir perfil provisional de `El Cruzado` en `PlayerSessionCore` (mismo modelo `Durazno_Walking.fbx` con tinte azul acero) y soporte `set_character_tint()` en `CharacterVisualPort` / `GodotCharacterVisualAdapter`.
- [x] **T-05**: Añadir `xp_reward` y `consume_xp_reward()` en `CombatTargetCore`, conectando el otorgamiento de XP en `GodotCombatArenaAdapter`.
- [x] **T-06**: Extender `StartMenuCore` con `TAB_SKILLS` (y datos de Nivel/XP/SP en `TAB_STATUS`), manteniendo compatibilidad con pestañas existentes.
- [x] **T-07**: Escribir suite `game/tests/unit/test_multi_character_progression.gd`, actualizar `docs/contexto_proyecto.md` (Matriz Canónica) y validar `.\test.cmd` al 100% en verde.
