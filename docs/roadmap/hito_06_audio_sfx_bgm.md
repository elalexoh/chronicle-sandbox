# Hito 6: Audio, SFX y Música Estilo NDS

- **Milestone**: `Hito 6: Audio, SFX y Música NDS`
- **Objetivo**: Dotar al Vertical Slice de arquitectura de audio desacoplada (`AudioPort` en Core + adaptador Godot), efectos de sonido de combate/magia/UI y música ambiental/combate estilo Nintendo DS.

## [H6-F01] Arquitectura Desacoplada de Audio (`AudioPort`) y Bus Mixer
- **Labels**: `sdd:feature`, `area:core`
- **Descripción**: Definir el puerto de audio en `src/core/` para disparar eventos sonoros desde locomoción, combate, magia, loot y menús sin acoplar el núcleo a `AudioStreamPlayer`.
  - [ ] `[H6-F01-T01]` Crear `AudioPort` en `src/core/ports/` y `FakeAudioPort` para pruebas unitarias headless | `area:core` | Archivo: `game/src/core/ports/audio_port.gd` | Verificar: Nuevo `test_audio_port.gd` en `.\test.cmd`
  - [ ] `[H6-F01-T02]` Implementar `GodotAudioAdapter` con pool de `AudioStreamPlayer`/`AudioStreamPlayer3D` y buses (`Master`, `BGM`, `SFX`) integrados al menú Config | `area:adapters` | Archivo: `game/src/adapters/audio/godot_audio_adapter.gd` | Verificar: Test de buses y volumen en `.\test.cmd`

## [H6-F02] SFX de Combate, Magia, UI y Música Ambiental (BGM)
- **Labels**: `sdd:feature`, `area:adapters`
- **Descripción**: Integrar librerías `.ogg`/`.wav` CC0 estilo retro DS para golpes, estelas, hechizos, pickups, menús y pistas BGM de Aldea, Mazmorra y Jefe.
  - [ ] `[H6-F02-T01]` Conectar eventos de `MeleeCombatCore`, `MagicCasterCore`, `LootSystemCore` y `StartMenuCore` con SFX dedicados | `area:adapters` | Archivo: `game/src/adapters/audio/godot_audio_adapter.gd` | Verificar: Pruebas unitarias con `FakeAudioPort` en `.\test.cmd`
  - [ ] `[H6-F02-T02]` Configurar pistas BGM con cross-fade entre Aldea (`hub_level`), Mazmorra (`tutorial`/`crystal`) y Jefe | `area:scenes` | Archivo: `game/src/adapters/audio/godot_bgm_director.gd` | Verificar: Test de transición BGM en `.\test.cmd`
