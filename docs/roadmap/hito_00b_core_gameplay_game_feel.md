# Hito 0B: Core Gameplay & Game Feel (Agnóstico a la Escena)

- **Milestone**: `Hito 0B: Core Gameplay & Game Feel`
- **Objetivo**: Mecánicas universales de locomoción 60 Hz `FX32`, combate melee, magia *Target Ring*, animaciones stepped/Mixamo, cámara isométrica e input unificado.

## [H0B-F01] Locomoción 60 Hz FX32, Cámara Dinámica e Input Universal
- **Labels**: `sdd:feature`, `area:core`
- **Descripción**: Movimiento de 8 direcciones, salto con gravedad natural y collider dinámico, cámara teleobjetivo NDS con presets contextuales y soporte teclado/mando.
  - [x] `[H0B-F01-T01]` `PlayerLocomotionCore` (FX32 / 60 Hz / 8-Dir) y sincronización dinámica de collider en salto/aterrizaje | `area:core` | Archivo: `game/src/core/locomotion/player_locomotion_core.gd` | Verificar: `test_player_locomotion.gd`, `test_jump_collider_and_landing_sync.gd`
  - [x] `[H0B-F01-T02]` `FollowCameraCore`, `ContextualCameraCore`, `InputDeviceCore` y atajos D-Pad de cámara | `area:core` | Archivo: `game/src/core/camera/follow_camera_core.gd` | Verificar: `test_follow_camera.gd`, `test_contextual_camera.gd`, `test_dpad_camera_shortcuts.gd`

## [H0B-F02] Combate Melee, Armas Modulares y Game Feel Retro
- **Labels**: `sdd:feature`, `area:core`
- **Descripción**: Combo 1-2-3, ataque cargado, Jump Attack con gravedad natural y aterrizaje cancelable, `BoneAttachment3D` dual, estelas de espada y chispas retro.
  - [x] `[H0B-F02-T01]` `MeleeCombatCore` (Combo 1-2-3 / SpinCharge / JumpAttack / Hitstop) + `CombatResolverCore` | `area:core` | Archivo: `game/src/core/combat/melee_combat_core.gd` | Verificar: `test_melee_combat.gd`, `test_jump_attack_natural_gravity.gd`, `test_jump_attack_landing_feedback.gd`
  - [x] `[H0B-F02-T02]` `WeaponVisualProfile` + `BoneAttachment3D` dual, `SwordRibbonTrailMesh` y reacciones de impacto en superficie | `area:adapters` | Archivo: `game/src/adapters/godot_character_visual_adapter.gd` | Verificar: `test_modular_weapon_attachment.gd`, `test_sword_slash_trail.gd`, `test_surface_impact_reactions.gd`

## [H0B-F03] Magia (Target Ring / Spell Stacking) y Pipeline Visual NDS
- **Labels**: `sdd:feature`, `area:core`
- **Descripción**: Canalización `[Y]`, *Ring Lock* `[L]`, *Spell Stacking*, *Impact Frame*, explosión volumétrica, animaciones Mixamo/Blender 15 FPS stepped y silueta X-Ray.
  - [x] `[H0B-F03-T01]` `MagicCasterCore`, *Target Ring*, *Spell Stacking* y `GodotMagicVisualAdapter` (*Impact Frame* + Burst 3D) | `area:core` | Archivo: `game/src/core/magic/magic_caster_core.gd` | Verificar: `test_magic_target_ring.gd`, `test_anime_impact_frame.gd`, `test_volumetric_spell_burst.gd`
  - [x] `[H0B-F03-T02]` `CharacterVisualCore` (15 FPS stepped, Blob Shadow, `Durazno`/`Annia` Mixamo FBX, aterrizaje cancelable) y silueta X-Ray | `area:adapters` | Archivo: `game/src/core/visual/character_visual_core.gd` | Verificar: `test_character_visual.gd`, `test_durazno_full_animation_lifecycle.gd`, `test_character_occlusion_silhouette.gd`
