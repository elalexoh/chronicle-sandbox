# Tareas: Estandarización de Personajes Jugables y Paridad de Combate

- **Spec**: `specs/71-playable-character-standardization-and-combat-parity/spec.md`
- **Plan**: `specs/71-playable-character-standardization-and-combat-parity/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Limpieza del Catálogo y Contratos
- [x] **T01**: Actualizar `PlayerSessionCore.MODEL_CATALOG` en `game/src/core/player/player_session_core.gd` limitándolo a los 4 modelos válidos (Durazno, Cubito, Annia, Orco) y eliminando Caballero Clavat y Guerrero Esqueleto.
- [x] **T02**: Actualizar `game/tests/unit/test_player_session_core.gd` para verificar el nuevo catálogo de 4 personajes.

## Fase 2: Estandarización de Animaciones Básicas (Idle, Walk, Jump)
- [x] **T03**: En `game/src/adapters/godot_character_visual_adapter.gd`, inyectar la animación de salto `Jumping.fbx` para Annia y asegurar que la resolución de clips (`_resolve_clip_name`) devuelva animaciones correctas para `STATE_IDLE`, `STATE_WALK`, `STATE_RUN` y `STATE_JUMP_FALL` en los 4 personajes.
- [x] **T04**: Estandarizar la reproducción y sincronización de salto para evitar cortes o estados congelados en el aire en `godot_character_visual_adapter.gd`.

## Fase 3: Paridad de Combate Melee y Jump Attack
- [x] **T05**: En `game/src/adapters/godot_character_visual_adapter.gd`, asegurar que el combo de 3 golpes (`STATE_ATTACK_1`, `STATE_ATTACK_2`, `STATE_ATTACK_3`) y el `STATE_JUMP_ATTACK` ejecuten la cinemática de espada procedural (`_sword_pivot`), estelas de corte (`_slash_arc_mesh`) y chispas en todos los personajes que carecen de clips nativos completos o diferenciados.
- [x] **T06**: Calibrar los sockets de mano (`RightHandSocket`) y orientación de espada en los modelos Mixamo/FBX (Annia y Durazno) para que el corte de espada sea visible y alineado durante cada golpe del combo y picada aérea.

## Fase 4: Estandarización de Escena Tutorial (Editor-First)
- [x] **T07**: Actualizar `game/src/adapters/godot_arena_builder_adapter.gd` para detectar y reutilizar defensivamente un `PlayerCharacter` preexistente en la jerarquía sin duplicar.
- [x] **T08**: Exponer `@export var player_node: GodotPlayerController` en `game/levels/tutorial/tutorial_level.gd` e instanciar `res://src/scenes/player/player_character.tscn` en `game/levels/tutorial/tutorial_level.tscn`.

## Fase 5: Pruebas Unitarias, Verificación y Documentación
- [x] **T09**: Crear la suite de pruebas unitarias `game/tests/unit/test_playable_characters_standardization.gd` cubriendo catálogo, animaciones de los 4 modelos, combo de 3 golpes y jump attack.
- [x] **T10**: Actualizar `game/tests/unit/test_universal_player_scene.gd` para verificar que la escena `tutorial_level.tscn` contiene `PlayerCharacter`.
- [x] **T11**: Ejecutar la suite completa con `.\test.cmd` verificando 100% de tests pasando en verde con 0 regresiones.
- [x] **T12**: Actualizar `docs/contexto_proyecto.md` en la matriz canónica y registro de specs completadas.
