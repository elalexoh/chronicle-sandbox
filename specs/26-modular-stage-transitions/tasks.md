# Tareas: Transiciones Modulares entre Stages y Escenas (`Modular Transitions`)

- **Spec**: `specs/26-modular-stage-transitions/spec.md`
- **Plan**: `specs/26-modular-stage-transitions/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

---

## Fase 1: Shaders y Núcleo Lógico Puro (Core)
- [x] **T01**: Migrar y adaptar `transition.gdshader` en `game/src/shaders/transitions/transition.gdshader` con uniforms para factor, gradiente y texturas de forma.
- [x] **T02**: Implementar `ScreenTransitionCore` en `game/src/core/transition/screen_transition_core.gd` (`RefCounted`) con máquina de estados FSM (`IDLE`, `FADING_OUT`, `COVERED`, `FADING_IN`), cálculo determinista de progreso y bloqueo de input.

## Fase 2: Adaptador Visual y Suite de Pruebas
- [x] **T03**: Implementar `GodotScreenTransitionAdapter` en `game/src/adapters/godot_screen_transition_adapter.gd` sobre `CanvasLayer` (layer 100), vinculando el shader a un `ColorRect` a pantalla completa con soporte de máscaras procedurales (Diamond / Iris).
- [x] **T04**: Crear la suite de pruebas unitarias `game/tests/unit/test_screen_transition.gd` y registrarla en `game/tests/run_tests.gd`, validando estados, cálculo monótono de progreso, disparo de callbacks en `COVERED` y ejecución segura en modo headless.

## Fase 3: Escena Sandbox y Navegación de Escenas
- [x] **T05**: Crear la escena interactiva `game/src/scenes/sandbox_transitions.tscn` y `sandbox_transitions.gd` para previsualizar, calibrar duraciones y disparar cada preset con teclado y gamepad.
- [x] **T06**: Integrar transiciones fluidas en el cambio de Stages de la Mazmorra Tutorial en `game/src/scenes/main.gd` y en el selector inicial `game/src/scenes/boot_selector.gd`.

## Fase 4: Auditoría, Verificación y Documentación
- [x] **T07**: Ejecutar `.\test.cmd` verificando el 100% de tests en verde, aplicar checklist de `godot-code-review` y registrar el nuevo subsistema en la Matriz Canónica de `docs/contexto_proyecto.md`.