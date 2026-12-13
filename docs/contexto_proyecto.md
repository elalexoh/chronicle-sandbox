# Contexto Técnico y Constitución del Proyecto: CoralBone (`clone-ffcc`)

> **Separación de Documentos:**  
> - **Diseño de juego, mecánicas, estética y scope:** ver [GDD.md](file:///e:/www/Deeply/clone-ffcc/docs/GDD.md).  
> - **Brechas y ruta crítica del Vertical Slice (PoC):** ver [auditoria_vertical_slice.md](file:///e:/www/Deeply/clone-ffcc/docs/auditoria_vertical_slice.md).  
> - **Historial detallado de features y decisiones atómicas:** ver carpeta `specs/<NN-feature>/`.  
> - **Este documento (`contexto_proyecto.md`):** Constitución técnica, arquitectura hexagonal, estándares de Godot 4 y Matriz Canónica $O(1)$ de módulos.

---

## 1. Propósito y Stack Tecnológico
- **Objetivo:** Recreación educativa de *Final Fantasy Crystal Chronicles* (NDS) construida en **Godot Engine 4.x** con **GDScript** bajo tipado estático estricto (`:=`, tipos explícitos en firmas y retornos).
- **Política de Recursos (100% Legal / Sin ROMs):** Exclusivamente assets propios (Blender) y Open Source (CC0: KayKit, Quaternius, Kenney).
- **Framework de Pruebas:** **GUT / GutTestLite** ejecutado en modo headless mediante `.\test.cmd`.
- **Scripts Clean CLI:**
  - `.\status.cmd`: Estado del repositorio y entorno.
  - `.\test.cmd`: Ejecución unificada de la suite de pruebas unitarias.
  - `.\gitflow.cmd`: Orquestador Gitflow (`feature|release|hotfix start|finish`) con compuerta automática de `.\test.cmd` y merge `--no-ff`.
  - `.\sync-tasks.cmd`: Sincronización de hitos/tareas con GitHub (`-Status`, `-DryRun`, `-Sync`).
  - `.\export_poc_dungeon.cmd`: Exportación aislada de `poc_dungeon` (Windows `x86_64` + `.zip`) restaurando `project.godot`.
  - `.\deploy_itch.cmd`: Conexión y despliegue directo a itch.io vía Butler (`login` / `<usuario>/<proyecto>`).

---

## 2. Constitución Técnica del Equipo Pequeño (Principios Innegociables)
1. **Regla de "Verticalidad Primero":** Toda feature debe ser jugable y verificable en su sandbox/escena de prueba antes de integrarse en la Aldea o Mazmorra final.
2. **Fidelidad 60 Hz & `FX32`:** Físicas y combate deterministas a **60 Hz** (`FX32` donde `1.0 = 4096`) y soporte de cuantización direccional a 8 direcciones (`45°`).
3. **Arquitectura Limpia / Core Puro (`RefCounted`):**
   - Toda regla de negocio vive en `game/src/core/` usando clases `RefCounted` puras, sin acoplamiento a `SceneTree`, nodos 3D ni addons externos.
   - Los nodos de Godot (`CharacterBody3D`, `Area3D`, `MeshInstance3D`, UI) viven en `game/src/adapters/` y se comunican mediante puertos e interfaces con dobles de prueba (`game/tests/fakes/`).
4. **Flujo SDD Estricto y Definition of Done (DoD):**
   - Ciclo obligatorio: `sdd-specify` → `sdd-plan` → `sdd-tasks` → `sdd-implement`.
   - Toda tarea requiere pruebas automatizadas en verde (`.\test.cmd`) y actualización de [GDD.md](file:///e:/www/Deeply/clone-ffcc/docs/GDD.md) (si cambia diseño) o la Matriz Canónica (si cambian rutas/módulos).
5. **Pipeline Visual Retro NDS y Calibración de Color:**
   - Texturas de baja resolución con `filter_nearest` estricto y `vertex_lighting` sin *vertex jitter* agresivo.
   - Tonemapping en `Linear` o `None` (evitando compresión/desaturación de `ACES`/`Filmic`), luz ambiental cálida (`ambient_light_sky_contribution` `0.2–0.4`) y *Hue Shifting* en sombras.
   - **Paridad Model-First (Blender ↔ Godot):** escala (`1u = 1m`), pivote al suelo y *rest pose* se corrigen en Blender (`.blend`/`.glb`/`.fbx`), nunca mediante parches en código GDScript.
6. **Mecánicas Agnósticas a la Escena (`GodotLevelGameplayBootstrap`):**
   - Prohibido duplicar input, físicas, magia o menús por escena. Toda escena jugable delega en `GodotLevelGameplayBootstrap`: (1) `setup(...)`, (2) `step_frame(delta)`, (3) `handle_unhandled_input(event)` y (4) `apply_pixel_scale(scale_val)`.
7. **Editor-First (`@tool` & `@export`):**
   - Todo parámetro visual o de balance se expone con `@export` / `@export_group` / `@export_range` y setters reactivos `@tool` protegidos con `if not Engine.is_editor_hint():`.

---

## 3. Estructura del Repositorio y Arquitectura Hexagonal

```text
clone-ffcc/
├── .agents/                  # Reglas (AGENTS.md) y skills (SDD + Godot 4 / NDS)
├── blender/                  # Fuentes .blend (Model-First)
├── docs/
│   ├── GDD.md                # Diseño de juego, mecánicas, estética y scope
│   ├── contexto_proyecto.md  # Constitución técnica y Matriz Canónica O(1)
│   ├── auditoria_vertical_slice.md
│   └── roadmap/              # Hitos planificados
├── specs/                    # Especificaciones SDD incrementales (<NN-feature>/)
├── game/                     # Proyecto Godot 4.x (project.godot)
│   ├── assets/               # Modelos (.glb/.fbx), texturas (nearest), shaders, recursos (.tres)
│   ├── levels/               # Escenas de niveles jugables y sandboxes
│   ├── src/
│   │   ├── core/             # Lógica pura RefCounted (cero SceneTree)
│   │   ├── adapters/         # Adaptadores hacia nodos de Godot y UI
│   │   ├── shaders/          # Shaders de terreno, follaje, cielo, toon
│   │   └── scenes/           # Prefabs (.tscn) y escenas auxiliares
│   └── tests/                # Suite headless (unit/, integration/, fakes/)
├── test.cmd / status.cmd / gitflow.cmd / sync-tasks.cmd
```

```mermaid
flowchart TB
    subgraph SCENE["Capa de Escenas y Motor (game/src/scenes/ & levels/ & assets/)"]
        BOOT["BootSelector / HubLevel"]
        LVL["Niveles Jugables & Sandboxes"]
        SH["Shaders (retro_nds, terreno, follaje, cielo)"]
        MD["Assets CC0 / Propios (.glb / .fbx / Nearest)"]
    end

    subgraph ADAPTERS["Capa de Adaptadores Godot 4 (game/src/adapters/)"]
        LGB["GodotLevelGameplayBootstrap & GodotPauseMenuHost"]
        GPC["GodotPlayerController (CharacterBody3D)"]
        GIA["GodotPlayerInputAdapter"]
        GCV["GodotCharacterVisualAdapter"]
        GCA_ARENA["GodotCombatArenaAdapter"]
        GPO["GodotPartyOrchestrator & GodotMagicSystemOrchestrator"]
        TRN["TerrainSplatManager & TerrainFoliageManager (@tool)"]
    end

    subgraph PORTS["Puertos / Contratos (game/src/core/*_port.gd)"]
        PIP["PlayerInputPort / CharacterVisualPort / CombatFeedbackPort / LootFeedbackPort / MagicFeedbackPort / ClockPort"]
    end

    subgraph CORE["Núcleo de Dominio Puro - 100% RefCounted (game/src/core/)"]
        PLC["PlayerLocomotionCore & MeleeCombatCore & CombatResolverCore"]
        MGC["MagicCasterCore & SpellCompiler"]
        RPG["ClavatStatsCore, ProgressionCore, PartyRosterCore, QuestJournalCore, DialogueCore"]
        TRNC["TerrainBrushCore, FoliageBrushCore, TerrainColorParityCore"]
    end

    subgraph TESTS["Suite Headless (game/tests/ & .\test.cmd)"]
        RUN["run_tests.gd (GutTestLite CLI)"]
        FAK["Fakes en game/tests/fakes/"]
    end

    LGB --> GPC
    LGB --> GPO
    GPC --> GIA
    GPC --> GCV
    GCV --> SH
    GCV --> MD
    GIA -.-> PORTS
    GCV -.-> PORTS
    GCA_ARENA -.-> PORTS
    GPC --> CORE
    GCA_ARENA --> CORE
    TRN --> TRNC
    RUN --> CORE
    FAK -.-> PORTS
```

---

## 4. Matriz Canónica de Navegación Rápida (Mapeo $O(1)$ de Módulos)

| Subsistema / Dominio | Lógica Core Pura (`game/src/core/`) | Adaptador Godot / Escena (`game/src/adapters/` / `scenes/` / `levels/`) | Test Unitario Principal (`game/tests/unit/`) |
| :--- | :--- | :--- | :--- |
| **Locomoción 60Hz FX32** | `locomotion/player_locomotion_core.gd`<br>`locomotion/player_locomotion_config.gd` | `godot_player_controller.gd` (`player_character.tscn`) | `test_player_locomotion.gd` |
| **Combate Melee (Combo/Spin/Air)** | `combat/melee_combat_core.gd`<br>`combat/melee_combat_config.gd`<br>`combat/player_damage_receiver_core.gd`<br>`combat_motion_curves.gd` | `godot_character_visual_adapter.gd`<br>`godot_player_controller.gd` | `test_melee_combat.gd` |
| **Resolución de Impacto y Daño** | `combat/combat_resolver_core.gd`<br>`combat/combat_target_core.gd`<br>`combat/combat_feedback_port.gd` | `godot_combat_arena_adapter.gd` | `test_melee_combat.gd`<br>`test_clean_core_decoupling.gd` |
| **Drops Físicos e Inventario** | `loot/inventory_core.gd`<br>`loot/loot_system_core.gd`<br>`loot/loot_drop_config.gd`<br>`loot/loot_drop_entity_core.gd` | `godot_combat_arena_adapter.gd` | `test_loot_and_inventory.gd`<br>`test_stage_isolation_and_loot_cleanup.gd` |
| **Lift & Carry, Cajas, Puzzles y Zonas Ocultas** | `interaction/lift_and_carry_core.gd`<br>`interaction/lift_carry_config.gd`<br>`interaction/carryable_entity_core.gd`<br>`interaction/dungeon_puzzle_core.gd`<br>`interaction/elemental_receptor_core.gd`<br>`interaction/puzzle_gate_graph_core.gd`<br>`interaction/nacar_fountain_core.gd`<br>`interaction/pushable_box_core.gd`<br>`interaction/push_box_interaction_core.gd`<br>`interaction/fractured_wall_core.gd`<br>`interaction/treasure_chest_core.gd` | `godot_combat_arena_adapter.gd`<br>`adapters/interaction/godot_pushable_box.gd`<br>`adapters/interaction/godot_push_box_orchestrator.gd`<br>`adapters/interaction/godot_elemental_receptor.gd`<br>`adapters/interaction/godot_nacar_fountain.gd`<br>`adapters/interaction/godot_box_reset_tile.gd`<br>`adapters/interaction/godot_puzzle_orchestrator.gd`<br>`adapters/interaction/godot_fractured_wall.gd`<br>`adapters/interaction/godot_treasure_chest.gd`<br>`src/scenes/props/fractured_wall.tscn`<br>`src/scenes/props/treasure_chest_potion.tscn` | `test_lift_and_carry.gd`<br>`test_bestiary_and_push_boxes.gd`<br>`test_push_pull_boxes.gd`<br>`test_elemental_puzzles_and_graph.gd`<br>`test_puzzle_interaction_juice.gd`<br>`test_fractured_wall_and_chest.gd` |
| **Magia, Target Ring y Stacking** | `magic/magic_caster_core.gd`<br>`magic/magic_spell_config.gd`<br>`magic/magic_feedback_port.gd` | `adapters/magic/godot_magic_system_orchestrator.gd`<br>`godot_magic_visual_adapter.gd`<br>`adapters/vfx/retro_vfx_sprite_3d.gd` | `test_magic_target_ring.gd`<br>`test_magic_visual_adapter.gd`<br>`test_universal_magic_orchestrator.gd` |
| **Compilador Modular de Hechizos *(Experimental)*** | `magic/cast_state.gd`, `spell_card.gd`, `spell_compiler.gd`, `spell_deck_tuning.gd`, `spell_roguelike_progression_core.gd`<br>`arena/magic_arena_wave_core.gd`<br>`enemy/horde_steering_core.gd` | `adapters/magic/spell_spawner.gd`, `spell_ring_3d.gd`, `generic_projectile_3d.gd`, `xp_shard_drop_3d.gd`<br>`adapters/ui/godot_magic_wizard_ui.gd`, `godot_roguelike_level_up_ui.gd`<br>`src/scenes/magic/TestArena.tscn` | *(Sin suite activa — experimental)* |
| **Diálogo, Misiones, Tienda y Forja** | `dialogue/dialogue_core.gd`<br>`quest/quest_journal_core.gd`<br>`economy/shop_core.gd`<br>`economy/blacksmith_core.gd` | `adapters/npc/godot_npc_interactable.gd`<br>`adapters/ui/godot_dialogue_floating_ui.gd`<br>`adapters/ui/godot_quest_journal_hud.gd`<br>`adapters/ui/godot_shop_blacksmith_ui.gd` | `test_dialogue_core_and_npcs.gd`<br>`test_quest_journal.gd`<br>`test_shop_and_blacksmith.gd` |
| **Party Dual y Progresión RPG** | `party/party_controller_core.gd`<br>`party/ally_ai_core.gd`<br>`rpg/clavat_stats_core.gd`<br>`rpg/clavat_equipment_catalog.gd`<br>`rpg/progression_core.gd`, `skill_tree_core.gd`, `party_roster_core.gd` | `adapters/party/godot_party_orchestrator.gd`<br>`godot_player_controller.gd` | `test_dual_party_and_ally_ai.gd`<br>`test_multi_character_progression.gd`<br>`test_start_menu_and_equipment.gd` |
| **Jefe Wyvern y Bestiario** | `boss/wyvern_boss_core.gd`, `wyvern_projectile_core.gd`<br>`enemy/enemy_ai_core.gd`, `enemy_ai_config.gd`, `enemy_bestiary_catalog.gd` | `adapters/boss/godot_wyvern_boss.gd`, `godot_wyvern_projectile.gd`<br>`adapters/ui/godot_boss_health_bar.gd`, `godot_player_health_hud.gd`<br>`src/scenes/bosses/wyvern_boss.tscn` | `test_wyvern_boss.gd`<br>`test_enemy_ai_core.gd`<br>`test_bestiary_and_push_boxes.gd` |
| **Menús, UI, Input y Bootstrap** | `ui/start_menu_core.gd`<br>`ui/demo_title_screen_core.gd`<br>`ui/demo_intro_crawl_core.gd`<br>`input/input_device_core.gd`<br>`input/ui_control_profile_core.gd`<br>`player/player_session_core.gd`<br>`transition/screen_transition_core.gd` | `adapters/level/godot_level_gameplay_bootstrap.gd`<br>`adapters/ui/godot_pause_menu_host.gd`, `godot_ff_pause_menu_adapter.gd`, `godot_classic_config_menu_adapter.gd`, `godot_demo_title_screen.gd`, `godot_demo_intro_crawl.gd`, `hud_viewport_host_helper.gd`<br>`src/scenes/demo_title_screen.tscn`, `src/scenes/demo_intro_crawl.tscn`<br>`godot_player_input_adapter.gd`<br>`godot_screen_transition_adapter.gd` | `test_universal_level_bootstrap.gd`<br>`test_demo_title_screen.gd`<br>`test_demo_intro_crawl.gd`<br>`test_poc_bugfix_batch_206.gd`<br>`test_ui_input_blocking_and_resume_latch.gd`<br>`test_unified_ui_control_profile_and_all_levels_audit.gd`<br>`test_keyboard_controls_redesign.gd`<br>`test_hud_pixel_scale_independence.gd`<br>`test_input_device_core.gd`, `test_player_input_adapter.gd`<br>`test_player_session_core.gd`, `test_screen_transition.gd`<br>`test_ff_hierarchical_pause_menu.gd`, `test_classic_config_menu_adapter.gd` |
| **Audio 2D NDS (SFX & BGM)** | `audio/audio_port.gd`<br>`audio/audio_catalog_core.gd`<br>`audio/audio_director_core.gd` | `adapters/audio/godot_audio_adapter.gd`<br>`default_bus_layout.tres`<br>`assets/audio/bgm/OLDBGM17cave3.wav`, `OLDMS02gameover6NL.wav` | `test_audio_system_core.gd` |
| **Cámara y Minimapa** | `camera/follow_camera_core.gd`, `follow_camera_config.gd`, `contextual_camera_core.gd`, `global_camera_profile.gd`, `orbit_inspection_camera_core.gd`<br>`ui/minimap_core.gd` | `adapters/camera/godot_follow_camera_adapter.gd`<br>`src/scenes/main.gd` (`MinimapHolder`) | `test_follow_camera.gd`<br>`test_contextual_camera.gd`<br>`test_minimap_core.gd` |
| **Stages Editables Cyclops y Tutorial** | `stage/stage_box.gd`, `stage_geometry_math.gd`, `stage_definition.gd`, `stage_challenge_evaluator_core.gd`, `stage/perimeter_wall_core.gd`<br>`arena/tutorial_stage_director_core.gd`, `arena_director.gd` | `stage_map/stage_map_root.gd`, `godot_stage_map_reader.gd`, `godot_stage_loader.gd`<br>`levels/tutorial/tutorial_level.gd`, `stage_01..05.tscn`<br>`levels/poc_dungeon/poc_dungeon_level.gd`, `stages/stage_01..05.tscn`<br>`adapters/level/return_crystal_portal.gd` | `test_stage_definition.gd`<br>`test_stage_challenges.gd`<br>`test_tutorial_stages.gd`<br>`test_poc_dungeon_stages.gd`<br>`test_poc_gameplay_parity.gd`<br>`test_cyclops_stage_gates_and_challenges.gd`<br>`test_stage_portal_transition_guard.gd`<br>`test_perimeter_wall_core.gd`<br>`integration/test_stage_map_reader.gd` |
| **Terreno Splatmap, Foliaje y Props de Prado** | `terrain/terrain_brush_core.gd`<br>`terrain/terrain_brush_config.gd`<br>`terrain/foliage_brush_core.gd`<br>`terrain/terrain_color_parity_core.gd`<br>`terrain/terrain_color_preset_core.gd`<br>`forest/forest_colorimetry_core.gd`<br>`forest/dry_grass_patches_core.gd`<br>`props/meadow_prop_foliage_config.gd` | `adapters/terrain/godot_terrain_splat_surface.gd`, `terrain_splat_manager.gd`, `terrain_foliage_manager.gd`, `terrain_color_preset.gd`, `foliage_chunk_data.gd`<br>`addons/terrain_splat_brush/`<br>`adapters/props/godot_meadow_prop.gd`<br>`src/shaders/terrain/cyclops_terrain_splat.gdshader`, `grass_foliage_nds.gdshader`<br>`src/shaders/forest/ground_shader.gdshader`, `grass_billboard.gdshader`, `dry_grass_common.gdshaderinc`, `terrain_splat_common.gdshaderinc`<br>`levels/forest_splat/forest_splat_sandbox.tscn`<br>`levels/forest/forest_level.tscn` | `test_editor_first_scenes_audit.gd` |
| **Árboles, Viento, Nubes y Sol** | `props/tree_canopy_config.gd`<br>`environment/wind_controller_core.gd`<br>`environment/cloud_shadow_core.gd`<br>`environment/sun_and_colorimetry_controller_core.gd` | `adapters/props/godot_tree_prop.gd`, `godot_cloud_shadow_caster.gd`<br>`src/shaders/forest/tree_leaves.gdshader`<br>`src/scenes/props/*_tree.tscn` | *(Validación visual en editor)* |
| **Visual de Personaje, Shaders y Showroom** | `character_visual_core.gd`, `character_visual_config.gd`, `combat/weapon_visual_profile.gd`<br>`visual/skeleton_track_remap_core.gd`<br>`shaders/toon_hatching_sandbox_core.gd` | `godot_character_visual_adapter.gd` (`durazno_lowpoly.glb`, `durazno_combo_v2.glb`, `fae_daggers_profile.tres`, `dagger_fae.glb`)<br>`assets/shaders/retro_nds.gdshader`, `painterly_character.gdshader`, `occlusion_silhouette.gdshader`<br>`src/scenes/showroom/animation_showroom_level.gd`<br>`blender/durazno_master.blend`, `blender/durazno_animations.blend` | `test_editor_first_scenes_audit.gd`, `test_melee_combat.gd`, `test_durazno_animations_integration.gd` |
| **Cielos, Niveles Diorama / Hub / Sandboxes** | `sky/godot_sky_core.gd`, `painted_sky_core.gd`<br>`metrics/performance_monitor_core.gd` | `levels/hub/hub_level.gd`, `hub_town_prototype/hub_town_prototype.gd`, `poc_sandbox/poc_sandbox.gd`, `poc_sandbox/room_durazno.gd`, `village_diorama/village_diorama_level.gd`<br>`src/scenes/boot_selector.gd` | `test_central_hub_level.gd`<br>`test_unified_ui_control_profile_and_all_levels_audit.gd` |

---

## 5. Notas Técnicas Clave

### 5.1 Creación de Niveles y Stages
- Todo nivel nuevo debe seguir `.agents/skills/level-creation-and-parity/SKILL.md` e inicializarse mediante `GodotLevelGameplayBootstrap`.
- Para mazmorras basadas en `StageMapRoot`: usar escenas `stage_*.tscn` con bloques `CyclopsBlock` en unidades enteras (`1u`), marcadores (`FloorAreaMarker`, `PlayerSpawnMarker`, `GateMarker`, `CombatTargetMarker`, etc.) y registrar en `tutorial_dungeon.tres` (o secuencia equivalente).

### 5.2 Optimización del Sistema de Terreno y Pasto
- **Sistemas existentes:** el sistema clásico de `forest_level` (`ground_shader.gdshader` + `grass_billboard.gdshader`) y el nuevo sistema editable por chunks/splatmap (`terrain_splat_brush` + `cyclops_terrain_splat.gdshader` + `grass_foliage_nds.gdshader`).
- **Puntos de optimización al escalar mapas:**
  1. **Chunking para *Frustum Culling*:** mantener el pasto dividido en sectores/chunks para descartar bloques fuera de cámara.
  2. **Pase de Sombras (`cast_shadow`):** desactivar `cast_shadow` en briznas de pasto instanciadas para evitar re-evaluar miles de vértices en la luz direccional.
  3. **Overdraw por *Alpha Scissor*:** controlar densidad a distancia o LOD si aumenta el área visible.

### 5.3 Herramientas de Debug, Sandboxes y Editor (Excluidas del Build Final)
- **Escenas Sandbox / Inspección:** `boot_selector.tscn`, `animation_showroom_level.tscn`, `forest_splat_sandbox.tscn`, `poc_sandbox.tscn`, `room_durazno.tscn`, `hub_town_prototype.tscn`, `village_diorama_level.tscn`, `TestArena.tscn`, `sandbox_toon_hatching.tscn`, `sandbox_painted_valley.tscn`, `sandbox_transitions.tscn`, `sandbox_sky.tscn`, `sandbox_painted_sky.tscn`, `sandbox_anime_sky_2d.tscn`, `sandbox_ghibli_clouds_3d.tscn`.
- **Overlays y calibración en runtime:** `show_debug_hitbox`, `PerformanceMonitorCore` (`[TAB]`/`[Back]`), `BossResetDebugLayer`, control manual de sol/colorimetría (`7/8/9/0/G`), ciclo de viento (`[V]`/`R3`), pixelado en vivo (`1–6`, `+`/`-`) y opciones técnicas en menú (`15/60 FPS`, hitbox, telemetría).
- **Exclusivos de Editor (`@tool`):** plugin `terrain_splat_brush`, nodos `__EditorPreview` en `StageMarkerBase`, gizmos de `GodotDryGrassPatchMarker` / `GodotCloudShadowCaster` y `preview_jump_collider_in_editor`.

---

## 6. Tabla Canónica de Controles (Teclado/Ratón y Gamepad 1:1 NDS)

> [!IMPORTANT]
> **Regla de No Regresión de Controles:** Queda **prohibido** agregar, mover o reasignar teclas/botones en `GodotPlayerInputAdapter`, `UiControlProfileCore`, `GodotLevelGameplayBootstrap` o `InputDeviceCore` sin **revisar esta tabla primero** para evitar colisiones, y sin mantener sincronizados los prompts dinámicos de `InputDeviceCore` y `test_keyboard_controls_redesign.gd`.

### 6.1 Gameplay (`GodotPlayerInputAdapter`)

| Acción / Botón NDS | Teclado + Ratón (Opción A) | Gamepad (1:1 NDS) | Notas / Restricciones |
| :--- | :--- | :--- | :--- |
| **Mover (D-Pad 8 dir.)** | `W` `A` `S` `D` | Stick Izquierdo (`JOY_AXIS_LEFT_*`) | `Flechas` y `D-Pad` desacoplados para cámara |
| **Saltar (B)** | `Espacio` | Botón Sur (`JOY_BUTTON_A`) | Con *input latch* al cerrar UI con `Espacio` |
| **Atacar (A)** | `Clic Izquierdo`, `J` | Botón Este (`JOY_BUTTON_B`) | También avanza/habla con NPCs (`J`) |
| **Dash Evasivo** | `Ctrl` | `LT` / `RT` (`JOY_AXIS_TRIGGER_*`) | i-frames breves, cooldown 27f y cancela recuperación (`Spec 202`) |
| **Interactuar Objetos & NPCs / Levantar (X)** | `E` | Botón Norte (`JOY_BUTTON_Y`) | Levantar/Lanzar, Cajas, Portales y NPCs (`E` + `(A)`/`(B)` en mando) |
| **Target Ring / Magia (Y)** | `Clic Derecho` (mantener) | Botón Oeste (`JOY_BUTTON_X`) | Eliminadas `U`, `Y` y `Shift` para magia |
| **Ring Lock (L)** | `Shift` | `LB` (`JOY_BUTTON_LEFT_SHOULDER`) | — |
| **Ciclar Magia (R)** | `Q`, `Rueda del Ratón` (`↑`/`↓`) | `RB` (`JOY_BUTTON_RIGHT_SHOULDER`) | — |
| **Cambiar Miembro Party** | `C` | `L3` / `R3` (`JOY_BUTTON_LEFT/RIGHT_STICK`) | Reemplaza a `N`; no usar `C` para cámara |
| **Cámara (Snap / Órbita)** | `Flechas` (`↑ ↓ ← →`) | Stick Derecho (`JOY_AXIS_RIGHT_*`) | — |
| **Cámara (Presets)** | `Z` (anterior) / `X` (siguiente) | `D-Pad ◄` / `D-Pad ►` | Alineado en `GodotPlayerInputAdapter` y `Bootstrap` |
| **Menú / Pausa (Start)** | `Esc`, `P` | `Start` (`JOY_BUTTON_START`) | — |

### 6.2 Menús y UI (`UiControlProfileCore`)

| Acción UI | Teclado | Gamepad |
| :--- | :--- | :--- |
| **Navegar** | `W` `A` `S` `D`, `Flechas` (`↑ ↓ ← →`) | `D-Pad` (`↑ ↓ ← →`) |
| **Confirmar / Seleccionar** | `Enter`, `KP_Enter`, `Espacio` | Botón Sur (`JOY_BUTTON_A`) |
| **Cancelar / Volver** | `Esc`, `Backspace` | Botón Este (`JOY_BUTTON_B`) |
| **Pestaña Anterior / Siguiente** | `Q` / `E` | `LB` / `RB` (`JOY_BUTTON_LEFT/RIGHT_SHOULDER`) |
| **Toggle Pausa** | `P` *(y `Esc` en Bootstrap)* | `Start` (`JOY_BUTTON_START`) |

### 6.3 Teclas Reservadas de Sistema / Debug (Deshabilitadas en Modo Demo `itch.io`)

> [!NOTE]
> Cuando `PlayerSessionCore.is_demo_mode()` es `true` (activado automáticamente mediante `custom_features="demo"` en el preset `"PoC Dungeon (Windows)"` de `export_presets.cfg`), todos los atajos y overlays de esta tabla quedan deshabilitados en runtime.

| Tecla / Botón | Uso Reservado |
| :--- | :--- |
| `Tab` / `Back` | Alternar telemetría y modo debug (`PerformanceMonitorCore` / `Bootstrap`) |
| `F1` | Volver al `BootSelector` (`GodotLevelGameplayBootstrap`) |
| `1`–`6`, `+`/`-` | Escala de pixelado en tiempo real |
| `7`–`0`, `G`, `RePág`/`AvPág` | Presets de sol / colorimetría |
| `V` / `R3` | Ciclo de viento en sandboxes/bosque |
