# Hito 1: Mazmorra Tutorial

- **Milestone**: `Hito 1: Mazmorra Tutorial`
- **Objetivo**: Cerrar la Mazmorra Tutorial jugable de principio a fin (`stage_01_movement` a `stage_05_magic`), garantizando paridad de mecánicas, retos de sala, feedback visual/HUD y retorno al Hub Central.

## [H1-F01] Cierre de Flujo y Retos de las 5 Salas Tutorial (`stage_01` a `stage_05`)
- **Labels**: `sdd:feature`, `area:scenes`
- **Descripción**: Validar y pulir la progresión continua entre `stage_01_movement.tscn` y `stage_05_magic.tscn`, puertas Norte-Sur y evaluación de retos en `tutorial_level.gd`.
  - [x] `[H1-F01-T01]` Auditar y documentar el estado actual de `stage_01_movement.tscn` a `stage_05_magic.tscn` y `tutorial_dungeon.tres` | `area:scenes` | Archivo: `game/levels/tutorial/tutorial_dungeon.tres` | Verificar: `.\test.cmd` + revisión de 5 stages
  - [x] `[H1-F01-T02]` Verificar apertura de puertas Norte-Sur y persistencia de retos completados al avanzar entre salas | `area:core` | Archivo: `game/levels/tutorial/tutorial_level.gd` | Verificar: `test_tutorial_stages.gd` en `.\test.cmd`
  - [x] `[H1-F01-T03]` Validar transición continua y spawn del jugador en `stage_02_combat.tscn` y `stage_03_loot.tscn` | `area:scenes` | Archivo: `game/levels/tutorial/stage_02_combat.tscn` | Verificar: `test_all_tutorial_stages_cyclops.gd` en `.\test.cmd`

## [H1-F02] Puzzles, Lift & Carry y Magia en Salas 4 y 5
- **Labels**: `sdd:feature`, `area:adapters`
- **Descripción**: Asegurar que los retos de Lift & Carry, interruptores/pedestales (`stage_04_puzzles`) y Target Ring / Altar (`stage_05_magic`) funcionen con paridad 1:1 en el orquestador universal.
  - [x] `[H1-F02-T01]` Verificar interacción de interruptores, pedestales y objetos cargables en `stage_04_puzzles.tscn` | `area:adapters` | Archivo: `game/levels/tutorial/stage_04_puzzles.tscn` | Verificar: `test_lift_and_carry.gd` y `test_tutorial_level.gd`
  - [x] `[H1-F02-T02]` Verificar lanzamiento de magia con `[Y]` y activación de objetivo elemental en `stage_05_magic.tscn` | `area:adapters` | Archivo: `game/levels/tutorial/stage_05_magic.tscn` | Verificar: `test_magic_target_ring.gd` y `test_tutorial_level.gd`

## [H1-F03] Cierre de Mazmorra, Portal de Retorno y HUD Tutorial
- **Labels**: `sdd:feature`, `area:scenes`
- **Descripción**: Completar la experiencia de cierre de la Mazmorra Tutorial con portal de retorno al Hub Central y paridad universal de controles/menús.
  - [x] `[H1-F03-T01]` Verificar activación y transición del `ReturnCrystalPortal` al completar la última sala hacia `hub_level.tscn` | `area:adapters` | Archivo: `game/src/adapters/level/return_crystal_portal.gd` | Verificar: `test_return_crystal_portal.gd` en `.\test.cmd`
  - [x] `[H1-F03-T02]` Validar paridad de controles, menús (`START`/Config) y sesión global durante toda la Mazmorra Tutorial | `area:core` | Archivo: `game/levels/tutorial/tutorial_level.gd` | Verificar: `test_tutorial_input_and_combat.gd` y `test_global_session_parity.gd`
