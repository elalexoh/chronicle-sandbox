# Hito 5: Party System e IA Aliada

- **Milestone**: `Hito 5: Party System e IA Aliada`
- **Objetivo**: Habilitar grupo de hasta 4 personajes (1 jugador + aliados IA) con cambio de líder en tiempo real (`L`/`R`), cooperación en combate/*Spell Stacking* y arquitectura lista para Yuke, Selkie y Lilty.

## [H5-F01] Gestión de Grupo y Cambio de Líder (`L`/`R`)
- **Labels**: `sdd:feature`, `area:core`
- **Descripción**: Crear el núcleo de Party para administrar miembros activos, rotación de líder con `L`/`R` y transferencia inmediata del control/cámara.
  - [ ] `[H5-F01-T01]` Implementar `PartyManagerCore` (lista de miembros, líder activo, rotación `L`/`R`, preservación de estado/HP/Magicite) | `area:core` | Archivo: `game/src/core/party/party_manager_core.gd` | Verificar: Nuevo `test_party_manager_core.gd` en `.\test.cmd`
  - [ ] `[H5-F01-T02]` Conectar cambio de líder en `GodotPlayerController` y `FollowCameraCore` sin duplicar lógica por escena | `area:adapters` | Archivo: `game/src/adapters/godot_player_controller.gd` | Verificar: `test_universal_player_scene.gd` y test de cambio de líder

## [H5-F02] IA Aliada Cooperativa y Extensibilidad de Tribus
- **Labels**: `sdd:feature`, `area:core`
- **Descripción**: Permitir que los aliados controlados por IA sigan al líder, ataquen enemigos cercanos, alineen su *Target Ring* para *Spell Stacking* y soporten perfiles base de Clavat, Yuke, Selkie y Lilty.
  - [ ] `[H5-F02-T01]` Implementar `PartyAllyAiCore` (seguimiento en formación, asistencia melee y sincronización de *Target Ring* con el líder) | `area:core` | Archivo: `game/src/core/party/party_ally_ai_core.gd` | Verificar: Nuevo `test_party_ally_ai.gd` en `.\test.cmd`
  - [ ] `[H5-F02-T02]` Definir `TribeProfileConfig` desacoplado (Clavat base + stubs extensibles de Yuke, Selkie y Lilty) | `area:core` | Archivo: `game/src/core/rpg/tribe_profile_config.gd` | Verificar: Test de perfiles de tribu en `.\test.cmd`
