# Tareas: Sistema Modular de Compilación y Lanzamiento de Hechizos

- **Spec**: `specs/100-modular-spell-compiler/spec.md`
- **Plan**: `specs/100-modular-spell-compiler/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Núcleo de Datos y Compilador Puro (`game/src/core/magic/`)
- [x] **T01**: Implementar `CastState` (`game/src/core/magic/cast_state.gd`) con estadísticas acumulativas, clonado de rama y construcción de entradas de proyectil.
- [x] **T02**: Implementar `SpellCard` (`game/src/core/magic/spell_card.gd`) y las 4 subclases (`ProjectileSpellCard`, `ModifierSpellCard`, `MulticastSpellCard`, `TriggerSpellCard`).
- [x] **T03**: Implementar `SpellCompiler` (`game/src/core/magic/spell_compiler.gd`) con evaluación recursiva de `MULTICAST` y `TRIGGER` documentada paso a paso.
- [x] **T04**: Integrar `spell_deck` y `on_modular_spell_cast` en `MagicFeedbackPort` y `MagicCasterCore` manteniendo compatibilidad total con *Magicite*.

## Fase 2: Pruebas Unitarias y Fakes (`game/tests/`)
- [x] **T05**: Actualizar `FakeMagicFeedback` y crear `game/tests/unit/test_spell_compiler.gd` cubriendo los escenarios de `spec.md` y la integración con `MagicCasterCore`.
- [x] **T06**: Ejecutar `.\test.cmd` y verificar que toda la suite existente + nueva pase al 100%.

## Fase 3: Adaptadores 3D, Cartas `.tres` y `TestArena.tscn`
- [x] **T07**: Implementar `GenericProjectile3D`, `SpellSpawner` y `SpellRing3D` en `game/src/adapters/magic/`, conectando `GodotMagicVisualAdapter` y `GodotMagicSystemOrchestrator`.
- [x] **T08**: Crear los 6 recursos `.tres` en `game/assets/resources/magic_cards/` y montar `game/src/scenes/magic/TestArena.tscn` + su script controlador.

## Fase 4: Verificación Final y Documentación
- [x] **T09**: Validar carga de `TestArena.tscn`, ejecutar `.\test.cmd` completo y actualizar `docs/contexto_proyecto.md`.
