# Plan Técnico: Stats Multi-Personaje, XP/Niveles y Árbol de Habilidades

- **Spec Asociada**: `specs/113-multi-character-progression-and-skill-tree/spec.md`
- **Fecha**: 2026-11-21

## 1. Arquitectura y Diseño de Solución
Se mantiene la arquitectura limpia `Core (RefCounted) -> Ports -> Adapters (Godot)`:
1. **Núcleo de Progresión (`ProgressionCore`)**: Encapsula nivel (`1..10`), XP acumulada, curva determinista de XP, crecimiento de stats base por rol (`durazno` vs `cruzado`) y otorgamiento de `1 SP` por nivel.
2. **Núcleo de Árbol de Habilidades (`SkillTreeCore`)**: Define el grafo por personaje dividido en 3 ramas (`COMBAT`, `SURVIVAL`, `MAGIC`), validación de prerequisitos, consumo de `SP`, agregación de bonos de stats y `mechanic_flags` extensibles.
3. **Fichas Multi-Personaje (`PartyRosterCore` + extensión de `ClavatStatsCore`)**:
   - `ClavatStatsCore` incorpora opcionalmente `role_id`, `ProgressionCore` y `SkillTreeCore` manteniendo por defecto los valores originales de Clavat (`120 HP`, `14 ATK`, `8 DEF`, `12 MAG`) para 100% de retrocompatibilidad.
   - `PartyRosterCore` administra las 2 fichas independientes (`"durazno"` y `"cruzado"`) y expone `grant_party_xp(amount)` para repartir el 100% de la XP a ambos personajes.
4. **Identidad Provisional de `El Cruzado`**:
   - `PlayerSessionCore` expone los perfiles del PoC (`durazno` y `cruzado`, usando `Durazno_Walking.fbx` con tinte azul acero provisional para `cruzado`).
   - `CharacterVisualPort` y `GodotCharacterVisualAdapter` soportan `set_character_tint(color)`.
5. **XP desde Combate**:
   - `CombatTargetCore` agrega `xp_reward` y `consume_xp_reward()` (una sola entrega por muerte, reiniciada en `respawn()`).
6. **Menú `START` (`StartMenuCore` + Vista)**:
   - Se añade `TAB_SKILLS = 4` (`TAB_COUNT = 5`), preservando los índices existentes (`0..3`) y permitiendo alternar personaje (`durazno`/`cruzado`) y desbloquear nodos en el árbol desde Mando, Teclado y Ratón.

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/rpg/progression_core.gd` | Crear | Nivel, XP, curva hasta Lv.10, roles (`durazno`/`cruzado`) y SP |
| `game/src/core/rpg/skill_tree_core.gd` | Crear | Árbol de 3 ramas por personaje, prerequisitos, bonos y `mechanic_flags` |
| `game/src/core/rpg/party_roster_core.gd` | Crear | Contenedor de las 2 fichas del PoC y `grant_party_xp()` |
| `game/src/core/rpg/clavat_stats_core.gd` | Modificar | Integrar `ProgressionCore` y `SkillTreeCore` en cálculo de stats |
| `game/src/core/player/player_session_core.gd` | Modificar | Perfiles del PoC (`durazno`, `cruzado` con tinte provisional) y roster de sesión |
| `game/src/core/combat/combat_target_core.gd` | Modificar | `xp_reward` y `consume_xp_reward()` único por muerte |
| `game/src/core/ports/character_visual_port.gd` | Modificar | Añadir `set_character_tint(color: Color)` |
| `game/src/adapters/godot_character_visual_adapter.gd` | Modificar | Aplicar tinte visual provisional para `El Cruzado` |
| `game/src/core/ui/start_menu_core.gd` | Modificar | Añadir `TAB_SKILLS`, selección de personaje y desbloqueo de nodos |
| `game/src/adapters/godot_combat_arena_adapter.gd` | Modificar | Conectar `consume_xp_reward()` al derrotar enemigos con `PartyRosterCore` |
| `game/tests/unit/test_multi_character_progression.gd` | Crear | Suite unitaria completa para roles, XP compartida, niveles, árbol y menú |

## 3. Contratos, Modelos e Interfaces
- `ProgressionCore.add_xp(amount: int) -> Dictionary`: retorna `{"leveled_up": bool, "old_level": int, "new_level": int, "sp_gained": int}`.
- `SkillTreeCore.unlock_node(node_id: String, progression: ProgressionCore) -> Dictionary`: retorna `{"ok": bool, "reason": String}`.
- `PartyRosterCore.grant_party_xp(amount: int) -> Dictionary`: reparte `100%` de `amount` a `durazno` y `cruzado`.
- `CombatTargetCore.consume_xp_reward() -> int`: retorna `xp_reward` una única vez mientras `!is_alive()`.

## 4. Estrategia de Pruebas y Mocks (Obligatorio)
- **Fakes utilizados**: `FakeCharacterVisual`, `FakePlayerInput` (existentes en `game/tests/fakes/`).
- **Casos de prueba unitarios** (`test_multi_character_progression.gd`):
  - Stats diferenciados entre `durazno` y `cruzado` en Nivel 1.
  - Ganancia de XP compartida, subida múltiple de nivel, tope en Nivel 10 y rechazo de XP <= 0.
  - Desbloqueo en `SkillTreeCore` (validación de prerequisitos, consumo de `SP`, aislamiento entre personajes y suma inmediata a `get_max_hp()` / `get_total_atk()` / `get_total_def()` / `get_total_mag()`).
  - `CombatTargetCore.consume_xp_reward()` (entrega única por muerte y reset en `respawn()`).
  - Navegación y desbloqueo en `StartMenuCore` (`TAB_SKILLS` y actualización en `TAB_STATUS`).
  - Propagación de `set_character_tint()` hacia `CharacterVisualPort`.

## 5. Riesgos y Consideraciones Técnicas
- **Compatibilidad de índices en `StartMenuCore`**: Colocar `TAB_SKILLS = 4` al final evita romper cualquier test previo que asuma `TAB_OPTIONS == 3`, aunque debemos revisar si algún test valida `TAB_COUNT == 4` o el wrap con `L/R`.
- **Modelo provisional**: Al usar `Durazno_Walking.fbx` con tinte para `El Cruzado`, el tinte debe aplicarse por instancia de material/mesh para no teñir a `Durazno` al mismo tiempo.
