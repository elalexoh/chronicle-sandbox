# Tareas: Perfil Canónico de Mando, Erradicación de Conflictos y Suite de Pruebas Robustas

- **Spec**: `specs/34-gamepad-profile-and-test-hardening/spec.md`
- **Plan**: `specs/34-gamepad-profile-and-test-hardening/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

---

## Fase 1: Perfil Canónico de Controles y Erradicación de Conflictos
- [x] **T01**: Actualizar `InputDeviceCore` (`game/src/core/input/input_device_core.gd`) para definir el perfil canónico sin atajos conflictivos en el D-Pad en gameplay y con leyendas limpias de ayuda.
- [x] **T02**: Erradicar el doble despacho en `forest_level.gd` y `main.gd`, eliminando la mutación del cursor en `_unhandled_input` y los atajos directos de D-Pad en gameplay (pixelado/colorimetría), delegando el 100% de la navegación de menú en `step_menu()`.

## Fase 2: Blindaje de Pruebas Unitarias (Test Hardening)
- [x] **T03**: Crear la suite `test_player_input_adapter.gd` (`game/tests/unit/test_player_input_adapter.gd`) validando `GodotPlayerInputAdapter` (vector D-pad, deadzone, multi-gamepad, detección de flancos y navegación precisa de menús sin dobles pulsaciones).
- [x] **T04**: Ampliar `test_magic_target_ring.gd` con pruebas para combinaciones avanzadas de *Spell Stacking* (`Gravity`, `Holy`), tiers superiores (`Blizzara/ga`, `Thundara/ga`, `Cura/ga`) y límites de capacidad de Magicite en Altares.
- [x] **T05**: Ampliar `test_clavat_equipment.gd` con pruebas para mitigación de daño con defensa (`take_damage`), mínimo garantizado de 1 HP, bonos de daño y recálculo de vida con armaduras.

## Fase 3: Verificación y Cierre
- [x] **T06**: Ejecutar la suite completa mediante `.\test.cmd`, verificar 100% de tests en verde con cero fugas de memoria y actualizar `docs/contexto_proyecto.md` con la especificación 34 y la matriz canónica actualizada.
