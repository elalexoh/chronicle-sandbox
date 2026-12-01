# Tareas: Piloto de Integración de Juicee (Game Feel 3D)

- **Spec**: `specs/131-juicee-game-feel-pilot/spec.md`
- **Plan**: `specs/131-juicee-game-feel-pilot/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Preparación, Contratos y Mocks
- [ ] **T01**: Descargar/copiar `addons/juicee/` (MIT) desde `Kelpekk/Juicee`, habilitar el plugin en `game/project.godot` y ejecutar `.\test.cmd` para validar compatibilidad headless cero-errores.
- [ ] **T02**: Crear el puerto puro `game/src/core/ports/game_feel_port.gd` y el doble de prueba `game/tests/fakes/fake_game_feel_port.gd`.

## Fase 2: Implementación del Adaptador y Piloto Aislado
- [ ] **T03**: Implementar `game/src/adapters/vfx/godot_juicee_feedback_adapter.gd` con soporte `@export` en Inspector, guards `is_instance_valid()` y degradación null-safe.
- [ ] **T04**: Crear la escena piloto `game/src/scenes/sandbox_juicee_pilot.tscn` (y script `.gd`) reutilizando `GodotPlayerController`, cámara isométrica y un objetivo de combate, configurando un `JuiceePlayer` con secuencias nombradas (`melee_hit`, `jump_takeoff`, `jump_land`, `hit_flash`).
- [ ] **T05**: Validar compatibilidad con `retro_nds.gdshader` / `painterly_character.gdshader` (usando `Shader Parameter` si `Flash` no aplica) y con `GodotFollowCameraAdapter` (`Shake 3D` sin conflicto de posición), documentando qué tweens ad-hoc de `adapters/` conviene reemplazar en la siguiente fase.

## Fase 3: Pruebas Unitarias y Verificación
- [ ] **T06**: Implementar `game/tests/unit/test_juicee_pilot_adapter.gd` cubriendo disparo de secuencias, `enabled = false`, `juicee_player = null` y verificación de aislamiento de `src/core/`.
- [ ] **T07**: Ejecutar `.\test.cmd` completo en verde, pasar auditoría `godot-code-review` y actualizar la Matriz Canónica en `docs/contexto_proyecto.md`.
