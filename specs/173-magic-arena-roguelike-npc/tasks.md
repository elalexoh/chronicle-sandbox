# Tareas: NPC Mago Configurador, Casteo Libre y Arena Roguelike

- **Spec**: `specs/101-magic-arena-roguelike-npc/spec.md`
- **Plan**: `specs/101-magic-arena-roguelike-npc/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Núcleo Puro (`core/`)
- [x] **T01**: Implementar `SpellDeckTuning` (`game/src/core/magic/spell_deck_tuning.gd`).
- [x] **T02**: Añadir `instant_cast_mode` (disparo en movimiento y en el aire con `[Y]` / `[A]` sin arma) y soporte de `SpellDeckTuning` en `MagicCasterCore`.
- [x] **T03**: Implementar `MagicArenaWaveCore` (`game/src/core/arena/magic_arena_wave_core.gd`) y los 3 arquetipos en `EnemyBestiaryCatalog`.

## Fase 2: Pruebas Unitarias (`tests/unit/`)
- [x] **T04**: Crear `game/tests/unit/test_magic_arena_roguelike.gd` cubriendo casteo libre aéreo, tuning y oleadas.

## Fase 3: Adaptadores, UI del NPC Mago y Arena (`adapters/` & `scenes/`)
- [x] **T05**: Añadir `spawn_wave_enemy()` en `GodotCombatArenaAdapter` y crear `GodotMagicWizardUI` (`game/src/adapters/ui/godot_magic_wizard_ui.gd`) con 2 pestañas.
- [x] **T06**: Integrar el NPC Mago (`GodotNpcInteractable`), `GodotMagicWizardUI` y `MagicArenaWaveCore` en `TestArena.tscn` y `test_arena.gd`.

## Fase 4: Verificación y Documentación
- [x] **T07**: Ejecutar `.\test.cmd` completo y actualizar `docs/contexto_proyecto.md`.
