# Plan Técnico: Estandarización de Personajes Jugables y Paridad de Combate

- **Spec Asociada**: `specs/71-playable-character-standardization-and-combat-parity/spec.md`
- **Fecha**: 2026-11-15

## 1. Arquitectura y Diseño de Solución
1. **Catálogo de Personajes Limpio (`PlayerSessionCore`)**:
   - Reducir `MODEL_CATALOG` a los 4 modelos válidos: `durazno`, `cubito`, `annia`, `orc`.
   - Limpiar cualquier referencia residual en `clavat_equipment_catalog.gd` o sesiones.
2. **Inyección y Resolución de Animaciones en `GodotCharacterVisualAdapter`**:
   - Para **Annia**: Cargar e inyectar `res://assets/models/characters/deeply/Jumping.fbx` en `_load_external_animations_if_present()` con nombre `"Annia_Jump"` y alias `"Jump"`.
   - Para **Durazno**: Asegurar que `STATE_JUMP_FALL` mapee a `"Durazno_Jump"` y que en `STATE_JUMP_ATTACK` no se detenga la animación bruscamente.
   - Para **Orco** y **Cubito**: Asegurar que resuelvan `"idle"`, `"walk"`, `"jump"` correctamente desde sus recursos GLTF.
3. **Mecánica de Ataque Melee y Jump Attack Unificada**:
   - En `_has_native_attack_anim(state_name)`: si un modelo solo tiene un único clip de ataque para los 3 golpes o carece de diferenciación de combo (como Annia con solo Great_Sword_Slash o Cubito sin animaciones de ataque), permitir que la cinemática procedural de espada (`_sword_pivot` y rotación de torso/hombro) oriente la espada en cada golpe del combo (Ataque 1 horizontal, Ataque 2 revés, Ataque 3 tajo vertical).
   - En rigs FBX/Mixamo (Skeleton3D): conectar `_right_arm_node` o un pivot de compensación en el socket de la mano derecha (`RightHandSocket`) para que el tajo de espada funcione igual que en Cubito y KayKit.
4. **Instanciación Declarativa en Escena Tutorial (`tutorial_level.tscn`)**:
   - Agregar nodo `PlayerCharacter` (`res://src/scenes/player/player_character.tscn`) como hijo de `SubViewportContainer/SubViewport/ArenaGeometry/PlayerCharacter`.
   - Exponer `@export var player_node: GodotPlayerController` en `tutorial_level.gd`.
   - En `_builder_adapter.build_arena()`, verificar si ya existe un `GodotPlayerController` en la escena y reutilizarlo defensivamente sin duplicar.

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/player/player_session_core.gd` | Modificar | Catálogo con 4 modelos válidos (retirar Caballero Clavat y Guerrero Esqueleto) |
| `game/src/adapters/godot_character_visual_adapter.gd` | Modificar | Carga de `Jumping.fbx` para Annia, cinemática de ataque de espada para FBX/Mixamo y Jump Attack |
| `game/src/adapters/godot_arena_builder_adapter.gd` | Modificar | Detección y reutilización defensiva de `PlayerCharacter` en árbol de escena |
| `game/levels/tutorial/tutorial_level.gd` | Modificar | `@export var player_node: GodotPlayerController` y reutilización de nodo visual |
| `game/levels/tutorial/tutorial_level.tscn` | Modificar | Serialización de la instancia `PlayerCharacter` |
| `game/tests/unit/test_playable_characters_standardization.gd` | Crear | Pruebas unitarias de catálogo, animaciones de los 4 modelos, combo de 3 golpes y jump attack |
| `game/tests/unit/test_player_session_core.gd` | Modificar | Validar catálogo de 4 modelos sin Clavat ni Esqueleto |
| `game/tests/unit/test_universal_player_scene.gd` | Modificar | Validar presencia de `PlayerCharacter` en `tutorial_level.tscn` |
| `docs/contexto_proyecto.md` | Modificar | Actualizar catálogo oficial y matriz canónica |

## 3. Contratos, Modelos e Interfaces
- Catálogo de `PlayerSessionCore`:
  ```gdscript
  const MODEL_CATALOG: Array[Dictionary] = [
      {"id": "durazno", "name": "Durazno", "path": "res://assets/models/characters/durazno/Durazno_Walking.fbx", ...},
      {"id": "cubito", "name": "Kenney Cubito", "path": "res://assets/models/characters/kenney_character.glb", ...},
      {"id": "annia", "name": "Annia", "path": "res://assets/models/characters/deeply/Annia.fbx", ...},
      {"id": "orc", "name": "Orco Guerrero", "path": "res://assets/models/characters/kenney_orc.glb", ...}
  ]
  ```

## 4. Estrategia de Pruebas y Mocks (Obligatorio)
- **Unit Tests**:
  - `test_playable_characters_standardization.gd`:
    1. Verificar que el catálogo contiene exactamente 4 modelos y no contiene `clavat_knight` ni `skeleton`.
    2. Instanciar `GodotCharacterVisualAdapter` con cada uno de los 4 modelos y verificar que `_resolve_clip_name` resuelve clips no vacíos para `STATE_IDLE`, `STATE_WALK`, `STATE_RUN` y `STATE_JUMP_FALL`.
    3. Verificar que en los 4 modelos, los estados `STATE_ATTACK_1`, `STATE_ATTACK_2`, `STATE_ATTACK_3` y `STATE_JUMP_ATTACK` mueven la espada `_sword_pivot` y activan la estela de corte `_slash_arc_mesh`.
    4. Verificar que `tutorial_level.tscn` contiene `PlayerCharacter` instanciado y que no se duplica en `_ready()`.
- **Suite de Regresión**: `.\test.cmd` ejecutando todas las pruebas en verde.

## 5. Riesgos y Consideraciones Técnicas
- Al usar `BoneAttachment3D` en Skeleton3D de Mixamo (Annia/Durazno), la rotación del hueso de la mano puede competir con la rotación procedural de la espada. Añadiremos un nodo `SwordSocketPivot` intermedio para garantizar que la orientación del tajo sea limpia y sin torsiones.
