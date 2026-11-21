# Tareas: Controlador de Personaje y Magia Agnósticos a la Escena

- **Spec**: `specs/21-scene-agnostic-character-controller/spec.md`
- **Plan**: `specs/21-scene-agnostic-character-controller/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Entrada Universal y Menús
- [x] **T01**: Modificar `PlayerInputPort` y `GodotPlayerInputAdapter` para restringir el salto en teclado a `KEY_SPACE` (eliminando `KEY_X`) y agregar métodos explícitos de menú `is_menu_confirm_just_pressed()` (`(A)` Xbox / Enter) y `is_menu_cancel_just_pressed()` (`(B)` Xbox / ESC).
- [x] **T02**: Actualizar `FakePlayerInput` y dobles de prueba para implementar los nuevos métodos de menú.
- [x] **T03**: Actualizar `StartMenuCore` para usar `is_menu_cancel_just_pressed()` para cerrar y `is_menu_confirm_just_pressed()` para confirmar, evitando que presionar `(B)` altere opciones.

## Fase 2: Adaptador Visual Universal de Magia
- [x] **T04**: Crear `game/src/adapters/godot_magic_visual_adapter.gd` encapsulando el haz de luz vertical, anillo rotatorio a 2.8 rad/s, etiqueta 3D con nombre de hechizo y multiplicador de stack, anillos fijados y pilares de explosión elemental (`SpellBurstEffect`).
- [x] **T05**: Crear pruebas unitarias `game/tests/unit/test_magic_visual_adapter.gd` para verificar instanciación limpia, renderizado seguro en headless y ciclo de vida de efectos.

## Fase 3: Integración en Nivel Bosque y Tutorial
- [x] **T06**: Modificar `game/levels/forest/forest_level.gd`: erradicar el doble `poll_frame()` en `_physics_process` (restaurando el salto inmediato), integrar `GodotMagicVisualAdapter` y alinear el desplazamiento del *Target Ring* con la cámara activa.
- [x] **T07**: Actualizar `game/tests/unit/test_forest_level.gd` incorporando pruebas para el salto reactivo con `KEY_SPACE`, cierre de menú con `JOY_BUTTON_B` sin alterar pixelado, y casteo con el nuevo adaptador visual de magia.

## Fase 4: Verificación y Documentación
- [x] **T08**: Ejecutar la suite completa mediante `.\test.cmd` y confirmar que el 100% de las pruebas pasen en verde (133/133 PASS).
- [x] **T09**: Actualizar `docs/contexto_proyecto.md` registrando la especificación 21 como `Completado`.
