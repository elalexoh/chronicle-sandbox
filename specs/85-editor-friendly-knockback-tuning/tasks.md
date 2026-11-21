# Tareas: Ajuste de Knockback de Combate en el Inspector

- **ID**: `85-editor-friendly-knockback-tuning`
- **Spec**: [spec.md](file:///e:/www/Deeply/clone-ffcc/specs/85-editor-friendly-knockback-tuning/spec.md)
- **Plan**: [plan.md](file:///e:/www/Deeply/clone-ffcc/specs/85-editor-friendly-knockback-tuning/plan.md)
- **Fecha**: 2026-11-16

## Lista de Tareas

- [x] **T1. Extender `CombatTargetCore` con `knockback_multiplier` y `knockback_damping`**
  - [x] Añadir setters/getters y aplicar multiplicador en `apply_hit()` y damping efectivo en `step_target()`.

- [x] **T2. Exponer controles `@export` de Knockback en `CombatTargetMarker` y `GodotCombatArenaAdapter`**
  - [x] Añadir `knockback_multiplier` y `knockback_damping` en `CombatTargetMarker` y propagarlos en `GodotCombatArenaAdapter.setup_targets_from_config()`.

- [x] **T3. Exponer controles `@export` de Knockback en `GodotPlayerController` y vincular `CombatResolverCore`**
  - [x] Añadir `@export_group("Combat & Knockback Tuning")` en `GodotPlayerController`.
  - [x] Conectar `player.get_combat_config()` con `CombatResolverCore` en `tutorial_level.gd` y `main.gd`.

- [x] **T4. Pruebas Unitarias y Verificación**
  - [x] Añadir tests en `game/tests/unit/test_melee_combat.gd`.
  - [x] Ejecutar `.\test.cmd` y actualizar `docs/contexto_proyecto.md`.
