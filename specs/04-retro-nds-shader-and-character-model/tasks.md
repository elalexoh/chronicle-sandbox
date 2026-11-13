# Tareas: Shader Retro NDS y Modelo de Personaje Clavat

- **Spec**: `specs/04-retro-nds-shader-and-character-model/spec.md`
- **Plan**: `specs/04-retro-nds-shader-and-character-model/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Preparación, Contratos y Mocks
- [x] **T01**: Crear el shader espacial `game/assets/shaders/retro_nds.gdshader` con `render_mode vertex_lighting, cull_back;`, soporte de textura `filter_nearest` y cuantización de color `RGB555` estilo Nintendo DS (`RN-01`).
- [x] **T02**: Crear `game/src/core/character_visual_config.gd` (`CharacterVisualConfig`) y `game/src/core/character_visual_port.gd` (`CharacterVisualPort`) con tipado estático estricto.
- [x] **T03**: Crear el doble de prueba `game/tests/fakes/fake_character_visual.gd` (`FakeCharacterVisual`) heredando de `CharacterVisualPort`.

## Fase 2: Implementación Core y Adaptadores
- [x] **T04**: Implementar `game/src/core/character_visual_core.gd` (`CharacterVisualCore`) con resolución determinista de estados (`IDLE`, `RUN`, `JUMP_FALL`, `CASTING_STANCE`), acumulador stepped a `15 FPS` (`RN-03`, `RN-04`) y cálculo matemático de *Blob Shadow* (`RN-05`).
- [x] **T05**: Implementar `game/src/adapters/godot_character_visual_adapter.gd` (`GodotCharacterVisualAdapter`) con carga de `.glb` o generación de malla Chibi Low-Poly articulada de Clavat con `RightHandSocket` (Espada), `LeftHandSocket` (Escudo), texturas pixel-art `64x64` Nearest con `retro_nds.gdshader`, animación stepped y proyección de `BlobShadow` con `RayCast3D` (`RN-01`, `RN-02`, `RN-05`).
- [x] **T06**: Actualizar `game/src/adapters/godot_player_controller.gd` para integrar `CharacterVisualCore` y `GodotCharacterVisualAdapter` reemplazando la cápsula placeholder y exponiendo el estado visual.

## Fase 3: Pruebas Unitarias, Auditoría y Documentación
- [x] **T07**: Crear la suite unitaria `game/tests/unit/test_character_visual.gd` cubriendo todos los escenarios (`RN-01` a `RN-05`) y casos borde con `FakeCharacterVisual` y verificación del adaptador/shader.
- [x] **T08**: Ejecutar `.\test.cmd`, auditar con la checklist de `godot-code-review` y actualizar `docs/contexto_proyecto.md` y `specs/04-retro-nds-shader-and-character-model/tasks.md`.
- [x] **T09**: Crear script Clean CLI `.\fetch_assets.cmd` para descargar e importar los modelos `.glb` reales CC0 de **Kenney** (principal: `kenney_character.glb`) y **KayKit** (`kaykit_knight.glb`) en `game/assets/models/characters/`, aplicarles el shader retro NDS y validar con `.\test.cmd`.
