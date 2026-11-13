# Tareas: Sistema de Magia con `[Y]` (*Target Ring*), Fijación con `[L]` (*Ring Lock*) y Combinación de Hechizos (*Spell Stacking*) (`08-magic-target-ring-and-stacking`)

- **Spec**: `specs/08-magic-target-ring-and-stacking/spec.md`
- **Plan**: `specs/08-magic-target-ring-and-stacking/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Preparación, Contratos y Mocks
- [x] **T01**: Extender `PlayerInputPort`, `GodotPlayerInputAdapter`, `FakePlayerInput` e `InventoryCore` (`consume_magicite` + `is_button_l_just_pressed` / `is_button_r_just_pressed`), y crear `MagicSpellConfig`, `MagicFeedbackPort` y `FakeMagicFeedback`.

## Fase 2: Implementación Core y Adaptadores
- [x] **T02**: Implementar `MagicCasterCore` (`game/src/core/magic/magic_caster_core.gd`) con proyección y movimiento en 8 direcciones del *Target Ring* (`[Y]`), *Ring Lock* (`[L]`), ciclo de *Magicite* (`[R]`), resolución de *Spell Stacking* (`Fire/Fira/Firaga`, `Blizzara`, `Thundaga`, `Cura`, `Gravity`, `Holy`), daño en área y activación del Altar Elemental.
- [x] **T03**: Integrar la vista 3D del *Target Ring*, anillos fijados, efectos de explosión mágica y el Altar Elemental de recarga/prueba en `GodotCombatArenaAdapter` y `main.gd`.

## Fase 3: Pruebas Unitarias y Verificación
- [x] **T04**: Crear la suite de pruebas unitarias `game/tests/unit/test_magic_target_ring.gd` y registrarla en `game/tests/run_tests.gd`.
- [x] **T05**: Ejecutar `.\test.cmd`, auditar con `godot-code-review` y actualizar `docs/contexto_proyecto.md` marcando `08-magic-target-ring-and-stacking` como Completado.
