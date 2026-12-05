# Plan Técnico: NPC Mago Configurador, Casteo Libre y Arena Roguelike

- **Spec Asociada**: `specs/101-magic-arena-roguelike-npc/spec.md`
- **Fecha**: 2026-12-02

## 1. Arquitectura y Diseño de Solución
1. **Núcleo Puro (`game/src/core/magic/` y `game/src/core/arena/`):**
   - `SpellDeckTuning` (`game/src/core/magic/spell_deck_tuning.gd`): `RefCounted` que almacena cartas habilitadas/orden y multiplicadores (`damage_multiplier`, `spread_multiplier`, `multicast_bonus`), aplicando el ajuste al `CastState` compilado por `SpellCompiler`.
   - `MagicCasterCore` (`game/src/core/magic/magic_caster_core.gd`): añade `instant_cast_mode: bool`, `set_spell_deck_tuning()`, y soporte de disparo instantáneo con `[Y]` just-pressed (o `[A]` sin arma) en suelo o aire sin bloquear locomoción.
   - `PlayerLocomotionCore` (`game/src/core/locomotion/player_locomotion_core.gd`): cuando `instant_cast_mode` está activo, no entra en postura estática de Target Ring al pulsar `[Y]`.
   - `MagicArenaWaveCore` (`game/src/core/arena/magic_arena_wave_core.gd`): `RefCounted` puro que controla tiempo de oleada, kills, spawns perimetrales de los 3 arquetipos (`GOBLIN_RUNNER`, `GOBLIN_MAGE`, `SKELETON_TANK`) y transiciones `PREPARING -> ACTIVE -> INTERMISSION`.
2. **Capa de Adaptadores (`game/src/adapters/`):**
   - `EnemyBestiaryCatalog` + `GodotCombatArenaAdapter`: añadir soporte para los 3 arquetipos activos (`GOBLIN_RUNNER` perseguidor rápido, `GOBLIN_MAGE` a distancia y `SKELETON_TANK` tanque con carga) con spawn dinámico en tiempo real (`spawn_wave_enemy(...)`).
   - `GodotMagicWizardUI` (`game/src/adapters/ui/godot_magic_wizard_ui.gd`): panel modal de 2 pestañas (`TabContainer`: *Modo de Casteo* y *Mezclador de Hechizos*) conectado al `GodotNpcInteractable` de `TestArena.tscn`.
   - `TestArena.tscn` + `test_arena.gd`: integra el NPC Mago, el HUD de oleada (Oleada, Tiempo, Bajas, Estado), el spawner de oleadas y el botón/tecla para iniciar oleada siguiente.

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/magic/spell_deck_tuning.gd` | Crear | Mezclador de cartas y multiplicadores (`RefCounted`). |
| `game/src/core/arena/magic_arena_wave_core.gd` | Crear | Director puro de oleadas estilo Vampire Survivors / Roguelike. |
| `game/src/core/magic/magic_caster_core.gd` | Modificar | Modo `instant_cast_mode` (sin bloqueo, funciona en el aire) + tuning. |
| `game/src/core/enemy/enemy_bestiary_catalog.gd` | Modificar | Añadir arquetipos `GOBLIN_RUNNER` y `SKELETON_TANK` (junto a `GOBLIN_MAGE`). |
| `game/src/adapters/godot_combat_arena_adapter.gd` | Modificar | Spawn dinámico de enemigos de oleada y comportamiento de carga/persecución. |
| `game/src/adapters/ui/godot_magic_wizard_ui.gd` | Crear | UI modal de 2 pestañas del NPC Mago. |
| `game/src/scenes/magic/test_arena.gd` / `.tscn` | Modificar | Añadir NPC Mago, `MagicArenaWaveCore` y HUD de oleadas. |
| `game/tests/unit/test_magic_arena_roguelike.gd` | Crear | Tests unitarios de casteo libre aéreo, tuning, oleadas y arquetipos. |
| `docs/contexto_proyecto.md` | Modificar | Actualizar Matriz Canónica con los nuevos módulos. |

## 3. Estrategia de Pruebas y Mocks
- Pruebas unitarias en `test_magic_arena_roguelike.gd` usando `FakePlayerInput` y `FakeMagicFeedback` para validar:
  - Casteo instantáneo corriendo y saltando (`is_on_floor = false`) sin `_is_channeling`.
  - `SpellDeckTuning` multiplicando daño, dispersión y multicast y reordenando cartas.
  - `MagicArenaWaveCore` avanzando oleadas, contabilizando kills y generando los 3 arquetipos dentro de los límites.
