# Tareas: Nuevas Animaciones de Combo/Dash de Durazno y Adaptación de Mecánicas

- **Spec**: `specs/202-durazno-combo-dash-animations-and-mechanics/spec.md`
- **Plan**: `specs/202-durazno-combo-dash-animations-and-mechanics/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Preparación, Exportación Blender y Contratos
- [x] **T01**: Resolver estado Gitflow (abrir rama `feature/202-durazno-combo-dash-animations-and-mechanics` desde `development` tras resguardar `201`) y verificar respaldo intacto de `durazno_lowpoly.glb` / `durazno_animations.*`.
- [x] **T02**: Recortar en Blender (`durazno_animations.blend` / `PropB_FULL_COMBO_PREVIEW`) los 6 clips (`Durazno_Attack_1`, `Durazno_Attack_2`, `Durazno_Attack_3`, `Durazno_Charge_Stance`, `Durazno_Charge_Attack`, `Durazno_Dash`), corregir el flip de `f80`, convertir `Hips` horizontal a *in-place* y exportar a `game/assets/models/characters/durazno/durazno_combo_v2.glb`.
- [x] **T03**: Actualizar contratos y configuración base: `PlayerInputPort`, `InputDeviceCore`, `CharacterVisualConfig` (`STATE_DASH` + `durazno_combo_v2_path`) y `FakePlayerInput`.

## Fase 2: Implementación Core y Adaptadores
- [x] **T04**: Implementar timings calibrados, salto corto `ATTACK_3`, estocada frontal `CHARGE_ATTACK` y estado `STATE_DASH` (impulso 8-dir, i-frames, cooldown y cancel de `FOLLOW_THROUGH`) en `MeleeCombatConfig` y `MeleeCombatCore`.
- [x] **T05**: Actualizar `CombatResolverCore` (alcance frontal `charge_attack_reach`) y `CharacterVisualCore` (`STATE_DASH` a 60 Hz continuos).
- [x] **T06**: Implementar input de Dash (`KEY_CTRL` + `LT`/`RT` con *input latch*) en `GodotPlayerInputAdapter` e integrar `STATE_DASH`, salto `ATTACK_3` e i-frames en `GodotPlayerController`.
- [x] **T07**: Integrar carga de `durazno_combo_v2.glb`, resolución de `STATE_DASH` y ajuste de VFX de estocada frontal en `GodotCharacterVisualAdapter`.

## Fase 3: Pruebas Unitarias, Documentación y Verificación
- [x] **T08**: Actualizar y ampliar `test_melee_combat.gd`, `test_input_device_core.gd`, `test_player_input_adapter.gd` y agregar verificación de `durazno_combo_v2.glb`.
- [x] **T09**: Ejecutar `.\test.cmd` completo (sin regresiones en `test_keyboard_controls_redesign.gd` ni auditorías) y actualizar `docs/contexto_proyecto.md` (Sección 6 Tabla Canónica de Controles y Matriz si aplica).
