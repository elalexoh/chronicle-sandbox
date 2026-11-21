# Contexto y Constitución del Proyecto: clone-ffcc

## 1. Propósito Educativo y Meta del Proyecto (Target Goal)
- **Objetivo Principal**: Recreación educativa de las mecánicas y estética de *Final Fantasy Crystal Chronicles* de Nintendo DS (*Ring of Fates* / *Echoes of Time*) construida en **Godot Engine 4.x** siguiendo estándares de ingeniería de un **equipo pequeño de desarrollo** bajo metodología **SDD (Spec-Driven Development)**.
- **Política de Recursos (100% Legal / Sin ROMs)**: Se utilizan exclusivamente **assets propios y Open Source (CC0)** inspirados en la estética *Low-Poly Chibi* de Nintendo DS. No se depende de extracción de ROMs comerciales.
- **Meta de Alcance (Vertical Slice Jugable)**:
  1. **1 Aldea / Hub Tranquilo**: Con NPCs, tienda y sistema de forja/equipamiento.
  2. **1 Mazmorra de Ruinas/Cristal**: Con puzzles de interruptores de peso, pedestales mágicos, transporte de llaves de cristal (*Lift & Carry*), cofres y 2-3 arquetipos de monstruos.
  3. **1 Jefe Gigante**: Combate de cierre con múltiples partes/puntos débiles y mecánicas que exijan usar combate físico, *Lift & Carry* y *Spell Stacking*.
  4. **Party System (1 Jugador + Aliados IA)**: Grupo con cambio de líder en tiempo real (`L/R`) y compañeros controlados por IA capaces de cooperar en combate y apilar hechizos.
  5. **Tribu Inicial y Extensibilidad**: El Vertical Slice se cierra primero con la tribu **Clavat** (equilibrada en espada y magia), dejando la arquitectura desacoplada lista para **Yuke, Selkie y Lilty**.

---

## 2. Constitución del Equipo Pequeño (Principios Innegociables)
1. **Regla de "Verticalidad Primero"**: Cada especificación (`specs/<NN-feature>/`) debe entregar una funcionalidad completa, jugable y verificable dentro del **Test Arena (`02-test-arena-environment`)** antes de integrarse en la Aldea o Mazmorra final.
2. **Fidelidad de Game Feel NDS (60 Hz & FX32)**:
   - Físicas y lógica de movimiento/combate deterministas a **60 Hz**.
   - Parámetros numéricos inspirados en aritmética de punto fijo de Nintendo DS (`FX32`, donde `1.0 = 0x1000 = 4096`) y cuantización direccional de cruceta a 8 direcciones (`45°`).
3. **Arquitectura Limpia / Core Puro (`RefCounted`)**:
   - Toda regla de negocio (combate, combos, *Target Ring*, inventario, drops, IA) vive en `game/src/core/` usando clases `RefCounted` puras sin acoplarse al `SceneTree` ni a nodos 3D de Godot.
   - Los nodos de Godot (`CharacterBody3D`, `Area3D`, `AnimationPlayer`, `MeshInstance3D`) viven en `game/src/adapters/` y actúan únicamente como vistas/adaptadores conectados mediante puertos (interfaces) y dobles de prueba (`Fakes`/`Mocks`).
4. **Flujo SDD Estricto y Definition of Done (DoD)**:
   - Ninguna funcionalidad se implementa sin pasar por `sdd-specify` (`spec.md`) -> `sdd-plan` (`plan.md`) -> `sdd-tasks` (`tasks.md`) -> `sdd-implement`.
   - Toda tarea requiere pruebas unitarias automatizadas con fakes ejecutadas mediante `.\test.cmd` en verde antes de darse por completada.
5. **Estética Retro Low-Poly NDS y Packs de Assets Oficiales (CC0)**:
   - **Packs de Modelos 3D Base (CC0)**:
     - **KayKit (Kay Lousberg)**: *Character Pack: Adventurers* (personajes riggeados con partes intercambiables ideales para las tribus y equipamiento visual), *Dungeon Pack Remastered* (muros, suelos, cofres, barriles, interruptores y llaves) y *Fantasy Weapons Bits* (espadas, escudos, bastones).
     - **Quaternius (CC0)**: Paquetes de monstruos, Golem Gigante (Jefe del Vertical Slice) y modelos de *Loot/Drops* (cristales de *Magicite*, pociones, monedas y materiales).
   - **Pipeline Visual y Shader Retro NDS (`URSC` / Shader Propio)**:
     - Inspirado en *Ultimate Retro Shader Collection (URSC)* (`Zorochase/ultimate-retro-shader-collection`) adaptado específicamente a **Nintendo DS** (sin el *vertex jitter* agresivo de PS1 para conservar la estabilidad geométrica de DS).
     - Iluminación por vértices (*Vertex Lighting*) / sombreado suave, texturas re-escaladas a baja resolución (`64x64` / `128x128`) con filtrado **Nearest** estricto y *dithering* opcional.
   - **Calibración de Color, Tonemapping e Iluminación Retro / Anime (Prevención de Colores Apagados)**:
     - **Diagnóstico en Modelos Low-Poly / Estilizados**: Modelos con paletas planas o texturas tipo swatch atlas (ej. Durazno) lucen lavados o descoloridos si el entorno de Godot aplica tonemapping PBR fotográfico o luz ambiental fría no compensada.
     - **Pilar 1: Tonemapping y Adjustments (`WorldEnvironment`)**: Godot 4 usa por defecto `Filmic` o `ACES`, diseñados para fotorrealismo comprimiendo luces y desaturando tonos medios/altos. Para estética NDS/Anime, configurar Tonemap Mode en `Linear` o `None` (o bien activar `Adjustments` en el entorno con `saturation = 1.15 - 1.25` y `contrast = 1.05 - 1.10`) para devolver la vivacidad original sin quemar blancos.
     - **Pilar 2: Luz Ambiental Cálida vs Sky Washout**: La luz del cielo frío desatura tonos de piel y calidez de vestimenta. Balancear `ambient_light_source` con un tinte ligeramente cálido o reducir `ambient_light_sky_contribution` a `0.2 - 0.4`, dejando que la luz direccional principal mantenga el contraste y calidez.
     - **Pilar 3: Diseño de Texturas 2D (Sobresaturación y Hue Shifting)**: Las texturas 2D y atlas de color plano deben diseñarse con un boost de +15% a +25% de saturación respecto a la apariencia deseada final en pantalla. Aplicar técnica de *Hue Shifting* clásica (sombras desplazadas hacia tonalidades púrpuras, rojizas o azuladas en lugar de simples degradados hacia gris o negro).
     - **Pilar 4: Shaders y Multi-band Toon**: En `retro_nds.gdshader` y shaders de personajes, exponer `saturation_boost` o escalonado Toon cel-shading de 2-3 bandas con tintado de sombra para corregir al instante cualquier modelo sin necesidad de editar texturas de emergencia.
   - **Core 100% Libre de Addons Externos**: Ningún addon visual o de terceros se acopla a `game/src/core/`, garantizando la ejecución pura y rápida de `.\test.cmd` en modo headless.
6. **Mecánicas y Personaje Agnósticos a la Escena (Scene-Agnostic Gameplay)**:
   - El comportamiento del personaje, físicas (movimiento, salto determinista), combate cuerpo a cuerpo, canalización del *Target Ring*, retroalimentación visual (haces de luz, rotación, efectos de impacto/burst), atajos, dispositivos de entrada (Gamepad/Teclado) y menús residen en componentes universales desacoplados de la escena.
   - Ninguna escena (Mazmorra Tutorial, Bosque, Aldea o Mazmorra Final) puede reimplementar o fragmentar el ciclo de control del jugador. Todas las escenas consumen el mismo orquestador para garantizar paridad e invariabilidad 1:1 absoluta.
7. **Prioridad de Accesibilidad para Game Design en Editor (Editor-First & Designer-Friendly Architecture)**:
   - La prioridad arquitectónica en Godot es habilitar todo ajuste estético, tuning, paleta de colores, intensidad de viento, cámara y resolución directamente en el **Inspector de Godot** mediante anotaciones `@export` organizadas (`@export_group`, `@export_range`, `@export_enum`).
   - El Game Designer / Level Designer que no programa debe contar con autonomía total para iterar sobre el aspecto y balance del nivel sin tocar código fuente.
   - Los adaptadores visuales y controladores de nivel implementan soporte `@tool` y setters reactivos que actualizan inmediatamente la vista 3D en tiempo de diseño (Live Preview), protegiendo la simulación con `if not Engine.is_editor_hint():`.

---

## 3. Pilares de Gameplay y Esquema de Controles (Estándar *Ring of Fates*)

### 3.1 Mapeo de Controles Clásico
- **Cruceta / Stick (8 direcciones)**: Movimiento cuantizado de personaje (o desplazamiento del *Target Ring* cuando se mantiene `[Y]`).
- **`[A]` Ataque / Interacción**:
  - En suelo: Combo cuerpo a cuerpo de 3 golpes (`Slash 1 -> Slash 2 -> Finisher`).
  - Mantener `[A]`: **Ataque Cargado** específico de la tribu.
  - En el aire (`[B] -> [A]`): **Ataque Aéreo (Jump Attack)**.
- **`[B]` Salto**: Salto con gravedad y curva estilo NDS.
- **`[X]` Lift & Carry (Levantar / Apilar / Lanzar)**: Levantar objetos (vasijas, barriles, llaves de cristal), enemigos o aliados; apilarlos en torre y lanzarlos.
- **`[Y]` Anillo Mágico (*Target Ring*)**:
  - Al mantener `[Y]`, el personaje adopta postura de canalización y proyecta el *Target Ring* en el suelo (o en altura al combinar con salto).
  - Soltar `[Y]` ejecuta el hechizo o activa la combinación (*Spell Stacking*).
- **`[L]` / `[R]` Gestión Táctica**:
  - Fijar/anclar anillos mágicos (*Ring Lock*) o alternar el personaje líder del grupo / ciclar comandos rápidos de Magicite/ítems.

### 3.2 Sistemas Indispensables del Core Loop (Por Orden de Prioridad en Combate/Recompensas)
1. **Combate Cuerpo a Cuerpo**: Combos de 3 golpes, ataque cargado, ataque aéreo, *hitboxes/hurtboxes*, cálculo de daño y *knockback*.
2. **Drops Físicos en el Suelo (Prioridad Alta de Recompensa)**: Enemigos derrotados y cofres sueltan objetos 3D/sprites en el escenario (Cristales de *Magicite*, Pociones, Guiles, Materiales de forja) que rebotan con física al aparecer y se recogen en tiempo real.
3. **Feedback Retro de Combate**: Números de daño flotantes pixel-art, *hitstop* (congelamiento breve de frames al impactar), parpadeo de daño en el modelo y partículas simples estilo DS.
4. **Sistema de Magicite y Pila de Hechizos (*Spell Stacking*)**: Magias base (*Fire*, *Blizzard*, *Thunder*, *Cure*, *Clear*) consumibles por esferas de *Magicite* que al superponerse y sincronizarse generan hechizos compuestos (*Fira*, *Firaga*, *Gravity*, *Holy*, etc.).
5. **Equipamiento Visual Dinámico**: Cambiar de arma, armadura o casco actualiza visualmente el modelo 3D / textura equipada en el personaje en tiempo real.

---

## 4. Stack Tecnológico y Estructura del Proyecto
- **Motor y Lenguaje**: **Godot Engine 4.x** con **GDScript** bajo tipado estático estricto (`:=`, tipos explícitos en firmas y retornos).
- **Framework de Pruebas**: **GUT / GutTestLite** ejecutado en modo headless mediante `.\test.cmd`.
- **Skills del Proyecto (`.agents/skills/`)**:
  - **Flujo SDD**: `sdd-init`, `sdd-specify`, `sdd-plan`, `sdd-tasks`, `sdd-implement`.
  - **Ingeniería y Dominio Godot 4 / NDS**:
    - `godot-headless-and-gdscript`: Tipado estático GDScript 2.0, aislamiento `RefCounted` vs `Node3D` y ejecución headless segura.
    - `nds-retro-3d-and-shaders`: Estética 3D Nintendo DS (`vertex_lighting`, `filter_nearest`, modelos CC0 KayKit/Quaternius, animación stepped a 15 FPS y *Blob Shadows*).
    - `action-rpg-combat-and-physics`: Físicas `FX32` a 60 Hz, máquina de estados de combate cuerpo a cuerpo, *Hitbox/Hurtbox*, *hitstop*, *knockback* y drops físicos en el suelo.
    - `godot-code-review`: Compuerta de auditoría automática antes de cerrar cada tarea en `sdd-implement`.
- **Scripts Clean CLI**:
  - `.\status.cmd`: Estado del repositorio y entorno.
  - `.\test.cmd`: Ejecución rápida y limpia de toda la suite de pruebas unitarias.

```text
clone-ffcc/
├── .agents/                  # Reglas (AGENTS.md) y skills (SDD + Dominio Godot 4 / NDS)
├── docs/
│   └── contexto_proyecto.md  # Constitución y Base de Conocimiento Viva del proyecto
├── specs/                    # Especificaciones SDD incrementales (01-..., 02-..., 03-..., 04-...)
├── game/                     # Proyecto Godot 4.x (project.godot)
│   ├── assets/               # Recursos propios/CC0 Low-Poly (.glb, .png nearest, .ogg/.wav, .tres)
│   ├── src/
│   │   ├── core/             # Lógica pura en GDScript (RefCounted/Resource, cero dependencia de SceneTree)
│   │   ├── adapters/         # Puertos y adaptadores hacia nodos de Godot (CharacterBody3D, Area3D, UI, etc.)
│   │   └── scenes/           # Escenas (.tscn) y composición visual
│   └── tests/                # Suite de pruebas unitarias headless + dobles de prueba (fakes/mocks)
├── test.cmd                  # Ejecución unificada de pruebas unitarias
└── status.cmd                # Verificación rápida del estado del repositorio
```

### 4.1 Diagrama de Arquitectura Hexagonal / Clean Core

```mermaid
flowchart TB
    subgraph SCENE["Capa de Escenas y Motor (game/src/scenes/ & assets/)"]
        TA["TestArenaScene / Niveles (.tscn)"]
        SH["Shader Retro NDS (retro_nds.gdshader)"]
        MD["Assets CC0 KayKit & Quaternius (.glb / Nearest)"]
    end

    subgraph ADAPTERS["Capa de Adaptadores Godot 4 (game/src/adapters/)"]
        GPC["GodotPlayerController (CharacterBody3D)"]
        GIA["GodotPlayerInputAdapter (Input Polling)"]
        GCV["GodotCharacterVisualAdapter (Node3D + Sword/Shield + BlobShadow)"]
        GCA_ARENA["GodotCombatArenaAdapter (Targets 3D + Floating Damage Numbers)"]
        GAB["GodotArenaBuilderAdapter (StaticBody3D + Camera3D)"]
        SMR["GodotStageMapReader & GodotStageLoader"]
        SMM["StageMapRoot & Markers (FloorArea, Wall, ElevationBlock, Gate, Spawns, Targets, Carryables, Puzzles, Altar)"]
        GCA["GodotClockAdapter"]
    end

    subgraph PORTS["Puertos / Contratos (game/src/core/*_port.gd)"]
        PIP["PlayerInputPort"]
        CVP["CharacterVisualPort"]
        CFP["CombatFeedbackPort"]
        LFP["LootFeedbackPort"]
        IFP["InteractionFeedbackPort"]
        MFP["MagicFeedbackPort"]
        ABP["ArenaBuilderPort"]
        CLP["ClockPort"]
    end

    subgraph CORE["Núcleo de Dominio Puro - 100% RefCounted (game/src/core/)"]
        PLC["PlayerLocomotionCore (FX32 / 60Hz / 8-Dir)"]
        MCC["MeleeCombatCore (Combo 1-2-3 / SpinCharge / JumpAttack / Hitstop)"]
        CRC["CombatResolverCore & CombatTargetCore (Hitbox / Knockback / Respawn)"]
        LSC["LootSystemCore, LootDropEntityCore & InventoryCore (Loot Bounce FX32 / Magnet / Magicite Bag)"]
        LCC["LiftAndCarryCore, CarryableEntityCore & DungeonPuzzleCore (Lift / 3-Stack / Throw FX32 / Switch & Pedestal)"]
        MGC["MagicCasterCore & MagicSpellConfig (Target Ring [Y] / Ring Lock [L] / Spell Stacking / Elemental Altar)"]
        RPG["ClavatStatsCore, ClavatEquipmentCatalog & StartMenuCore (Menú START / 4 Pestañas RoF / Stats & Equipo 3D)"]
        TSD["TutorialStageDirectorCore (5 Stages de Mazmorra Tutorial / Retos y Puertas Norte-Sur)"]
        STG["StageDomain: StageBox, StageGeometryMath, StageDefinition, StageDefinitionValidator, StageChallengeEvaluatorCore"]
        CVC["CharacterVisualCore (15 FPS Stepped / BlobShadow Math)"]
        FCC["FollowCameraCore (34° FOV Teleobjetivo Isométrico NDS)"]
        ARD["ArenaDirector & ArenaLayoutConfig"]
        NXT["Próximos Módulos Core: PartyAI, VillageDungeonBoss"]
    end

    subgraph TESTS["Suite de Pruebas Headless (game/tests/ & .\test.cmd)"]
        RUN["run_tests.gd (GutTestLite CLI)"]
        FAK["Fakes: FakePlayerInput, FakeCharacterVisual, FakeCombatFeedback, FakeLootFeedback, FakeInteractionFeedback, FakeMagicFeedback, FakeArenaBuilder, FakeClock"]
    end

    TA --> GAB
    TA --> GPC
    TA --> GCA_ARENA
    GPC --> GIA
    GPC --> GCV
    GCV --> SH
    GCV --> MD

    GIA -.->|"Implementa"| PIP
    GCV -.->|"Implementa"| CVP
    GCA_ARENA -.->|"Implementa"| CFP
    GCA_ARENA -.->|"Implementa"| LFP
    GAB -.->|"Implementa"| ABP
    GCA -.->|"Implementa"| CLP

    GPC -->|"Tick 60Hz"| PLC
    GPC -->|"Tick 60Hz"| MCC
    GPC -->|"Tick 60Hz"| CVC
    TA -->|"Tick 60Hz"| CRC
    TA -->|"Tick 60Hz"| LSC
    TA -->|"Tick 60Hz"| FCC
    TA -->|"Setup"| ARD

    PLC -->|"Lee Input"| PIP
    MCC -->|"Lee Input"| PIP
    CVC -->|"Emite Pose y Sombra"| CVP
    CRC -->|"Emite Daño y Estado"| CFP
    LSC -->|"Emite Drops y Pickups"| LFP
    ARD -->|"Construye Nivel"| ABP

    RUN -->|"Valida sin SceneTree"| CORE
    FAK -.->|"Simula en Tests"| PORTS
```

### 4.2 Matriz Canónica de Navegación Rápida (Mapeo O(1) de Módulos)

Esta matriz mapea directamente cada subsistema con sus archivos exactos para navegación inmediata con cero búsquedas dinámicas:

| Subsistema / Dominio | Lógica Core Pura (`game/src/core/`) | Adaptador Godot / Escena (`game/src/adapters/` / `scenes/`) | Test Unitario Principal (`game/tests/unit/`) |
| :--- | :--- | :--- | :--- |
| **Locomoción 60Hz FX32** | `locomotion/player_locomotion_core.gd`<br>`locomotion/player_locomotion_config.gd` | `godot_player_controller.gd` (PlayerCharacter) | `test_player_locomotion.gd` |
| **Combate Melee (Combo/Spin/Air)** | `combat/melee_combat_core.gd`<br>`combat/melee_combat_config.gd` | `godot_character_visual_adapter.gd`<br>`godot_player_controller.gd` | `test_melee_combat.gd` |
| **Resolución de Impacto y Daño** | `combat/combat_resolver_core.gd`<br>`combat/combat_target_core.gd` | `godot_combat_arena_adapter.gd` (Dummies/Goblins) | `test_melee_combat.gd` |
| **Drops Físicos e Inventario** | `loot/inventory_core.gd`<br>`loot/loot_system_core.gd`<br>`loot/loot_drop_config.gd` | `godot_combat_arena_adapter.gd` (Cofres/Drops 3D) | `test_loot_and_inventory.gd` |
| **Lift & Carry (Levantar/Lanzar)** | `lift_carry/lift_and_carry_core.gd`<br>`lift_carry/carryable_entity_core.gd` | `godot_combat_arena_adapter.gd` (Barriles/Llaves) | `test_lift_and_carry.gd` |
| **Puzzles de Mazmorra** | `lift_carry/dungeon_puzzle_core.gd` | `godot_combat_arena_adapter.gd` (Interruptor/Pedestal) | `test_lift_and_carry.gd` |
| **Magia, Target Ring y Stacking** | `magic/magic_caster_core.gd`<br>`magic/magic_spell_config.gd` | `godot_magic_visual_adapter.gd`<br>`src/adapters/vfx/retro_vfx_sprite_3d.gd` | `test_magic_target_ring.gd`<br>`test_magic_visual_adapter.gd`<br>`test_retro_vfx_sprite_3d.gd` |
| **Estadísticas Clavat y Equipo 3D** | `rpg/clavat_stats_core.gd`<br>`rpg/clavat_equipment_catalog.gd` | `godot_character_visual_adapter.gd` (HandSockets) | `test_clavat_equipment.gd`<br>`test_start_menu_and_equipment.gd` |
| **Menú START Modal (4 Pestañas)** | `ui/start_menu_core.gd` | `levels/forest/forest_level.gd`<br>`src/scenes/main.gd` | `test_forest_level.gd`<br>`test_clavat_equipment.gd`<br>`test_start_menu_and_equipment.gd` |
| **Menú Clásico de Configuración (JRPG Table)** | `ui/start_menu_core.gd` | `adapters/ui/godot_classic_config_menu_adapter.gd`<br>`levels/hub/hub_level.gd`<br>`levels/hub_town_prototype/hub_town_prototype.gd`<br>`levels/tutorial/tutorial_level.gd`<br>`levels/forest/forest_level.gd`<br>`src/scenes/showroom/animation_showroom_level.gd` | `test_classic_config_menu_adapter.gd`<br>`test_config_menu_layout.gd`<br>`test_forest_level.gd`<br>`test_unified_control_profiles_and_menus.gd`<br>`test_showroom_universal_parity.gd` |
| **Cámara Dinámica Isométrica y Presets** | `camera/follow_camera_core.gd`<br>`camera/follow_camera_config.gd` | `adapters/camera/godot_follow_camera_adapter.gd`<br>`src/scenes/main.gd`<br>`levels/forest/forest_level.gd`<br>`levels/hub_town_prototype/hub_town_prototype.gd`<br>`levels/hub/hub_level.gd` | `test_follow_camera.gd`<br>`test_follow_camera_config.gd`<br>`test_follow_camera_adapter.gd`<br>`test_forest_level.gd`<br>`test_hub_town_prototype.gd` |
| **Atajos D-Pad de Cámara y Entrada Universal** | `ports/player_input_port.gd`<br>`input/input_device_core.gd` | `godot_player_input_adapter.gd`<br>`levels/forest/forest_level.gd`<br>`levels/hub_town_prototype/hub_town_prototype.gd`<br>`levels/hub/hub_level.gd`<br>`src/scenes/showroom/animation_showroom_level.gd`<br>`src/scenes/main.gd` | `test_dpad_camera_shortcuts.gd`<br>`test_forest_level.gd`<br>`test_unified_control_profiles_and_menus.gd`<br>`test_showroom_universal_parity.gd` |
| **Minimapa NDS Desacoplado** | `ui/minimap_core.gd` | `src/scenes/main.gd` (`MinimapHolder`) | `test_minimap_core.gd` |
| **Mapas Editables y Markers** | `stage/stage_box.gd`<br>`stage/stage_geometry_math.gd`<br>`stage/stage_challenge_evaluator_core.gd` | `stage_map/stage_map_root.gd`<br>`stage_map/godot_stage_map_reader.gd`<br>`stage_map/godot_stage_loader.gd` | `test_stage_domain.gd`<br>`test_stage_challenge.gd`<br>`tests/integration/test_stage_map_reader.gd` |
| **Director de Stages Tutorial** | `stage/tutorial_stage_director_core.gd` | `levels/tutorial/stage_01_movement.tscn` a `stage_05_magic.tscn` | `test_editable_stage_maps.gd` |
| **Ambiente Bosque y Colorimetría** | `forest/forest_colorimetry_core.gd` | `levels/forest/forest_level.gd` (Inspector / Presets) | `test_forest_colorimetry.gd`<br>`test_forest_level.gd` |
| **Control de Viento Global** | `environment/wind_controller_core.gd` | `levels/forest/forest_level.gd` (Shader Global) | `test_wind_controller.gd` |
| **Telemetría de Rendimiento** | `metrics/performance_monitor_core.gd` | `levels/forest/forest_level.gd`<br>`src/scenes/main.gd` | `test_performance_monitor.gd` |
| **Dispositivos Input, Mando y Atajos** | `input/input_device_core.gd`<br>`ports/player_input_port.gd` | `godot_player_input_adapter.gd` | `test_input_device_core.gd`<br>`test_player_input_adapter.gd` |
| **Pipeline Visual NDS y Sombra** | `visual/character_visual_core.gd`<br>`visual/character_visual_config.gd` | `godot_character_visual_adapter.gd` (15 FPS / Blob) | `test_character_visual.gd` |
| **Estelas de Espada, Chispas Retro y Combate** | `combat_motion_curves.gd`<br>`combat/melee_combat_core.gd`<br>`combat/melee_combat_config.gd`<br>`combat/attack_pose_profile.gd`<br>`combat/weapon_grip_profile.gd`<br>`combat/sword_trail_buffer_core.gd`<br>`visual/character_visual_core.gd`<br>`visual/character_visual_config.gd` | `godot_character_visual_adapter.gd`<br>`SwordRibbonTrailMesh`<br>`RetroSparksParticles`<br>`GrassBladesParticles`<br>`GrassTurfParticles`<br>`GrassSwirlParticles`<br>`GroundImpactShockwaveMesh`<br>`WindGustRingMesh`<br>`assets/resources/combat/attack_1_pose.tres`<br>`attack_2_pose.tres`<br>`attack_3_pose.tres` | `test_combo_attack_pose_and_trail_sync.gd`<br>`test_sword_slash_trail.gd`<br>`test_combat_animation_sync.gd`<br>`test_combat_cadence_and_psx_weapon.gd`<br>`test_combat_polish_and_aerial_slam.gd`<br>`test_combat_balance_and_hangtime.gd`<br>`test_surface_impact_reactions.gd`<br>`test_jump_attack_arc_and_flat_impacts.gd`<br>`test_jump_attack_slash_arc.gd`<br>`test_attack_3_vertical_chop_alignment.gd`<br>`test_grass_wind_gust_effects.gd`<br>`test_charge_attack_hitbox_guard.gd` |
| **Showroom de Animaciones y Modelos** | `camera/orbit_inspection_camera_core.gd` (`CameraMode`, `cycle_mode`) | `scenes/showroom/animation_showroom_level.gd` / `.tscn` (`@tool` / Editor-First / Previsualizador de Combo / Modos `LT/RT` / `show_hud`) | `test_orbit_inspection_camera.gd`<br>`test_animation_showroom.gd`<br>`test_combat_animation_sync.gd`<br>`test_showroom_universal_parity.gd`<br>`test_combo_attack_pose_and_trail_sync.gd` |
| **Transiciones Modulares de Pantalla** | `transition/screen_transition_core.gd` | `godot_screen_transition_adapter.gd`<br>`src/scenes/sandbox_transitions.gd` / `.tscn` | `test_screen_transition.gd` |
| **UI Responsive y Viewport Scaling** | - | `project.godot` (`display/window/stretch`)<br>`src/scenes/sandbox_transitions.gd`<br>`levels/forest/forest_level.gd`<br>`src/scenes/main.gd` | `test_responsive_ui.gd` |
| **Cielo Atmosférico (GodotSkys)** | `sky/godot_sky_core.gd` | `godot_sky_adapter.gd`<br>`src/scenes/sandbox_sky.gd` / `.tscn` | `test_godot_sky.gd` |
| **Cielo Painted Valley (Procedural)** | `sky/painted_sky_core.gd` | `painted_sky_adapter.gd`<br>`src/scenes/sandbox_painted_sky.gd` / `.tscn` | `test_painted_sky.gd` |
| **Nubes Anime 2D (Cel-Shading)** | - | `anime_sky_2d_adapter.gd`<br>`src/shaders/sky/anime_sky_2d.gdshader`<br>`src/scenes/sandbox_anime_sky_2d.gd` / `.tscn` | `test_ghibli_clouds_comparison.gd` |
| **Cúmulos 3D Ghibli (Mallas)** | - | `ghibli_cloud_mesh.gd`<br>`src/shaders/clouds/ghibli_cloud_mesh.gdshader`<br>`src/scenes/sandbox_ghibli_clouds_3d.gd` / `.tscn` | `test_ghibli_clouds_comparison.gd` |
| **Crónica Mística y Altar de Escena (.tscn)** | `props/chronicle_core.gd`<br>`magic/magic_spell_config.gd` | `src/scenes/props/chronicle_prop.tscn`<br>`props/godot_chronicle_prop.gd`<br>`levels/forest/forest_level.tscn`<br>`src/scenes/main.gd` | `test_chronicle_prop_scene.gd`<br>`test_seven_arcane_spells.gd`<br>`test_chronicle_prop.gd` |
| **Oclusión / Silueta X-Ray del Personaje** | `character_visual_config.gd`<br>`character_visual_core.gd` | `godot_character_visual_adapter.gd`<br>`godot_player_controller.gd`<br>`assets/shaders/occlusion_silhouette.gdshader` | `test_character_occlusion_silhouette.gd` |
| **Oclusión 3D, Magia, Impact Frame y Explosión** | `magic/magic_spell_config.gd` | `src/adapters/godot_magic_visual_adapter.gd`<br>`src/shaders/forest/grass_billboard.gdshader`<br>`src/shaders/forest/ground_shader.gdshader`<br>`levels/forest/forest_level.gd` | `test_anime_impact_frame.gd`<br>`test_volumetric_spell_burst.gd`<br>`test_crisp_hud_spell_label.gd`<br>`test_magic_grass_interaction.gd` |
| **Selector de Arranque** | - | `src/scenes/boot_selector.gd` / `.tscn` | `test_boot_selector.gd` |
| **Prototipado Cyclops (Hub Town Prototype)** | - | `levels/hub_town_prototype/hub_town_prototype.gd`<br>`levels/hub_town_prototype/hub_town_prototype.tscn` | `test_hub_town_prototype.gd` |
| **Animación Caminar, Reposo y Salto Durazno (Mixamo FBX)** | `character_visual_config.gd` (`STATE_WALK`/`STATE_RUN`/`STATE_IDLE`/`STATE_JUMP_FALL`)<br>`character_visual_core.gd` (Diferenciación Walk vs Run y Reset de Estado) | `godot_character_visual_adapter.gd` (`Durazno_Walking.fbx` / `Durazno_Breathing_Idle.fbx` / `Jumping.fbx`)<br>`scenes/showroom/animation_showroom_level.gd` (Controles desacoplados)<br>`godot_player_controller.gd` (Sincronización de modelo y velocidad) | `test_durazno_full_animation_lifecycle.gd`<br>`test_durazno_walking_animation.gd`<br>`test_animation_showroom.gd` |
| **Transiciones Suaves, Aterrizaje Cancelable y Corte Aéreo** | `character_visual_config.gd` (`STATE_LANDING`/`landing_duration_sec`/`landing_blend_time`/`animation_blend_time`/`landing_squash_depth`/`landing_recovery_speed`)<br>`character_visual_core.gd` (`JUMP_FALL -> LANDING -> IDLE` cancelable) | `godot_character_visual_adapter.gd` (`Durazno_Land`/`Annia_Land`/`Land`, cross-fade diferenciado, micro-amortiguación vertical)<br>`godot_player_controller.gd` (Exports en Inspector y detección de aterrizaje)<br>`animation_showroom_level.gd`<br>`levels/forest/forest_level.gd` | `test_durazno_transitions_and_landing.gd`<br>`test_durazno_full_animation_lifecycle.gd` |
| **Sincronización de Collider de Salto y Aterrizaje** | `locomotion/player_locomotion_core.gd` (`compute_dynamic_collider_step`) | `godot_player_controller.gd` (`_update_dynamic_jump_collider`, `snap_y_on_tuck_restore`, `preview_jump_collider_in_editor`)<br>`godot_character_visual_adapter.gd` (`_ground_animation_hips_to_idle_feet`)<br>`src/scenes/player/player_character.tscn` | `test_jump_collider_and_landing_sync.gd`<br>`test_metric_jump_and_collider_sync.gd` |
| **HUB Central 3D y Selección de Modelos en Pedestal** | `player/player_session_core.gd` | `levels/hub/hub_level.gd`<br>`levels/hub/hub_level.tscn`<br>`src/scenes/boot_selector.gd` | `test_central_hub_level.gd`<br>`test_player_session_core.gd`<br>`test_boot_selector.gd` |
| **Paridad Global de Sesión y Pixelado entre Mapas** | `player/player_session_core.gd`<br>`locomotion/player_locomotion_config.gd` (`4.5 m/s`)<br>`ui/start_menu_core.gd` | `levels/hub/hub_level.gd`<br>`levels/tutorial/tutorial_level.gd`<br>`levels/forest/forest_level.gd` (`override_global_settings`)<br>`levels/hub_town_prototype/hub_town_prototype.gd`<br>`src/scenes/showroom/animation_showroom_level.gd` | `test_global_session_parity.gd`<br>`test_player_session_core.gd`<br>`test_forest_level.gd` |
| **Portal de Retorno de Cristal (Return Portal)** | - | `src/adapters/level/return_crystal_portal.gd`<br>`levels/tutorial/tutorial_level.gd`<br>`levels/forest/forest_level.gd`<br>`levels/hub_town_prototype/hub_town_prototype.gd`<br>`scenes/showroom/animation_showroom_level.gd` | `test_return_crystal_portal.gd` |
| **Jefe Wyvern Dragon (Editor-Friendly Boss)** | - | `src/adapters/boss/godot_wyvern_boss.gd`<br>`src/scenes/bosses/wyvern_boss.tscn`<br>`levels/forest/forest_level.tscn` | `test_wyvern_boss.gd` |
| **Jugador Universal Editor-Friendly (Prefab .tscn)** | `player/player_session_core.gd` | `src/adapters/godot_player_controller.gd`<br>`src/scenes/player/player_character.tscn`<br>`levels/forest/forest_level.tscn`<br>`levels/hub/hub_level.tscn`<br>`levels/hub_town_prototype/hub_town_prototype.tscn`<br>`levels/tutorial/tutorial_level.tscn` | `test_universal_player_scene.gd` |
| **Mazmorra Tutorial Canónica y Extracción de Main** | `stage/tutorial_stage_director_core.gd` | `levels/tutorial/tutorial_level.gd`<br>`levels/tutorial/tutorial_level.tscn`<br>`src/scenes/main.gd` | `test_tutorial_level.gd`<br>`test_tutorial_main_scene.gd` |
| **Estandarización de Personajes y Paridad de Combate** | `player/player_session_core.gd`<br>`character_visual_core.gd` | `src/adapters/godot_character_visual_adapter.gd`<br>`levels/tutorial/tutorial_level.gd`<br>`levels/tutorial/tutorial_level.tscn` | `test_playable_characters_standardization.gd`<br>`test_player_session_core.gd`<br>`test_universal_player_scene.gd` |
| **Entrada, Salto y Combate en Nivel Tutorial** | `locomotion/player_locomotion_core.gd`<br>`combat/melee_combat_core.gd` | `levels/tutorial/tutorial_level.gd`<br>`levels/tutorial/tutorial_level.tscn` | `test_tutorial_input_and_combat.gd`<br>`test_tutorial_level.gd` |
| **Menús Centrados y Geometría Cyclops (Editor-Friendly)** | `ui/start_menu_core.gd`<br>`stage/stage_definition.gd`<br>`arena/arena_layout_config.gd` | `levels/tutorial/tutorial_level.gd`<br>`levels/hub/hub_level.gd`<br>`scenes/showroom/animation_showroom_level.gd`<br>`adapters/stage_map/godot_stage_map_reader.gd`<br>`adapters/godot_arena_builder_adapter.gd`<br>`levels/tutorial/stage_01_movement.tscn` | `test_unified_menu_fixes_and_cyclops.gd`<br>`test_classic_config_menu_adapter.gd`<br>`test_tutorial_level.gd` |
| **Geometría Cyclops Integral en Stages Tutorial** | `stage/stage_definition.gd` | `levels/tutorial/tutorial_dungeon.tres`<br>`levels/tutorial/stage_01_movement.tscn` a `stage_05_magic.tscn` | `test_all_tutorial_stages_cyclops.gd`<br>`test_cyclops_geometry_editor_friendly.gd` |
| **Stage 1 Minimalista 4x4 y Reto Movimiento/Salto** | `stage/stage_definition.gd`<br>`stage/stage_challenge_evaluator_core.gd` | `levels/tutorial/stage_01_movement.tscn`<br>`tests/fakes/stage_definition_builder.gd` | `test_tutorial_stages.gd`<br>`test_cyclops_geometry_editor_friendly.gd`<br>`tests/integration/test_stage_map_reader.gd` |
| **Stage 1 Pure Cyclops Minimal Arena (Zero Meshes)** | `stage/stage_definition.gd` | `levels/tutorial/stage_01_movement.tscn`<br>`src/adapters/stage_map/markers/stage_marker_base.gd` | `test_cyclops_geometry_editor_friendly.gd`<br>`test_tutorial_stages.gd` |
| **Stage 1 Corrección de Reto y Apertura Permanente** | `stage/tutorial_stage_director_core.gd`<br>`interaction/dungeon_puzzle_core.gd` | `levels/tutorial/tutorial_level.gd`<br>`adapters/godot_combat_arena_adapter.gd` | `test_tutorial_stages.gd`<br>`test_stage_map_reader.gd` |
| **Assets de Edificios y Árboles (Pipeline Blender MCP)** | - (assets estáticos, sin lógica) | `assets/models/buildings/house_a/house_a.glb`<br>`assets/models/buildings/components/door_arched.glb`<br>`assets/models/buildings/components/window_rect.glb`<br>`assets/models/forest/olive_tree_a/olive_tree_a.glb`<br>`assets/models/forest/cypress_a/cypress_a.glb` | Validación manual + revisión visual asistida (`specs/75-reference-buildings-asset-pipeline/`) |

---

## 5. Historial y Roadmap de Especificaciones (`specs/`)

### Completadas
- `01-project-scaffolding` (**Completado**): Scaffolding inicial de Godot 4.x, arquitectura limpia `src/core` (`ClockPort`, `GameBootstrap`) y `src/adapters` (`GodotClockAdapter`), runner headless `GutTestLite` (`4/4` tests) y scripts `status.cmd` / `test.cmd`.
- `02-test-arena-environment` (**Completado**): Entorno *Test Arena Sandbox* 3D (`20x20`) con grilla procedural, escalones de elevación (`0.5m`, `1.0m`, `1.5m`), cámara fija, iluminación y HUD de depuración desacoplado (`9/9` tests).
- `03-player-movement-and-camera` (**Completado**): Locomoción 3D y cámara seguidora con setup 1:1 de *FFCC: Ring of Fates*: cruceta de 8 direcciones (`45°`), aritmética `FX32` a 60 Hz, postura estática con botón `Y`, salto con botón `B` y seguimiento suave de cámara (`17/17` tests).
- `04-retro-nds-shader-and-character-model` (**Completado**): Pipeline visual estilo NDS (`retro_nds.gdshader` con `vertex_lighting`, `filter_nearest` y cuantización `RGB555`), integración del modelo 3D de Clavat (`GodotCharacterVisualAdapter` con soporte `.glb` KayKit Knight + malla Chibi Low-Poly articulada con Espada en `RightHandSocket` y Escudo en `LeftHandSocket`), máquina de animación stepped a `15 FPS` (`CharacterVisualCore`: `IDLE`, `RUN`, `JUMP_FALL`, `CASTING_STANCE`) y *Blob Shadow* proyectada en el suelo con `RayCast3D` (`22/22` tests pasando).
- `05-melee-combat-and-feedback` (**Completado**): Sistema de combate cuerpo a cuerpo determinista a `60 Hz` (`MeleeCombatCore`, `MeleeCombatConfig`, `CombatTargetCore`, `CombatResolverCore`, `CombatFeedbackPort`): combo de 3 golpes en suelo (`[A]->[A]->[A]`) con *input buffering*, micro-impulso frontal `FX32` y reorientación a 8 direcciones entre golpes; Ataque Cargado Clavat (*Spin Slash 360°* al mantener `[A]` moviéndose al `50%` de velocidad); Ataque Aéreo (`[B]->[A]`); *hitstop*, *knockback* `FX32`, parpadeo de daño, números de daño flotantes pixel-art y 3 objetivos en el *Test Arena* (1 Dummy inmortal + 2 Goblins con `60 HP` y *respawn* de `3.0s`) (`30/30` tests pasando).
- `06-loot-drops-and-inventory-core` (**Completado**): Sistema de *Drops Físicos en el Suelo* (*Loot Bounce* a `60 Hz` / `FX32` con parábola y rebote en `ground_y`), imán de proximidad y recolección automática, `InventoryCore` (Guiles, Bolsa de Magicite con tope de `10` esferas para `Fire/Blizzard/Thunder/Cure/Clear`, Pociones y Materiales de Forja con tope de `99`), Cofre de Tesoro interactivo en el *Test Arena*, vistas 3D con *Blob Shadow* para cada drop, popups flotantes retro al recoger (`+25 Gil`, `+1 Fire Magicite`) y resumen en el HUD (`36/36` tests pasando, `0` fugas de memoria).
- `07-lift-and-carry-mechanics` (**Completado**): Mecánica `[X]` *Lift & Carry* determinista a `60 Hz` / `FX32` (`LiftCarryConfig`, `InteractionFeedbackPort`, `CarryableEntityCore`, `DungeonPuzzleCore`, `LiftAndCarryCore`): levantamiento de barriles, Llave de Cristal y Esqueletos vivos sobre la cabeza del Clavat, feedback visual inmediato al presionar el botón con manos vacías (`on_lift_missed`), reducción de velocidad al `80%`, bloqueo de ataque con espada mientras carga, apilamiento en torre de hasta `3` niveles, lanzamiento parabólico con daño por impacto (`20` DMG + *knockback* + *hitstop*), división del *Test Arena* en **4 Cuartos de Actividad** con muros físicos `StaticBody3D` (`PSX_Dungeon` + `kenney_mini-dungeon`), e integración de Interruptor de Peso, Pedestal de Llave de Cristal y Reja de Mazmorra (`44/44` tests pasando).
- `08-magic-target-ring-and-stacking` (**Completado**): Sistema de Magia con `[Y]` (*Target Ring*), Fijación con `[L]` (*Ring Lock*) y Combinación de Hechizos (*Spell Stacking*) determinista a `60 Hz` / `FX32` (`MagicSpellConfig`, `MagicFeedbackPort`, `MagicCasterCore`, `InventoryCore.consume_magicite`): selección cíclica de *Magicite* con `[R]` (`E` / `RB`), proyección y movimiento en 8 direcciones del *Target Ring* al mantener `[Y]` (`Shift` / `U` / `Y` / `JOY_BUTTON_X`), anclaje de hasta `2` anillos en el suelo con `[L]` (`Q` / `Tab` / `LB`), tabla completa de *Spell Stacking* (`Fire/Fira/Firaga`, `Blizzard/Blizzara/Blizzaga`, `Thunder/Thundara/Thundaga`, `Cure/Cura/Curaga`, `Clear`, `Gravity`, `Holy`), daño en área con *knockback* radial, y **Altar Elemental de Magia** en la Plaza Central del *Test Arena* con recarga automática de *Magicite* (`50/50` tests pasando, `0` fugas de memoria).
- `09-visual-equipment-and-clavat-stats` (**Completado**): HUD Limpio estilo *FFCC: Ring of Fates* (sin texto de debug ni letreros 3D invasivos encima durante el juego), **Menú Principal `START` con Pausa** (`StartMenuCore` navegable con Mando `START`/`LB`/`RB`/`D-Pad`/`A`/`B` o Teclado `Esc`/`P`/`Q`/`E`/`WASD`/`Enter` y Ratón) con las **4 Pestañas Clásicas de *Ring of Fates*** (`[Equipamiento]`, `[Inventario / Magicite]`, `[Estado (Clavat)]` y `[Opciones / Debug]`), `ClavatStatsCore` y `ClavatEquipmentCatalog` (`Bronze Sword`, `Iron Gladius`, `Crimson Brand`, `Wooden Buckler`, `Mythril Shield`, `Traveler Tunic`, `Clavat Knight Crest`) con **actualización visual 3D en tiempo real** sobre la espada, escudo y diadema/casco del Clavat (`55/55` tests pasando, `0` fugas de memoria).
- `10-tutorial-stages-and-camera` (**Completado**): **Mazmorra Tutorial Progresiva de 5 Habitaciones Independientes (Stages)** (`TutorialStageDirectorCore` y `ArenaLayoutConfig`) y calibración de la **Cámara 3D (`FollowCameraCore`)** al encuadre teleobjetivo isométrico auténtico de *Ring of Fates* (`FOV = 34°`, `offset = (0.0, 7.6, 6.4)` sin muros altos en el borde Sur que tapen la cámara).
- `11-editable-stage-maps` (**Completado**): **Mapas de Stage 100% Editables en el Editor de Godot** (`StageMapRoot`, `GodotStageMapReader`, `GodotStageLoader`, `StageSequence` y catálogo de marcadores en `src/adapters/stage_map/markers/`):
  - **Cero layout de nivel en código**: Se eliminaron todas las posiciones, tamaños y textos de salas hardcodeados en `ArenaLayoutConfig`, `TutorialStageDirectorCore` y `GodotCombatArenaAdapter`.
  - **Dominio geométrico desacoplado**: `StageBox`, `StageGeometryMath` (unión de múltiples suelos, proyección y contención), `StageDefinition` y `StageChallengeEvaluatorCore` (`81/81` tests pasando, `0` fugas de memoria).
  - **Migración 1:1 de los 5 Stages**: Escenas `.tscn` en `levels/tutorial/stage_01_movement.tscn` a `stage_05_magic.tscn` con props modulares en `levels/props/` y secuencia `levels/tutorial/tutorial_dungeon.tres`.
- `12-painted-valley-art-pipeline` (**Completado**): **Pipeline Artístico y Shaders Procedurales de "Painted Valley" en Entorno Aislado**:
  - **Escena Sandbox Independiente**: `res://src/scenes/sandbox_painted_valley.tscn` con pradera, vegetación, árboles, cielo, Clavat y HUD con toggle en tiempo real. Cero impacto sobre el juego principal (`main.tscn`).
  - **Post-Proceso Kuwahara + Ink Line (`painted_post_process.gdshader`)**: Filtro Kuwahara adaptativo por cuadrantes, entintado de bordes cel-shading detectando IDs en Alpha con oclusión por buffer de profundidad y curva tonal filmic/aces.
  - **Textura de Pinceladas Seamless (`PaintedStrokesGenerator`)**: Generador determinista PRNG Mulberry32 de imagen $512 \times 512$ con envoltura toroidal para textura maestra del suelo.
  - **Hierba Procedural MultiMesh (`GodotPaintedGrassAdapter` & `painted_grass.gdshader`)**: 1200 briznas en anillos concéntricos con deformación sinusoidal por viento, gradiente de 2 tonos y fade de distancia.
  - **Shaders 3D y Atmósfera**: Suelo multiescala (`painted_ground.gdshader`), Cel Shading con pliegues y Alpha ID (`painted_cel.gdshader`), copas de árboles con normales esféricas (`painted_tree_crown.gdshader`) y cielo pictórico gouache (`painted_sky.gdshader`).
- `13-vegetation-reference-and-pixelation-tuning` (**Completado**): **Integración de Escena DemoForest (3D Pixel Art Vegetation)**:
  - **Escena de Referencia**: `res://vegetation_reference/Scenes/DemoForest.tscn` con controlador `demo_forest.gd`.
  - **Controlador Unificado**: Incluye `GodotPlayerController` (Clavat Knight con 15 FPS stepped y sombra blob), colisión física de suelo y seguimiento de cámara isométrica.
  - **Corrección de Texturas y Shaders**: Vinculación explícita de materiales `grass.tres`, `grassTall.tres`, `flower.tres` y textura `leaf_alpha.png` en `DemoForest.tscn`, eliminando dependencias rotas de rutas `.godot/imported` ajenas. Ajuste de sombras duras retro en `project.godot`.
  - **Ajuste de Pixelado en Vivo y Toggle de HUD**: Control dinámico mediante `stretch_shrink` en `SubViewportContainer` (teclas `1` a `6`, `+`/`-` entre 1x y 8x) y alternancia de HUD con tecla `[TAB]`.
  - **Suite de Pruebas**: `93/93` tests unitarios y de integración pasando en verde (`.\test.cmd`).
- `14-camera-minimap-and-stage-polish` (**Completado**): **Cámara Dinámica NDS, Orientación de Minimapa y Altura de Muros**:
  - **MinimapCore Desacoplado**: Lógica matemática pura (`src/core/ui/minimap_core.gd`) que corrige la rotación invertida del minimapa (alineado a la cámara con pivote central `pivot_offset = Vector2(41, 41)`) y mapea fielmente los movimientos hacia el Norte (eje $-Z$) y portales.
  - **Cámara Dinámica con Inercia Orgánica (`FollowCameraCore`)**: Incorpora amortiguación desacoplada ($X/Z$ a 6.2 vs $Y$ a 4.8) emulando el retraso elástico sutil (*human-like delay*) del operador de cámara de *Ring of Fates*, y elevación vertical reactiva a la altura del personaje (`height_lift_ratio = 0.55`).
  - **Muros Altos Oclusivos**: Altura por defecto de `WallMarker` elevada a `5.5m` y muros perimetrales Norte, Este y Oeste de `stage_01_movement.tscn` ajustados a `5.5m`, garantizando que la cara superior nunca sea visible dentro del frustum de cámara; faldones Sur conservados en `0.7m` para no tapar la visión.
  - **Suite de Pruebas**: `99/99` tests unitarios y de integración pasando al 100% en verde (`.\test.cmd`).
- `15-melee-combo-and-animations` (**Completado**): **Calibración de Impulsos de Combo Melee y Animaciones Chibi NDS**:
  - **Curva de Impulso Progresiva FX32**: Golpe 1 estático en el sitio (`step_fx32 = 0`), Golpe 2 con paso moderado hacia adelante (`step_fx32 = 650`), y Golpe 3 Finisher con gran lunge potente (`step_fx32 = 1800`, más del doble que Golpe 2).
  - **Cancel Window y Reseteo Estricto**: Cancel window a partir del frame 12 para encadenar golpes fluidamente con input buffer; ataques distanciados resetean a `STATE_IDLE` y el siguiente ataque vuelve a ser el Golpe 1 estático.
  - **Animación Chibi y Normalización Temporal**: Sincronización ágil de ataques en el personaje chibi (`kenney_character.glb`) escalando la reproducción a la duración real del ataque (`progress * anim.length`) a 15 FPS stepped, eliminando cortes toscos y asegurando compatibilidad de sockets de armadura (`RightHandSocket`/`LeftHandSocket`).
  - **Suite de Pruebas**: `101/101` tests unitarios y de integración pasando al 100% en verde (`.\test.cmd`).
- `16-forest-architecture-integration` (**Completado**): **Unificación Arquitectural del Nivel Bosque y Escala de Resolución**:
  - **Estructura Canónica de Assets**: Erradicación de la carpeta temporal `game/vegetation_reference/`. Migración organizada a `assets/models/forest/`, `assets/textures/forest/`, `assets/materials/forest/`, `src/shaders/forest/` y nivel canónico en `levels/forest/forest_level.tscn`.
  - **Selector de Arranque y Navegación Dual**: `boot_selector.tscn` como escena principal con acceso a [1] Mazmorra Tutorial (`main.tscn` para mecánicas) y [2] Nivel Bosque (`forest_level.tscn` para shaders y conceptos artísticos). Retorno a selector con `[ESCAPE]`.
  - **Escala de Resolución Diferenciada y Ajuste en Vivo**: Escala por defecto de 2x (`stretch_shrink = 2`) en el Bosque y 1x (nativa) en el Tutorial. Ambos mapas soportan escalado en vivo (teclas `1`-`6`, `+`/`-`) y toggle de HUD con `[TAB]`.
  - **Suite de Pruebas**: `103/103` tests unitarios y de integración pasando al 100% en verde (`.\test.cmd`).
- `17-forest-colorimetry-presets` (**Completado**): **Presets de Colorimetría e Iluminación Cinemática para el Bosque (Painted Valley)**:
  - **Core Cinemático (`ForestColorimetryCore`)**: Clase pura `RefCounted` en `src/core/forest/forest_colorimetry_core.gd` con las 4 tablas de color de Painted Valley (`Noon`, `Afternoon`, `Golden Hour`, `Sunset`) y función de interpolación continua determinista `blend_presets(elevation: float)` que sienta las bases para un ciclo día/noche futuro.
  - **Transformación Integral y Mimetización**: Modulación reactiva del sol (`DirectionalLight3D` con inclinación según elevación $e$ y color), atmósfera (`WorldEnvironment` con cielo procedural, luz ambiental y niebla) y parámetros de shader de vegetación (`ground_color` en suelo, `color` en hojas, `grass_color` en hierba, tinte de flores y partículas).
  - **Atajos en Vivo y HUD**: Teclas directas `7` (Noon), `8` (Afternoon), `9` (Golden Hour), `0` (Sunset) y tecla `G` para ciclar, con feedback visual de hora y elevación en el HUD (`[TAB]`).
  - **Suite de Pruebas**: `109/109` tests unitarios y de integración pasando al 100% en verde (`.\test.cmd`).
- `18-performance-metrics-and-wind-control` (**Completado**): **Módulo de Monitoreo de Rendimiento (FPS/RAM/VRAM) y Control de Viento**:
  - **Módulo de Telemetría (`PerformanceMonitorCore`)**: Clase pura `RefCounted` en `src/core/metrics/performance_monitor_core.gd` que muestrea y formatea en tiempo real FPS, tiempo de cuadro (`ms`), memoria RAM estática (`MB`) y memoria de video VRAM (`MB`).
  - **Controlador de Viento (`WindControllerCore`)**: Clase pura `RefCounted` en `src/core/environment/wind_controller_core.gd` con 5 niveles discretos de viento (`Calma 0.0`, `Brisa 0.15`, `Normal 0.40`, `Fuerte 0.80`, `Vendaval 1.50`) y almacenamiento desacoplado de `wind_direction: Vector3`.
  - **Integración Visual y Teclado**: Modulación en vivo del shader global `wind_strength` mediante la tecla `[V]` en el Bosque. Integración de la línea de telemetría completa en los HUDs desplegables (`[TAB]`) tanto del Bosque como de la Mazmorra Tutorial.
  - **Suite de Pruebas**: `117/117` tests unitarios y de integración pasando al 100% en verde (`.\test.cmd`).
- `19-input-parity-and-adaptive-hud` (**Completado**): **Paridad Total de Controles (Gamepad / Teclado) y HUDs Adaptativos Descongestionados**:
  - **Core Desacoplado de Dispositivo (`InputDeviceCore`)**: Clase pura `RefCounted` en `src/core/input/input_device_core.gd` con detección en caliente de `DEVICE_KEYBOARD` y `DEVICE_GAMEPAD`, diccionario de acciones universales PC/Xbox (`(A)`, `(B)`, `(X)`, `(Y)`, `[Back]`, `[Start]`, `[D-Pad]`, `[R3]`) y formateadores de cadenas de atajos contextuales para HUDs.
  - **Boot Selector Adaptativo (`boot_selector.gd`)**: Navegación completa mediante D-Pad / Stick analógico, confirmación con botón `(A)` / `[Enter]`, y pie de ayuda adaptativo en tiempo real.
  - **Nivel Bosque Descongestionado (`forest_level.gd`)**: Rediseño a HUD mínimo de dos líneas por defecto (telemetría esencial de rendimiento y parámetros de resolución/color/viento + atajos adaptativos limpios), conmutación al panel detallado con `[Back]` / `[TAB]`, y mapeo de Gamepad para pixelado (`D-Pad ↑/↓`), colorimetría (`D-Pad ←/→`), ciclo de viento (`R3`) y salida (`[Start]`).
  - **Mazmorra Tutorial Adaptativa (`main.gd`)**: Soporte de `[Back]` para telemetría de depuración, `D-Pad ↑/↓` para pixelado y actualización dinámica de leyendas en la barra inferior según el dispositivo en uso.
  - **Suite de Pruebas**: `125/125` tests unitarios y de integración pasando al 100% en verde (`.\test.cmd`).
- `20-unified-start-menu-and-controls` (**Completado**): **Unificación del Menú START, Controles y Magia entre Mapas**:
  - **Menú START Modal en el Nivel Bosque (`forest_level.gd`)**: Integración completa de `StartMenuCore` con las 4 pestañas canónicas de *Ring of Fates* (`[Equipamiento]`, `[Inventario]`, `[Estado Clavat]` y `[Opciones]`). Abre con `[Start]` / `[ESC]`, pausando la física del jugador y la interacción sin salidas abruptas del juego.
  - **Opciones Ambientales en el Menú START**: Incorporación en la pestaña `[Opciones]` de selectores interactivos para Pixelado (1x-8x), Preset de Colorimetría (Noon, Afternoon, Golden Hour, Sunset), Intensidad de Viento (Calma a Vendaval) y botón "Salir al Selector de Escenas". Se añade también la opción de retorno al selector en la Mazmorra Tutorial (`main.gd`).
  - **Paridad de Magia Básica y Target Ring 3D en el Bosque**: Conexión de `InventoryCore` con magicites iniciales (`Fire`, `Blizzard`, `Thunder`, `Cure`) y `MagicCasterCore` para canalizar hechizos manteniendo el botón `(X)` / `Shift`, proyectando el *Target Ring* con color elemental dinámico sobre el prado y ciclando con `[RB]` / `[E]`.
  - **Suite de Pruebas**: `128/128` tests unitarios y de integración pasando al 100% en verde (`.\test.cmd`).
- `21-scene-agnostic-character-controller` (**Completado**): **Controlador de Personaje y Magia Agnósticos a la Escena**:
  - **Salto Determinista Exclusivo en Espacio**: Erradicación del doble `poll_frame()` en el `_physics_process` de `forest_level.gd` que anulaba los eventos `just_pressed`, restaurando el salto reactivo inmediato con `Espacio` en teclado y `(A)` de Xbox en gamepad.
  - **Paridad Canónica de Menús (Confirmar A / Cancelar B)**: En `StartMenuCore`, el botón físico `(A)` de Xbox / `Enter` confirma y el botón `(B)` de Xbox / `ESC` cancela y cierra el menú sin alterar la escala de resolución ni ninguna opción bajo el cursor.
  - **Adaptador Visual Universal de Magia (`GodotMagicVisualAdapter`)**: Módulo reusable desacoplado que proyecta el *Target Ring* 3D con haz vertical translúcido, rotación continua dinámica (a 2.8 rad/s), etiqueta 3D con nombre y stack, anillos fijados (*Ring Lock*) y columnas de explosión elemental (`SpellBurstEffect`) tanto para el jugador como para futuros aliados IA y enemigos en cualquier escena.
  - **Alineación con Perspectiva de Cámara**: El desplazamiento del anillo mágico respeta la orientación de la cámara activa en todas las escenas (`camera_relative_axes = true`), garantizando idéntico comportamiento en el Bosque y en el Tutorial.
  - **Suite de Pruebas**: `133/133` tests unitarios y de integración pasando al 100% en verde (`.\test.cmd`).
- `22-forest-species-colorimetry-araguaney` (**Completado**): **Especies de Árboles con Colorimetría Propia y Preset Araguaney**:
  - **Especies Botánicas en Core (`ForestColorimetryCore`)**: Incorporación de la paleta propia para la especie **Araguaney** (`araguaney_leaves_color`) en los 4 presets de iluminación (desde amarillo canario luminoso a mediodía hasta ámbar/fuego crepuscular en Sunset), con soporte de interpolación continua (`blend_presets`).
  - **Materiales Desacoplados y Partículas Propias**: Creación de `leaves_araguaney_mat.tres` para follaje dorado y `leaf_araguaney_particle.tres` / `ShaderMaterial_ara_particle` para la lluvia de pétalos/flores amarillas de los araguaneyes.
  - **Asignación Coherente en el Bosque (`forest_level.tscn` y `forest_level.gd`)**: Los árboles `tree3` y `tree7` (copas múltiples) se transforman en **Araguaneyes** dorados con partículas a juego, mientras que `tree` (copa simple) y `tree5`, `tree6` (copas múltiples) son **Robles** que comparten de forma uniforme el material verde `leaves_mat.tres`. Al cambiar de preset lumínico en tiempo real o en el menú de pausa, ambas especies transforman su color armoniosamente respetando su identidad botánica.
  - **Suite de Pruebas**: `133/133` tests unitarios y de integración pasando al 100% en verde (`.\test.cmd`).
- `23-araguaney-foliage-contrast-and-volume` (**Completado**): **Calibración de Contraste, Saturación y Volumen del Follaje del Araguaney**:
  - **Paleta de Oro Botánico de Alto Contraste**: Recalibración de `araguaney_leaves_color` en `ForestColorimetryCore` hacia tonos de oro y ámbar más densos y saturados (Noon: `Color(0.94, 0.72, 0.05)`, Afternoon: `Color(0.92, 0.62, 0.08)`, Golden Hour: `Color(0.90, 0.48, 0.06)`, Sunset: `Color(0.82, 0.35, 0.10)`), eliminando el lavado hacia blanco que generaba la luz solar diurna.
  - **Escalonado Cel-Shaded Nítido (`light_steps = 4.0`)**: Ajuste en `leaves_araguaney_mat.tres` para marcar bandas de penumbra cálida/mostaza bien definidas, proyectando relieve y volumen tridimensional visible en las copas de los árboles `tree3` y `tree7`.
  - **Sincronización de Partículas Florales**: Actualización de `leaf_araguaney_particle.tres` y `ShaderMaterial_ara_particle` en `forest_level.tscn` con el nuevo tono oro base.
  - **Suite de Pruebas**: `133/133` tests unitarios y de integración pasando al 100% en verde (`.\test.cmd`).
- `24-designer-friendly-inspector-exports` (**Completado**): **Arquitectura Amigable para Game Design, Exportación en el Inspector y Live Preview**:
  - **Regla Institucional Innegociable**: Consagrada en `.agents/AGENTS.md` y `docs/contexto_proyecto.md` la prioridad arquitectónica "Editor-First & Designer-Friendly Architecture", exigiendo que todo parámetro estético y de tuning sea accesible en el Inspector de Godot sin tocar código.
  - **Propiedades `@export` y Enums Reactivos en `forest_level.gd`**: Organización mediante 5 grupos temáticos (`Atmósfera y Presets`, `Follaje de Árboles`, `Vegetación y Suelo`, `Viento y Clima`, `Cámara y Pixelado Retro`) con enums tipados (`PresetChoice`, `WindLevelChoice`, `PixelScaleChoice`) y rangos validados (`@export_range`).
  - **Soporte `@tool` y Live Preview Reactivo**: Implementación de setters con `_apply_active_settings()`, sincronización bidireccional (`_sync_inspector_colors_from_preset`) y selector `override_preset_colors` para permitir al Game Designer alterar colores en tiempo real sin que el cambio de hora los pise si desea personalización fija.
  - **Suite de Pruebas**: `134/134` tests unitarios y de integración pasando al 100% en verde (`.\test.cmd`).
- `25-forest-obstacles-collision` (**Completado**): **Colisiones Físicas de Obstáculos en el Nivel Bosque (Árboles y Rocas)**:
  - **Colisión de Tronco en Árboles (Estándar Action-RPG)**: Generación automática en `_setup_obstacle_collisions()` de cuerpos físicos `StaticBody3D` con formas `CylinderShape3D` cilíndricas ajustadas a la base del tronco de los 5 árboles (`tree`, `tree3`, `tree5`, `tree6`, `tree7`), impidiendo atravesar los troncos mientras se permite libremente caminar bajo las ramas y el follaje de las copas.
  - **Colisión Sólida en Rocas**: Cuerpos `StaticBody3D` (`RockStaticBody`) con `CylinderShape3D` proporcionales para `rock22`, `rock23` y `rock24`.
  - **Bordes Abiertos**: Se respeta la decisión de diseño de mantener los bordes del suelo libres de muros perimetrales.
  - **Configuración en Inspector (`@export_group("Físicas y Colisiones de Obstáculos")`)**: Exposición de `enable_obstacle_collisions`, `tree_collision_radius`, `tree_collision_height`, `rock_collision_radius` y `rock_collision_height`.
  - **Suite de Pruebas**: `135/135` tests unitarios y de integración pasando al 100% en verde (`.\test.cmd`).
- `26-modular-stage-transitions` (**Completado**): **Transiciones Modulares entre Stages y Escenas (`Modular Transitions`)**:
  - **Shader Multifunción Retro (`transition.gdshader`)**: 4 modos canónicos procedurales estilo Nintendo DS: Fade Negro clásico, Wipe Horizontal, Iris Circular y Cortinilla Rombo/Diamante mediante generación de texturas de distancia matemática sin texturas pesadas.
  - **Máquina de Estados Determinista Pura (`ScreenTransitionCore`)**: `IDLE` -> `FADING_OUT` -> `COVERED` -> `FADING_IN` -> `IDLE` a 60 Hz en `RefCounted` con bloqueo de controles de jugador para evitar ghost inputs.
  - **Adaptador Reutilizable (`GodotScreenTransitionAdapter`)**: Nodo sobre `CanvasLayer` (layer 100) con API de alto nivel `transition_to_scene()` y `transition_action()` para recambio de Stages.
  - **Sandbox Interactivo de Calibración (`sandbox_transitions.tscn` / `.gd`)**: Escena independiente para previsualizar los 4 presets con teclado `[1-4]` y calibrar duraciones `[↑/↓]` en vivo.
  - **Integración Global**: Transición suave en el cambio de habitáculos de la Mazmorra Tutorial (`main.gd`) y conmutación de escenas desde el Selector de Arranque (`boot_selector.gd`).
  - **Suite de Pruebas**: `142/142` tests pasando al 100% en verde (`.\test.cmd`).
- `27-responsive-ui-and-viewport-scaling` (**Completado**): **Sistema Global de UI Responsive y Escalado de Viewport**:
  - **Resolución Virtual Base y Escalado en `project.godot`**: `viewport_width = 1280`, `viewport_height = 720`, `stretch/mode = "canvas_items"`, `stretch/aspect = "expand"` y `resizable = true`. La interfaz se escala proporcionalmente a cualquier ventana sin recortes ni barras negras.
  - **Flujo Dinámico de Botones (`HFlowContainer`)**: Refactorización del panel en `sandbox_transitions.gd` para que los botones de presets se reorganicen automáticamente en múltiples filas en pantallas reducidas.
  - **Anclajes Elásticos y Smart Autowrap**: Eliminación de offsets fijos (`offset_right = 880/780`) en `forest_level.gd` y `main.gd`, reemplazados por `PRESET_TOP_WIDE`, `SIZE_EXPAND_FILL` y `TextServer.AUTOWRAP_WORD_SMART`.
  - **Suite de Pruebas**: `145/145` tests unitarios y de integración pasando al 100% en verde (`.\test.cmd`).
- `28-godot-skys-atmospheric-system` (**Completado**): **Módulo de Cielo Estilizado e Iluminación Atmosférica (`GodotSkys` y Painted Valley)**:
  - **Core Desacoplado (`GodotSkyCore`)**: Núcleo determinista en `RefCounted` para la gestión de mezclas día/noche, densidad de nubes, velocidad de viento y los 4 presets de color de Painted Valley (`Noon`, `Afternoon`, `Golden Hour`, `Sunset`).
  - **Adaptador Visual `@tool` (`GodotSkyAdapter`)**: Nodo `WorldEnvironment` que gestiona `godot_sky.gdshader` y texturas `clouds_01.tres` a `clouds_07.tres`, exponiendo propiedades organizadas en `@export_group` para ajuste fino en el Inspector de Godot con Live Preview.
  - **Sandbox Interactivo 3D (`sandbox_sky.tscn` / `.gd`)**: Escena dedicada con rotación de cámara en 360°, selector interactivo de presets `[1-4]`, cambio dinámico de nubes `[C]`, calibración de densidad `[D]` y responsive UI.
  - **Integración con Selector de Arranque**: Botón `[ 4 ]` en `boot_selector.gd` con navegación fluida en teclado y gamepad.
  - **Suite de Pruebas**: `150/150` tests unitarios y de integración pasando al 100% en verde (`.\test.cmd`).
- `29-painted-valley-sky-and-clouds` (**Completado**): **Cielo y Nubes Procedurales de Painted Valley (Sky Shader)**:
  - **Core Analítico (`PaintedSkyCore`)**: Traducción exacta de `sky.js` y sus claves `KEYS` ($e = 2^\circ$ a $50^\circ$) con trayectoria solar continua de $12.0$h a $20.4$h (sunset) y vector del valle `HERO = [0.6, 0.8]`.
  - **Sky Shader Procedural (`painted_sky.gdshader`)**: Gradiente tri-tonal (`zenith`, `mid`, `horizon`), corona solar de tres capas exponenciales ($sd^6$, $sd^{80}$, $sd^{1200}$), disco solar nítido, nubes cúmulo gigantes modeladas con SDF y protuberancias coliflor (`voronoi_lumps`), sombreado cel-shaded (`u_cloud_lit`, `u_cloud_mid`, `u_cloud_shade`, `u_cloud_under`), cordillera alpina de fondo con pico Matterhorn piramidal, canalizos de nieve y banco de nubes bajas envolvente (`bankAt`).
  - **Adaptador Visual `@tool` (`PaintedSkyAdapter`)**: Nodo `WorldEnvironment` que gestiona el shader procedural con Live Preview en el editor y exportaciones organizadas.
  - **Sandbox Interactivo 3D (`sandbox_painted_sky.tscn` / `.gd`)**: Escena dedicada con control horario continuo por teclado/botones, atajos de presets `[1-4]` y cámara libre 360°.
  - **Selector de Arranque y Bosque**: Botón `[ 5 ]` en `boot_selector.gd` y conmutador `@export var sky_mode` en `forest_level.gd` (Procedural / GodotSkys / Painted Valley).
  - **Suite de Pruebas**: `155/155` tests unitarios y de integración pasando al 100% en verde (`.\test.cmd`).
- `30-ghibli-anime-clouds-comparison` (**Completado**): **Comparativa de Nubes Cel-Shaded Estilo Studio Ghibli / Anime (Opción A vs Opción B)**:
  - **Opción A (Shader 2D Anime)**: `anime_sky_2d.gdshader` y `anime_sky_2d_adapter.gd` implementando cielo procedural con gradiente estilizado, horizonte difuso, disco solar nítido y capas FBM cel-shaded en 2 bandas de iluminación (Día y Atardecer). Integrado en `sandbox_anime_sky_2d.tscn`.
  - **Opción B (Cúmulos 3D de Mallas)**: `ghibli_cloud_mesh.gdshader` y `ghibli_cloud_mesh.gd` implementando la técnica de Lightning Boy Studio con racimos de 10 esferas interconectadas, normales radiales unificadas relativas al centro de masa, cel-shading de 3 bandas nítidas y rim lighting perimetral sobre el nivel de bosque real. Integrado en `sandbox_ghibli_clouds_3d.tscn`.
  - **Integración y Selector de Arranque**: Botones interactivos `[ 6 ]` y `[ 7 ]` en `boot_selector.gd` para navegación directa en teclado y mando.
  - **Clean CLI Runner**: Script `capture_clouds.cmd` para renderizado y captura automatizada de capturas de comparación.
  - **Suite de Pruebas**: `158/158` tests unitarios pasando al 100% en verde (`.\test.cmd`).
- `31-magic-vfx-and-glyphs` (**Completado**): **Sistema de Efectos Visuales y Glifos Rúnicos de Magia (VFX)**:
  - **Componente Reutilizable (`RetroVFXSprite3D`)**: Subclase de `Sprite3D` (`axis = AXIS_Y`, `shaded = false`, `texture_filter = TEXTURE_FILTER_NEAREST`) para animación secuencial de spritesheets/frames retro en quads horizontales sobre el suelo o billboards, con modos `LOOP` y `ONESHOT` con autodestrucción segura (`queue_free`).
  - **Aura de Canalización en los Pies**: Animación rúnica continua (`Effect_Constellation`) en el suelo bajo el Clavat mientras canaliza `[Y]`.
  - **Glifo Móvil en el Suelo (Target Ring)**: Calcomanía rúnica animada (`Effect_EldenRing`) a escala `1.0x` que se desplaza libremente en 8 direcciones.
  - **Anillos Fijados (`Ring Lock` con `[L]`)**: Persistencia del glifo en el suelo con escala aumentada a **`1.25x`** para diferenciación visual inequívoca.
  - **Detonación de Hechizo (`SpellBurstEffect`)**: Animación de estallido mágico (`Effect_Explosion2`) en modo `ONESHOT` en la posición del impacto.
  - **Suite de Pruebas**: `163/163` tests unitarios pasando al 100% en verde (`.\test.cmd`).
- `32-magic-glyph-visibility-modes` (**Completado**): **Modos de Visibilidad y Anti-Oclusión del Glifo Mágico sobre Vegetación**:
  - **5 Modos de Visibilidad en Tiempo Real (`GlyphVisibilityMode`)**:
    1. `OVERLAY` (Rayos X / Encima): Desactiva prueba de profundidad (`no_depth_test = true`, `render_priority = 10`) en los glifos.
    2. `LEVITATING` (Disco Levitante): Eleva el plano del glifo a `Y = 0.35m` sobre la punta de la vegetación con pulsación senoidal.
    3. `LIGHT_BEAM` (Haz Vertical FFCC): Haz cilíndrico vertical translúcido de 2.5m que emerge del glifo atravesando la vegetación.
    4. `GRASS_FLATTEN` (Aplastamiento de Grama): Vertex displacement en `grass_billboard.gdshader` que inclina y aplasta radialmente las briznas hacia afuera bajo el radio del anillo.
    5. `ALL_COMBINED` (Todo Activado): Activa simultáneamente los 4 efectos para máxima legibilidad e impacto estético.
  - **Integración en Menú START**: Configurable en caliente desde la pestaña `[Opciones]` (`Visibilidad del Glifo`) con navegación fluida en teclado y mando.
  - **Suite de Pruebas**: `167/167` tests unitarios pasando al 100% en verde (`.\test.cmd`).
- `33-classic-config-menu-layout` (**Completado**): **Maquetación Clásica del Menú de Configuración (Classic Config Menu Layout)**:
  - **Estructura Reticular Fiel al Wireframe JRPG**: Marco exterior centrado con bordes redondeados y fondo pizarra oscuro, cabecera con línea decorativa `— CONFIG ——————` y distintivo superior derecho `[ Config ]`.
  - **Tabla de Dos Columnas**: Columna izquierda con nombres alineados, separador vertical nítido, columna derecha con control de carrusel alineado horizontalmente (`◀  Valor Actual  ▶`, Opción B) y divisores horizontales sutiles entre filas.
  - **Ocultamiento de Secciones Pendientes**: Las pestañas no trabajadas a fondo (Equipo, Bolsa/Inventario, Estado/Héroe) se ocultan del flujo principal, abriendo el menú START directamente en la pantalla de opciones de configuración.
  - **Selección Limpia sin Puntero de Mano**: Resaltado reactivo de fondo de fila con alto contraste y texto dorado/blanco, sin cursor visual invasivo (`no sin cursor visual`).
  - **Catálogo Canónico de 10 Opciones**: Pixelado, Colorimetría solar, Viento, Visibilidad de Glifo, Caminata Stick 360°/8-dir, Giro Suave/Instantáneo, Animación 15/60 FPS, Hitbox de espada, Telemetría técnica y Salir al Selector.
  - **Componente Desacoplado y Agnóstico**: `GodotClassicConfigMenuAdapter` integrado de forma idéntica en `ForestLevel` y `Main`.
  - **Suite de Pruebas**: `174/174` tests unitarios pasando al 100% en verde (`.\test.cmd`).
- `34-gamepad-profile-and-test-hardening` (**Completado**): **Perfil Canónico de Mando, Erradicación de Conflictos y Suite de Pruebas Robustas**:
  - **Erradicación del Salto de Opciones en Menú**: Identificación y eliminación del doble despacho de eventos (eliminación de la mutación duplicada entre `_unhandled_input` y `step_menu()`), garantizando navegación fluida y precisa de 1 opción por pulsación en D-Pad y Stick analógico con deadzone.
  - **Perfil Canónico de Mando sin Conflictos**: Stick y Cruceta (D-Pad) dedicados 100% a la locomoción en Gameplay; eliminación de atajos invasivos de pixelado/colorimetría en la cruceta, centralizando todos los ajustes en el Menú Clásico de Configuración con `[Start]`.
  - **Corrección Crítica de Salto ("ya no puedo saltar")**: Identificación del bug de doble sondeo (`double polling`) donde una llamada redundante a `poll_frame()` en el bucle del nivel consumía y reseteaba el flanco `button_b_just_pressed` antes de que `GodotPlayerController.step_physics()` pudiera registrar el salto. Removida la redundancia y añadido soporte de simulación de teclas/botones físicos en `GodotPlayerInputAdapter`.
  - **Suite de Pruebas de Blindaje (`Test Hardening`)**:
    - `test_player_input_adapter.gd`: Validación unitaria de `GodotPlayerInputAdapter` (polling determinista, flancos `just_pressed` vs sostenidos, deadzone y multi-dispositivos).
    - `test_magic_target_ring.gd`: Ampliación con fusiones complejas de *Spell Stacking* (`Gravity`, `Holy`), tiers elementales (`Blizzara/ga`, `Thundara/ga`, `Cura/ga`, `Clear`) y límites de capacidad en Altares.
    - `test_start_menu_and_equipment.gd`: Ampliación de `ClavatStatsCore` con mitigación de daño con defensa (`take_damage`), piso mínimo garantizado de 1 HP, bonos de daño físico/mágico y escalado de vida con armaduras.
    - `test_forest_level.gd`: Verificación E2E de salto inmediato determinista en `_physics_process` sin borrado de flanco.
  - **Suite de Pruebas**: `184/184` tests unitarios pasando al 100% en verde (`.\test.cmd`).
- `35-scene-agnostic-magic-vfx-and-targeting` (**Completado**): **Orquestación Universal de Magia, Paridad de VFX entre Escenas, Orientación Dinámica al Glifo y Tutorial Infinito**:
  - **Paridad Universal de Magia y VFX**: Integración de `GodotMagicVisualAdapter` en `main.gd` a través de `GodotCombatArenaAdapter`, compartiendo exactamente los mismos glifos rúnicos (`Effect_EldenRing`), aura corporal (`Effect_Constellation`), anillos fijados `Ring Lock` (1.25x), columnas de luz y detonaciones de hechizo (`SpellBurstEffect` con `Effect_Explosion2`) que en el Bosque.
  - **Orientación Dinámica Corporal hacia el Glifo (`Face Target Ring`)**: Al canalizar magia sosteniendo `[Y]`, `GodotPlayerController` rota dinámicamente el torso del Clavat en tiempo real hacia el centro del Target Ring en el plano XZ (`atan2(dx, dz)`), eliminando el desfase cinemático y asegurando que el personaje siempre encare la magia que manipula.
  - **Modos de Visibilidad Hiper-Diferenciados**:
    - `OVERLAY`: `render_priority = 12` y sin prueba de profundidad (rayos X).
    - `LEVITATING`: Elevación ostensible a `0.60m` con flotación senoidal de `0.09m`.
    - `LIGHT_BEAM`: Columna cilíndrica de luz vertical de `3.6m` de altura con mezcla aditiva intensa (`blend_mode = BLEND_MODE_ADD`, alpha 0.45).
    - `ALL_COMBINED`: Fusión total simultánea.
    - Sincronizado en el menú de configuración de `main.gd` como opción interactiva.
  - **Magia Infinita en Desarrollo (`infinite_magicite`)**: Soporte en `InventoryCore` para auto-abastecer y no consumir a cero las esferas de magicite durante pruebas y exploración.
  - **Bucle Infinito Continuo del Tutorial**: Al cruzar la puerta norte del Stage 5 (Altar Mágico), el director reinicia la secuencia al Stage 1 con la transición de pantalla (`diamond_wipe`), permitiendo práctica ininterrumpida.
  - **Suite de Pruebas**: `186/186` tests unitarios pasando al 100% en verde (`.\test.cmd`).
- `36-floating-chronicle-prop-and-magic-reactions` (**Completado**): **Crónica Mística Flotante, Luciérnagas y Reacción Elemental a la Magia**:
  - **Malla 3D Personalizada (`deeply_chronicle.glb`)**: Integración directa del modelo de crónica con pivote centrado y rotación continua (`spin_speed`).
  - **Flotación Senoidal Suave**: Oscilación armónica calculada en `ChronicleCore` (`hover_height`, `hover_amplitude`, `hover_frequency`).
  - **Enjambre de Luciérnagas Mágicas (`CPUParticles3D`)**: Partículas esféricas orbitantes con brillo aditivo (`BLEND_MODE_ADD`) que sobrevuelan el objeto.
  - **Resonancia Cromática Elemental**: Al detonar magia cerca de la crónica (Fuego, Hielo, Trueno, Cura, Gravedad o Sacro), ésta y sus luciérnagas se tiñen reactivamente con el color elemental y despliegan una etiqueta 3D flotante (*"¡Resonancia Ígnea!"*, *"¡Resonancia Glacial!"*, etc.).
  - **Configurabilidad en Inspector (`@export`)**: Soporte `@tool` con grupos de inspector para altura, velocidad de giro, radio/cantidad de luciérnagas y colores con vista previa en tiempo real.
  - **Integración Multiescena**: Incorporado en el claro del **Bosque** (`ForestLevel`) y en la sala de magia del **Tutorial** (`Main`).
  - **Suite de Pruebas**: `189/189` tests unitarios pasando al 100% en verde (`.\test.cmd`).
- `37-seven-arcane-spells-and-chronicle-altar` (**Completado**): **7 Hechizos Arcanos Propios, Altar Oficial de Crónica y Unicidad en el Bosque**:
  - **Eliminación del Cristal Estático Duplicado**: Limpieza del nodo estático `"Crystal"` en `forest_level.tscn` y protección defensiva en `forest_level.gd`, garantizando que en el bosque solo exista una única Crónica animada con levitación, giro y luciérnagas.
  - **Altar Oficial Consagrado**: Integración de `GodotChronicleProp` en `GodotCombatArenaAdapter` sustituyendo el orbe esférico básico de prueba, posicionando la Crónica como el Altar Elemental oficial interactivo tanto en el Stage 5 del tutorial como en el Bosque.
  - **Sistema de 7 Elementos Arcanos Propios**: Sustitución de los nombres de Final Fantasy por el lore arcano original:
    1. 🔥 **Pyra** (*Fuego / Calor*) - `#FF5A36`
    2. ❄️ **Crio** (*Hielo / Escarcha*) - `#4DD0E1`
    3. ⚡ **Fulgor** (*Rayo / Tormenta*) - `#FFD54F`
    4. 🌪️ **Céfiro** (*Viento / Vórtice*) - `#80E8B6`
    5. 💚 **Vita** (*Sanación / Vitalidad*) - `#81C784`
    6. 🌌 **Gravitas** (*Gravedad / Vacío*) - `#BA68C8`
    7. ✨ **Lumen** (*Luz Sagrada / Resplandor*) - `#FFF59D`
  - **Ciclo Completo de 7 Magicites**: Soporte en `MagicSpellConfig` e `InventoryCore` para provisionar y ciclar los 7 magicites individuales con [E / R1].
  - **Suite de Pruebas**: `195/195` tests unitarios pasando al 100% en verde (`.\test.cmd`).
- `38-editor-friendly-chronicle-prop-scene` (**Completado**): **Escena Prefabricada de Crónica Mística (.tscn), Integración Visual en Niveles y Cero Creaciones por Código**:
  - **Escena Reutilizable (`chronicle_prop.tscn`)**: Creación de `res://src/scenes/props/chronicle_prop.tscn` con nodo raíz `GodotChronicleProp` en modo `@tool`, con vista previa en vivo de flotación senoidal, rotación y halo de luciérnagas orbitantes directamente en el editor 3D de Godot.
  - **Instanciación en `forest_level.tscn`**: El prop ahora está colocado visualmente dentro de la escena del Bosque bajo el nodo `World`, permitiendo al diseñador moverlo con el gizmo 3D y ajustar altura, velocidad de giro, radio/cantidad de luciérnagas y colores directamente en el panel Inspector sin programar.
  - **Vinculación Reactiva en Código**: `forest_level.gd` expone `@export var chronicle_prop_node` y se enlaza directamente al nodo existente en la jerarquía, eliminando por completo cualquier spawn dinámico artificial por código y garantizando unicidad $O(1)$ sin duplicados.
  - **Suite de Pruebas**: `197/197` tests unitarios pasando al 100% en verde (`.\test.cmd`).
- `39-target-ring-depth-occlusion-and-grass-interaction` (**Completado**): **Oclusión 3D del Anillo de Apuntado, Deformación Sutil de Césped y Resplandor Elemental**:
  - **Oclusión 3D Real (Z-Test Estándar)**: Configuración de `no_depth_test = false` por defecto en `GodotMagicVisualAdapter` y `RetroVFXSprite3D`. Cualquier geometría 3D en primer plano (el cristal de la Crónica Mística, troncos de árboles, rocas, Clavat) ocluye naturalmente el glifo del Target Ring cuando pasa detrás de ellos.
  - **Desplazamiento Sutil de Vértices en Césped (`grass_billboard.gdshader`)**: Calibración sutil de inclinación y aplastamiento ($Y -0.18$, $XZ +0.15$) que empuja suavemente las briznas hacia afuera desde el centro del círculo, despejando el área interior para una lectura limpia del glifo.
  - **Resplandor y Tinte Elemental en Puntas**: Tinte emisivo reactivo en el fragment shader según la distancia al anillo, iluminando las puntas de la hierba (`(1.0 - UV.y)`) con el color elemental exacto del hechizo (Pyra, Crio, Fulgor, Céfiro, Vita, Gravitas o Lumen).
  - **Soporte Multianillo (Activo + Ring Lock)**: El shader procesa hasta 4 anillos simultáneos (`u_magic_rings_pos[4]` y `u_magic_rings_color[4]`), conservando la deformación e iluminación en los anillos fijados en el suelo.
  - **Suite de Pruebas**: `201/201` tests unitarios pasando al 100% en verde (`.\test.cmd`).
- `40-procedural-grass-ring-and-crisp-hud-spell-label` (**Completado**): **Anillo Procedural en Shader de Pasto, Tinte Vivo y Texto HUD Nítido Inmune a la Escala de Pixelado**:
  - **Retiro del Sprite VFX del Suelo**: Desactivada la proyección de quads de sprites planos sobre el terreno en el adaptador, eliminando artefactos y superposiciones artificiales.
  - **Anillo de Delimitación Procedural en Pasto y Suelo**: En `grass_billboard.gdshader` y `ground_shader.gdshader`, la hierba y la tierra dibujan una circunferencia perimetral luminosa nítida (`smoothstep` en el borde del radio) que delimita el alcance del ataque.
  - **Intensificación Cromática Viva**: La hierba absorbe hasta un 95% del color elemental (Pyra, Crio, Fulgor, etc.) con emisión emisiva de $0.65$, destacando intensamente el área mágica en el bosque.
  - **Texto de Hechizo 2D Nítido (CanvasLayer Nativo)**: Reemplazado el `Label3D` del viewport por un `Label` 2D en `MagicHUDLayer` (Layer 95) que proyecta la posición 3D del anillo a coordenadas de pantalla mediante `Camera3D.unproject_position()`. Permanece 100% nítido, de tamaño constante y perfectamente legible en cualquier factor de pixelado (1x a 8x).
  - **Suite de Pruebas**: `204/204` tests unitarios pasando al 100% en verde (`.\test.cmd`).
- `41-volumetric-3d-spell-burst-ffcc` (**Completado**): **Detonación Mágica Volumétrica 3D Estilo FFCC (Opción C)**:
  - **Sprite Billboard Vertical**: Se abandonó la calcomanía horizontal en el suelo. El sprite de detonación (`Effect_Explosion2`) ahora se erige verticalmente mirando a la cámara (`billboard = BILLBOARD_ENABLED`).
  - **Chispas Radiales 3D (`CPUParticles3D`)**: Sistema de partículas tridimensionales que expulsa chispas volumétricas en domo semiesférico afectadas por gravedad física.
  - **Tinte Cromático Elemental Coherente**: Toda la composición se tiñe reactivamente con el color exacto del hechizo (Pyra, Crio, Fulgor, Céfiro, Vita, Gravitas o Lumen).
  - **Suite de Pruebas**: `206/206` tests unitarios pasando al 100% en verde (`.\test.cmd`).
- `42-anime-impact-frame-and-burst-polish` (**Completado**): **Impact Frame de Anime, Pulido de Explosión Contenida, Micro-Shake y Onda de Choque en Césped**:
  - **Retiro del Halo/Pilar de Luz**: Se eliminó `SpellBurstPillar` y sus cilindros de luz aditivos en favor de una estética más limpia, nítida y fiel a sprites clásicos.
  - **Escala Contenida Progresiva**: Calibración contenida y elegante en Stack 1x (`pixel_size = 0.009`, altura central $0.55\text{m}$, 14 chispas) que escala dinámicamente según el Spell Stack (Stack 2x: $0.80\text{m}$ / 24 chispas; Stack 3x+: $1.15\text{m}$ / 44 chispas).
  - **Impact Frame de Anime con Micro-Hitstop**: Al detonar con Stack máximo (3x+), se dispara un flash de alto contraste en `CanvasLayer` (fondo negro con ráfaga radial blanca) durante 2 frames ($\approx 0.045\text{s}$) acompañado de una micro-congelación cinemática ($\approx 0.05\text{s}$).
  - **Micro-Screen Shake Sutil**: Vibración casi imperceptible en la cámara durante las detonaciones máximas (amplitud $0.08\text{m}$, decaimiento en $0.15\text{s}$) para transmitir impacto físico sin desorientar.
  - **Onda de Choque Radial en Césped (`grass_billboard.gdshader`)**: Uniformes `u_shockwave_pos`, `u_shockwave_radius` y `u_shockwave_strength` con desplazamiento centrífugo ($XZ +0.60$, $Y -0.40$) que aparta y sacude físicamente las briznas de hierba al propagarse el vórtice de la explosión (radio hasta $6.0\text{m}$ en $0.35\text{s}$).
  - **Suite de Pruebas**: `208/208` tests unitarios pasando al 100% en verde (`.\test.cmd`).
- `43-sword-slash-trail-and-spin-vfx` (**Completado**): **Estelas de Espada Stylized (Slash Trail), Torbellino 360° (Spin Attack) y Curva de Latigazo Elástico**:
  - **Curvas Matemáticas Puras (`CombatMotionCurves`)**: Cálculo determinista sin acoplamiento a nodos de latigazo elástico (`calculate_whip_curve` con anticipación negativa a $-0.25$, snap explosivo rebasando a $1.10$ y amortiguación inercial a $1.00$) y curva de opacidad (`calculate_slash_alpha`).
  - **Malla Procedural de Arco Curvo (`SlashArcMesh`)**: Generación de cinta ribbon curva con `ArrayMesh`, material aditivo no iluminado (`BLEND_MODE_ADD` + `SHADING_MODE_UNSHADED` + `CULL_DISABLED`) y gradiente suave de cabeza a cola. Se orienta dinámicamente como corte horizontal en `ATTACK_1`, corte diagonal invertido en `ATTACK_2` y tajo vertical descendente en `ATTACK_3` / `JUMP_ATTACK`.
  - **Disco Torbellino 360° (`SpinAttackDiscMesh`)**: Malla circular de remolino de $1.8\text{m}$ de radio con modulación de aspas luminosas para el ataque giratorio cargado estilo Link / Kirby en `CHARGE_ATTACK`.
  - **Feedback Dinámico en Modelo Kenney (Cubito)**: Sustitución de la interpolación lineal por el latigazo elástico en torso y espada, eliminando por completo la sensación tosca de ataque sin depender de animaciones horneadas del GLTF.
  - **Suite de Pruebas**: `213/213` tests unitarios pasando al 100% en verde (`.\test.cmd`).
- `44-animation-showroom-and-model-tester` (**Completado**): **Showroom de Animaciones, Cámara Orbital 360°, Selector de 6 Modelos Humanoides y Filtro de Escenas en Boot**:
  - **Filtro de Escenas en Arranque (`BootSelector`)**: Reducción de la interfaz a solo 3 opciones directas accesibles mediante teclado ([1], [2], [3]), mando y ratón: Mazmorra Tutorial [1], Bosque [2] y Showroom [3].
  - **Cámara Orbital de Inspección Libre (`OrbitInspectionCameraCore`)**: Control esférico libre con arrastre de ratón (clic derecho/izquierdo) y stick analógico derecho para rotar 360°, junto con zoom continuo de $1.2\text{m}$ a $8.0\text{m}$ mediante rueda del ratón y gatillos [L2 / R2].
  - **Personaje Anclado en el Centro**: `GodotPlayerController` con `lock_horizontal_movement = true`, permitiendo ejecutar combos [A], ataque giratorio cargado [A], salto [B] y canalización [Y] en el origen focal $(0, 0, 0)$.
  - **Catálogo de 6 Modelos Humanoides Conmutables en Vivo**: Selector dinámico con [TAB] que intercambia instantáneamente entre Cubito Kenney, Annia (Mixamo), Caballero KayKit, Esqueleto Guerrero, Esqueleto Minion y Orco Kenney, normalizando escalas y adaptando equipamiento.
  - **Controles de Tiempo (Slow-Mo y Pausa)**: HUD con botones y atajos para pausar en un frame específico ([SPACE]) y activar cámara lenta a $0.25\text{x}$.
  - **Suite de Pruebas**: `221/221` tests unitarios pasando al 100% en verde (`.\test.cmd`).
- `45-combat-animation-sync-and-spin-polish` (**Completado**): **Sincronización de Animaciones de Combate, Giro 360° Fluido a 60 Hz y Corrección de Suelo en Showroom**:
  - **Actualización Continua a 60 Hz en Combate (`CharacterVisualCore`)**: Desacoplamiento de la cuantización de 15 FPS para estados de ataque (`ATTACK_1`, `ATTACK_2`, `ATTACK_3`, `CHARGE_ATTACK`, `JUMP_ATTACK`), eliminando los saltos discretos de 180° en el giro y permitiendo barridos fluidos, mientras se preserva estrictamente el estilo retro NDS a 15 FPS en locomoción (`RUN`, `IDLE`, `JUMP_FALL`).
  - **Articulación Procedural de Brazo y Espada (`GodotCharacterVisualAdapter`)**: Detección y cacheo de `arm-right` y `arm-left` en modelos Kenney y KayKit; detención de `AnimationPlayer` durante ataques para evitar que el clip `idle` sobrescriba las poses de combate; sincronización cinemática amplia de brazo, espada y torso siguiendo la curva de latigazo elástico (`CombatMotionCurves`).
  - **Disco Torbellino 360° Pulido (`SpinAttackDiscMesh`)**: Malla multicapa concéntrica de 36 segmentos y 4 anillos de vértices (centro transparente, vórtice de viento suave, filo cortante luminoso blanco/cian al 95% de opacidad y caída exterior nítida a $1.85\text{m}$), emulando fielmente el ataque giratorio de Link / Kirby con rotación suave y desvanecimiento dinámico.
  - **Alineación Geométrica de Suelo en Showroom (`AnimationShowroomLevel`)**: Sustitución de la colisión rectangular desfasada por un `CylinderShape3D` concéntrico de $6.0\text{m}$ de radio y $0.4\text{m}$ de altura alineado exactamente con la superficie visual superior en $Y = 0.0$, garantizando que los pies del personaje y la sombra descansen de forma perfecta sobre el césped sin hundirse.
  - **Suite de Pruebas**: `226/226` tests unitarios y de integración pasando al 100% en verde (`.\test.cmd`).
- `46-combat-cadence-and-psx-weapon` (**Completado**): **Cadencia de Combate Estilo Zelda / FFCC y Arma PSX Executioner**:
  - **Calibración Rítmica a 60 Hz (`MeleeCombatConfig`)**: Reajuste de tiempos emulando la inercia y legibilidad de Zelda / FFCC: Golpe 1 a 26 frames (~0.43s), Golpe 2 a 28 frames (~0.46s), Finisher Golpe 3 a 38 frames (~0.63s) y Ataque Cargado 360° a 36 frames (~0.60s). Ventana de combo estricta a partir del frame activo (frame 16 en golpe 1 y frame 17 en golpe 2) eliminando el machaque descontrolado de botones.
  - **Sincronización Cinemática (`GodotCharacterVisualAdapter`)**: Normalización dinámica de las curvas de latigazo elástico y alphas de corte a la duración extendida de cada golpe con `_get_attack_duration_sec`.
  - **Integración de Arma PSX Executioner**: Sustitución de la espada procedural básica por el modelo 3D retro de PSX `res://assets/models/weapon/Executioner/1C.WEP.gltf` (*Executioner* de Vagrant Story) escalado y orientado con empuñadura ergonómica en `RightHandSocket`, manteniendo su textura original pixel art con `filter_nearest`.
  - **Eliminación del Escudo**: Retiro del escudo en la mano izquierda en todos los modelos (Kenney, KayKit, Annia, etc.) para un estilo ágil de espadachín de acción.
  - **Suite de Pruebas**: `230/230` tests unitarios pasando al 100% en verde (`.\test.cmd`).
- `47-combat-polish-and-aerial-slam` (**Completado**): **Pulido de Combate, Transiciones Suaves, Líneas Cinéticas y Ataque Aéreo en Picada**:
  - **Revés Horizontal Limpio en Golpe 2 (`ATTACK_2`)**: Trayectoria limpia de izquierda a derecha a la altura del pecho con rotación de torso de $+0.40$ a $-0.45$ rad y reorientación de `SlashArcMesh`, eliminando cualquier sensación de inversión o rotación forzada.
  - **Amortiguación Inercial hacia IDLE (`Ease-Out Recovery`)**: Transición suavizada de 5 frames (~0.083s) en `CharacterVisualCore` y `GodotCharacterVisualAdapter` con interpolación cuadrática que frena con peso natural antes de entrar en reposo neutro, eliminando chasquidos de 1 frame.
  - **Límite Físico de Suelo en Golpe 3 y Onda de Choque**: Acotamiento estricto de rotación descendente ($X \le 0.38$ rad) que impide a la punta de la espada *Executioner* descender por debajo de $Y = 0.02\text{m}$, con anillo expansivo de impacto contra el suelo (`GroundImpactShockwaveMesh`).
  - **Ataque Aéreo en Picada (`Plunging Slam`)**: Rediseño de dos fases en `MeleeCombatCore` y `GodotPlayerController`: picada frontal en caída libre (impulso vertical $-8.78\text{ m/s}$ y avance $+3.22\text{ m/s}$) y recuperación con impacto sísmico de 8 frames al contactar el suelo.
  - **Suite de Pruebas**: `235/235` tests unitarios pasando al 100% en verde (`.\test.cmd`).
- `48-combat-balance-aerial-hangtime-and-sparks` (**Completado**): **Rebalanceo de Impulsos de Combo, Ataque Aéreo con Hangtime de 5 Frames, Retiro de SpeedLines y Chispas Retro con Screen Shake**:
  - **Progresión Equilibrada de Pasos Frontales**: Rebalanceo en `MeleeCombatConfig` con progresión proporcional: Golpe 1 sin paso frontal ($0\text{ fx32}$), Golpe 2 con avance moderado ($450\text{ fx32} \approx 0.11\text{m}$), Finisher Golpe 3 con avance controlado y distribuido en 12 frames ($950\text{ fx32} \approx 0.23\text{m}$, sustituyendo los $1800\text{ fx32}$ previos), eliminando desajustes de distancia.
  - **Ataque Aéreo con Hangtime de 5 Frames**: Suspensión gravitatoria y de velocidad ($0.083\text{s}$) en `MeleeCombatCore` y `GodotPlayerController` sosteniendo la espada en alto en pose de anticipación antes de descender en una parábola suave ($330\text{ fx32} \approx 4.83\text{ m/s}$ vertical y $170\text{ fx32} \approx 2.49\text{ m/s}$ frontal) con impacto sísmico al tocar tierra.
  - **Retiro Total de SpeedLines**: Remoción absoluta de `SpeedLinesMesh` en adaptadores y suites de prueba.
  - **Chispas Retro Direccionales (`CPUParticles3D`)**: Ráfaga angular con material aditivo y tinte dorado/amarillo proyectada en la tangente del tajo durante ataques cuerpo a cuerpo y estallando verticalmente al aterrizar el ataque aéreo.
  - **Micro-Sacudida de Impacto (Screen Shake)**: Desplazamiento reactivo de cámara a nivel de offset de lente (`Camera3D.h_offset` y `v_offset` por $\pm 0.035$) durante 1-2 frames ($0.05\text{s}$) al chocar contra el suelo en el Finisher y en el aterrizaje del ataque aéreo sin perturbar el anclaje de la cámara.
  - **Suite de Pruebas**: `239/239` tests unitarios pasando al 100% en verde (`.\test.cmd`).
- `49-surface-impact-reactions-grass-and-metal` (**Completado**): **Reacciones de Impacto por Superficie: Chispas Metálicas Exclusivas vs Efectos de Pasto Distintivos (Combo vs Giratorio)**:
  - **Aire Limpio (RF-01)**: Retiro de chispas y partículas al cortar en el aire; los tajos en vacío solo proyectan la estela translúcida blanca (`SlashArcMesh` y `SpinDiscMesh`), manteniendo la acción legible.
  - **Chispas Exclusivas en Metal (RF-02)**: Propagación de `surface_material` desde `CombatTargetCore` hacia `CombatFeedbackPort` y `GodotCombatArenaAdapter` (`ArenaMetalSparks`) / `GodotCharacterVisualAdapter` (`RetroSparksParticles`), emitiendo chispas únicamente cuando la espada golpea objetivos o props de metal.
  - **Efectos de Pasto Diferenciados (RF-03, RF-04, RF-05)**:
    - *Golpes 1 y 2*: Ráfaga de briznas verdes alargadas (`GrassBladesParticles`) disparadas tangencialmente según la dirección del tajo.
    - *Finisher (Golpe 3)*: Impacto descendente contra el césped que levanta polvo marrón y motas de tierra (`GrassTurfParticles`) junto con el anillo expansivo de suelo y screen shake.
    - *Ataque Giratorio 360° (Spin Attack)*: Vórtice circular expansivo de hojas y viento verde (`GrassSwirlParticles`) en anillo de $1.35\text{m}$ de radio.
  - **Detección Agnóstica de Superficie (RF-06)**: Evaluación dinámica del terreno mediante el raycast de suelo (`detect_ground_surface_type()`), garantizando paridad 1:1 en el Bosque, Showroom y Mazmorras.
  - **Suite de Pruebas**: `244/244` tests unitarios pasando al 100% en verde (`.\test.cmd`).
- [x] `50-fluid-jump-attack-arc-and-flat-ground-impacts` (**Completado**): **Arco Fluido de Salto con Inercia Preservada y Desacoplamiento Plano de Impactos en Suelo**:
  - **Inercia Horizontal Preservada (RF-01 / RF-02)**: Eliminación del frenazo en seco al atacar en el aire; en `GodotPlayerController`, el impulso de avance horizontal ($X/Z$) de la carrera y el salto se conserva de principio a fin, permitiendo al personaje dibujar su parábola natural completa mientras lanza el corte y desciende en picada suave.
  - **Desacoplamiento Angular de Impactos en Suelo (RF-03 / RF-04)**: `GroundImpactShockwaveMesh` y `GrassTurfParticles` desacoplados de `_character_root` y anclados directamente en `_visual_pivot`, garantizando que la onda de choque y las partículas de tierra se proyecten estrictamente paralelas y horizontales al plano del suelo ($X = 0, Z = 0$ a $Y = 0.02\text{m}$), eliminando cualquier inclinación heredada del torso.
  - **Suite de Pruebas**: `247/247` tests unitarios pasando al 100% en verde (`.\test.cmd`).
- [x] `51-aerial-attack-slash-arc-realignment` (**Completado**): **Realineación Sagital del After Image en Ataque Aéreo**:
  - **Orientación Sagital Vertical (RF-01)**: Malla de estela `_slash_arc_mesh` reorientada con rotación sagital en $Z = 90^\circ$ ($X=0$), colocándola perfectamente perpendicular y alineada con la trayectoria del corte vertical en picada.
  - **Desplazamiento Frontal y Envolvente (RF-02)**: Posicionada al frente del personaje en $(0.0, 0.65, 0.45)$ con escala $(1.15, 1.0, 1.30)$, cubriendo limpiamente el recorrido de la espada sin incrustarse en el torso.
  - **Ocultamiento en Hangtime y Fade Progresivo (RF-03)**: Totalmente invisible durante la anticipación flotante en el aire ($t_j < 0.18$), desplegándose únicamente con curva suave durante el descenso activo y desvaneciéndose antes de tocar el suelo.
  - **Suite de Pruebas**: `249/249` tests unitarios pasando al 100% en verde (`.\test.cmd`).
- [x] `52-finisher-attack-3-vertical-chop-alignment` (**Completado**): **Alineación Sagital y Corrección de Ángulo del 3er Golpe (Finisher Vertical)**:
  - **Tajo Vertical Sagital Puro (RF-01)**: Brazo derecho (`_right_arm_node`) articulado desde la vertical superior hacia el centro sagital del pecho, eliminando torsiones laterales.
  - **Compensación Angular en Z (RF-02)**: `_sword_pivot` rota en $Z$ hasta $+0.75\text{ rad}$ ($+43^\circ$) para contrarrestar el roll de $-45^\circ$ del socket de la mano de Kenney y la orientación del modelo Executioner, logrando una hoja que desciende estrictamente vertical hacia el frente, alineada con la estela blanca `_slash_arc_mesh`.
  - **Postura Atlética de Brazo Izquierdo y Torso (RF-03)**: Brazo izquierdo desacoplado en pose atlética de equilibrio y guardia a una mano (retrasado y flexionado), eliminando el espejo artificial a dos manos, y pitch de `_character_root` moderado ($\le 0.10\text{ rad}$) para que la planta de los pies permanezca firmemente en el suelo.
  - **Suite de Pruebas**: `253/253` tests unitarios pasando al 100% en verde (`.\test.cmd`).
- [x] `53-finisher-vertical-arc-and-wrist-inversion-fix` (**Completado**): **Corrección de Inversión de Espada y Orientación del After-Image en Golpes Verticales**:
  - **Orientación Sagital Descendente de Estela (RF-01)**: `_slash_arc_mesh` reorientada con rotación en $Z = -90^\circ$ en `STATE_ATTACK_3` y `STATE_JUMP_ATTACK`. Esto posiciona la cola en el cielo ($Y = +0.94\text{m}$, inicio) y la cabeza de máximo impacto hacia el suelo ($Y = -0.94\text{m}$, final), corrigiendo la inversión que dibujaba el arco de abajo hacia arriba.
  - **Eliminación de Inversión en Muñeca (RF-02)**: Calibrado el rango de pitch de `_right_arm_node.rotation.x` en $[-1.35, 0.22]$ y de `_sword_pivot.rotation.x` en $[-0.05, 0.25]$. Al erradicar los $-200^\circ$ acumulados previos, la espada apunta al cielo en la anticipación ($Y > 0.85$, $Z \ge 0.10$) y remata de forma natural al suelo ($Y < 0.0$, $Z \approx 0.90$) sin jamás invertirse hacia atrás por detrás del hombro ni atravesar el cuerpo.
  - **Suite de Pruebas**: `254/254` tests unitarios pasando al 100% en verde (`.\test.cmd`).
- [x] `54-grass-impact-wind-gust-effects` (**Completado**): **Ráfagas de Viento e Impacto en Pasto para Ataques Físicos**:
  - **Anillo Translúcido de Ráfaga de Viento (`WindGustRingMesh`)**: Malla horizontal expansiva a nivel de suelo ($Y = 0.02\text{m}$) con material aditivo translúcido (`blend_mode = BLEND_MODE_ADD`, alpha con fade suave), acompañada de bocanadas de viento (`CPUParticles3D`) que se propagan radialmente en el punto de contacto.
  - **Aplastamiento Físico Dinámico en Shader de Pasto (`grass_billboard.gdshader`)**: Emisión de la señal `ground_impact_wind_triggered` desde `GodotCharacterVisualAdapter` recibida por `ForestLevel` para activar `trigger_melee_impact_wind()`, modulando las uniformes `u_shockwave_pos`, `u_shockwave_radius` y `u_shockwave_strength` para apartar y doblar físicamente las briznas 3D.
  - **Calibración Diferenciada por Categoría de Ataque**:
    - *Finisher (Golpe 3)*: Radio $2.2\text{m}$, fuerza $0.85$, duración $0.28\text{s}$.
    - *Ataque Aéreo (Plunging Slam)*: Radio $2.5\text{m}$, fuerza $0.95$, duración $0.30\text{s}$.
    - *Ataque Giratorio 360° (Spin Attack)*: Vórtice centrífugo de radio $3.0\text{m}$, fuerza $0.80$, duración $0.32\text{s}$.
    - *Combos 1 y 2*: Micro-ráfagas sutiles de radio $1.2\text{m}$, fuerza $0.45$, duración $0.18\text{s}$.
  - **Detección Condicional de Césped**: Activación exclusiva cuando `detect_ground_surface_type() == "grass"`, manteniendo limpio el combate en el aire y sobre piedra/madera.
  - **Suite de Pruebas**: `260/260` tests unitarios pasando al 100% en verde (`.\test.cmd`).
- [x] `55-charge-indicator-hitbox-guard` (**Completado**): **Condicionamiento del Anillo de Carga a Debug Hitbox**:
  - **Protección de Indicador Debug en Carga (RF-01 / RF-02)**: En `GodotCharacterVisualAdapter`, el renderizado del cilindro morado/violeta `_slash_effect_mesh` en `STATE_CHARGING` se condicionó a `show_hitbox` (`_config.show_debug_hitbox`), unificándolo con la política de visualización del resto de ataques.
  - **Cero Artefactos en Gameplay Normal**: Con `show_debug_hitbox = false` (por defecto en juego), no se renderiza ningún anillo morado en el suelo durante la preparación del ataque giratorio cargado.
  - **Suite de Pruebas**: `262/262` tests unitarios pasando al 100% en verde (`.\test.cmd`).
- [x] `56-character-occlusion-silhouette-overlay` (**Completado / Desactivado por defecto**): **Shader y Pase de Oclusión / Silueta X-Ray del Personaje**:
  - **Estado Inactivo por Defecto (RF-00)**: Desactivado globalmente (`silhouette_enabled = false`) en `CharacterVisualConfig`, `GodotPlayerController` y `occlusion_silhouette.gdshader`, garantizando cero artefactos, cero solapamientos y costo computacional nulo en todas las escenas y gameplay.
  - **Filtro de Altura Local contra Vegetación Baja (RN-01)**: En `res://assets/shaders/occlusion_silhouette.gdshader`, cálculo de elevación vertical respecto a los pies del personaje (`v_world_y - character_root_y < min_silhouette_height`), con umbral configurable de `0.35m`.
  - **Estética de Silueta Blanca Sólida sin Auto-Oclusión Interna (RN-02)**: Silueta plana unicolor blanco puro (`Color(1.0, 1.0, 1.0, 1.0)`) con `render_mode unshaded, depth_test_disabled, cull_back` y `occlusion_bias = 0.85m`.
  - **Cobertura Integral en Cuerpo y Arma (RN-03)**: Integración encadenada (`next_pass`) en los materiales de superficie del personaje y en las mallas de armas (`ExecutionerPSXWeapon` y procedurales), preservada automáticamente al alternar entre modelos (`switch_model`).
  - **Arquitectura Editor-First (RN-04)**: Parámetros reactivos expuestos con `@export_group("Occlusion Silhouette")` en `GodotPlayerController` (`silhouette_enabled = false`, `silhouette_color`, `silhouette_occlusion_bias`, `silhouette_min_height`) y setters en `GodotCharacterVisualAdapter`.
  - **Suite de Pruebas**: `269/269` tests unitarios pasando al 100% en verde (`.\test.cmd`).
- [x] `57-inicio-cyclops-prototyping-level` (**Completado**): **Nivel de Prototipado 'Inicio' con Cyclops Level Builder**:
  - **Integración de Plugin Cyclops (v1.5.3)**: Instalado en `game/addons/cyclops_level_builder/` y activado en `game/project.godot` para modelado rápido en bloques (greyboxing/whiteboxing).
  - **Nivel Modular 2x2 (`res://levels/inicio/inicio_level.tscn`)**: Lienzo base de 4 cuadrantes modulares (`Block_NW`, `Block_NE`, `Block_SW`, `Block_SE`) que forman un área total de $20\text{m} \times 20\text{m}$ con colisión física activa (`collision_type = 0` / StaticBody3D) generados con `ConvexVolume` y `CyclopsBlock`.
  - **Integración del Jugador y Cámara NDS**: `GodotPlayerController` con locomoción 8D, salto, combate melee, sombra blob y cámara isométrica (`FollowCameraCore`) con seguimiento suave.
  - **Acceso en BootSelector**: Añadida la opción `[4] Nivel Inicio` con navegación completa mediante teclado (`[4]`/flechas/Enter) y gamepad (`D-Pad`/`(A)`), y retorno con `[ESC]`.
  - **Suite de Pruebas**: `275/275` tests unitarios pasando al 100% en verde (`.\test.cmd`).
- [x] `58-durazno-walking-animation` (**Completado**): **Animación de Caminar de Durazno y Soporte de Locomoción**:
  - **Extracción e Inyección Mixamo (RN-01)**: Extracción en caliente del clip Mixamo desde `res://assets/models/characters/durazno/Durazno_Walking.fbx` en `_load_external_animations_if_present()`, configurando `loop_mode = Animation.LOOP_LINEAR` y registrándolo en el `AnimationPlayer` de Durazno como `"Durazno_Walking"` y alias `"Walk"`.
  - **Semántica Canónica STATE_WALK (RN-02)**: Definición de `const STATE_WALK: String = "WALK"` en `CharacterVisualConfig`, con resolución compartida de candidatos de marcha para `STATE_WALK` y `STATE_RUN` sin romper retrocompatibilidad.
  - **Fidelidad NDS a 15 FPS Stepped (RN-03)**: Reproducción gobernada por `CharacterVisualCore` a 15 FPS discretos con sincronización de físicas a 60 Hz y proyección de sombra circular `BlobShadow`.
  - **Inspección en Showroom (RN-04)**: Incorporación del botón interactivo `🚶 Caminar en el sitio [W]` y atajo `[W]` en `AnimationShowroomLevel`, con soporte de simulación de caminata continua en el centro y respuesta reactiva a la cruceta/stick en 8 direcciones.
  - **Soporte Jugable en Niveles (RN-05)**: Incorporación de `@export_file("*.glb", "*.fbx") var character_model_path` y método seguro `switch_model` en `GodotPlayerController` para alternar a Durazno en escenas de nivel libre (`forest_level.tscn` / `inicio_level.tscn`).
  - **Calibración de Cadencia y Sincronización Armónica de Rebote**: Modulación de velocidad de reproducción (`walk_animation_speed: 0.82`) con `@export_range(0.4, 1.8)` en `GodotPlayerController` y sincronización armónica del rebote vertical $Y$ directamente acoplado a la fase de pisada del clip Mixamo.
  - **Suite de Pruebas**: `282/282` tests unitarios pasando al 100% en verde (`.\test.cmd`).
- [x] `59-editor-friendly-animation-showroom` (**Completado**): **Showroom de Animaciones 100% Editable en Editor (Editor-First & Designer-Friendly)**:
  - **Jerarquía Declarativa .tscn (RN-01)**: Re-autoría de `animation_showroom_level.tscn` serializando explícitamente `WorldEnvironment`, `DirectionalLight3D` (`ShowroomSun`), `MeshInstance3D` (`ShowroomPlatform`), `StaticBody3D` (`PlatformStaticBody`), `ShowroomPlayer` (`GodotPlayerController`), `Camera3D` (`ShowroomOrbitCamera`) y `ShowroomHUD` (`CanvasLayer`), erradicando la pantalla negra en tiempo de diseño.
  - **Soporte @tool y Live Preview (RN-02)**: `AnimationShowroomLevel` opera en modo `@tool`, renderizando la plataforma, el sol y el avatar de Durazno en el viewport 3D de Godot, con guardas `if Engine.is_editor_hint(): return` para aislar las físicas y eventos de entrada al tiempo de ejecución.
  - **Parámetros en Inspector (RN-03)**: Exposición de `@export_group("Platform")` (`platform_radius`, `platform_height`, `platform_color`), `@export_group("Lighting & Environment")` (`sun_energy`, `sun_color`, `ambient_energy`) y `@export_group("Player Model")` (`default_model_index`) con setters reactivos en tiempo real.
  - **Paridad Runtime 1:1 (RN-04)**: Conservación íntegra de rotación 360°, zoom, pausa, cámara lenta, caminar en el sitio `[W]` y ciclo de modelos `[TAB]`.
  - **Suite de Pruebas**: `284/284` tests unitarios pasando al 100% en verde (`.\test.cmd`).
- [x] `60-fix-showroom-duplicate-character-cubito` (**Completado**): **Eliminación del Cubito Duplicado en el Showroom de Animaciones**:
  - **Idempotencia de Setup (RN-01)**: `GodotPlayerController._build_character_nodes()` reutiliza el `VisualPivot` y `CollisionShape3D` existentes sin duplicar nodos hijos al invocar `setup()` múltiples veces.
  - **Propagación Temprana de Modelo (RN-02)**: `GodotPlayerController.setup()` respeta `character_model_path` configurado en el Inspector asignándolo directamente a `_visual_config.model_resource_path`, evitando la creación transitoria del rig de Kenney.
  - **Guarda en Showroom (RN-03)**: `AnimationShowroomLevel._setup_player()` omite la re-ejecución de `setup()` cuando `_player.get_locomotion_core() != null`, previniendo la duplicación del árbol visual.
  - **Suite de Pruebas**: `285/285` tests unitarios pasando al 100% en verde (`.\test.cmd`).
- [x] `61-durazno-idle-and-combat-animation-isolation` (**Completado**): **Aislamiento Estricto de Caminata e Integración de Idle para Durazno**:
  - **Aislamiento de Marcha (RN-01)**: Erradicación del fallback `return list[0]` en `_resolve_clip_name()`, blindando a estados de combate, carga de ataque y magia para que jamás resuelvan clips de marcha (`Durazno_Walking`/`Walk`).
  - **Integración de Breathing Idle (RN-02)**: Incorporación de `Durazno_Breathing_Idle.fbx` en `CharacterVisualConfig` e inyección de `"Durazno_Idle"` e `"Idle"` en `AnimationPlayer` con `LOOP_LINEAR`, purgando identificadores genéricos `mixamo_com`.
  - **Paridad de Postura Base (RN-03)**: Durazno mantiene la postura de reposo natural (`Idle`) durante la carga de giro y magia, ejecutando las rotaciones procedurales de espada, auras y VFX idénticamente al comportamiento del Cubo.
  - **Suite de Pruebas**: `286/286` tests unitarios pasando al 100% en verde (`.\test.cmd`).
- [x] `62-durazno-complete-animation-system` (**Completado**): **Sistema Integral de Animaciones de Durazno (Salto Calibrado, Caminata, Carrera y Blindaje)**:
  - **Animación y Físicas de Salto Calibradas (RN-01)**: Recorte preciso del clip `Jumping.fbx` (`0.48s` a `1.08s`, duración `0.60s`) eliminando la anticipación estática del suelo; calibración armónica de impulso vertical (`jump_velocity = 5.2 m/s`, `gravity = 18.0 m/s^2`), logrando un ápice de física a $t=0.288\text{s}$ perfectamente sincronizado con el ápice esquelético a $t=0.286\text{s}$, altura Chibi natural de $0.75\text{m}$ y duración en aire de $0.58\text{s}$.
  - **Diferenciación de Caminata vs Carrera (RN-02)**: Separación nítida en `CharacterVisualCore` y `CharacterVisualConfig` entre `STATE_WALK` (0.1 m/s a 3.5 m/s, velocidad 0.85x) y `STATE_RUN` (> 3.5 m/s, acelerado a 1.25x en Durazno para zancadas dinámicas vivaces).
  - **Corrección de Modelo en Bosque y Limpieza Inmediata (RN-03)**: Corrección de `forest_level.gd` (líneas 52 y 176) sustituyendo el puntero estático `durazno_lowpoly_nohair.glb` (sin animaciones) por `Durazno_Walking.fbx`. En `GodotCharacterVisualAdapter.switch_model()`, sustitución de `queue_free()` por `.free()` inmediato y purga de hijos de `VisualPivot`, erradicando nodos duplicados o congelados.
  - **Desacoplamiento de Controles en Showroom (RN-04)**: Reasignación de Pausa a la tecla `[P]` (dejando `[SPACE]` exclusivamente para Salto físico estándar) y habilitación de movimiento horizontal libre por defecto (`lock_horizontal_movement = false`) para desplazamiento dinámico inmediato.
  - **Suite de Pruebas Exhaustiva (RN-05)**: Validación de 292 pruebas unitarias automatizadas (`292/292` tests pasando al 100% en verde con `.\test.cmd`), incluyendo ciclo de vida completo de animaciones, límites de salto y verificación de deformación esquelética.
- [x] `63-animation-transitions-and-landing` (**Completado**): **Transiciones Suaves de Animación, Amortiguación de Aterrizaje y Corte Aéreo Fluido**:
  - **Cross-Fade Universal 60 Hz (RN-01)**: Aplicación de `custom_blend` en `AnimationPlayer.play(clip_name, blend_time)` con `animation_blend_time = 0.10s` (6 frames a 60 Hz), eliminando el corte seco y las poses neutras instantáneas entre Reposo, Caminar, Correr y Salto.
  - **Micro-Amortiguación de Aterrizaje (Landing Squash) (RN-02)**: Detección en `GodotPlayerController` del contacto físico con el suelo tras una caída vertical, disparando un squash procedural elástico en `_model_instance.position.y` (`-0.04m` proporcional a la velocidad de caída) que se recupera exponencialmente en ~0.08s sin interferir con la colisión física.
  - **Continuidad de Ataque Aéreo (Jump Attack) (RN-03)**: Erradicación del destructivo `_anim_player.stop()` en `STATE_JUMP_ATTACK` para Durazno, manteniendo la pose activa de salto durante el barrido de espada y reanudando la caída suavemente sin reinicios bruscos.
  - **Arquitectura Editor-First (RN-04)**: Parámetros expuestos como `@export_range` en el Inspector de `GodotPlayerController`, `AnimationShowroomLevel` y `ForestLevel` (`animation_blend_time`, `landing_squash_depth`, `landing_recovery_speed`).
  - **Suite de Pruebas Exhaustiva (RN-05)**: Validación de 296 pruebas unitarias automatizadas (`296/296` tests pasando al 100% en verde con `.\test.cmd`), incluyendo `test_durazno_transitions_and_landing.gd`.
- [x] `64-camera-presets-and-unification` (**Completado**): **Sistema Universal de Presets de Cámara y Unificación de Escenas**:
  - **Arquitectura Limpia y Configuración Serializable (RN-01)**: Creación de `FollowCameraConfig` (`src/core/camera/follow_camera_config.gd`) que encapsula FOV, ángulos Yaw/Pitch, distancia, look_offset, inercia orgánica (amortiguación XZ e Y) y elevación dinámica por altura del personaje (`height_lift_ratio`).
  - **Catálogo Canónico de Tipos de Cámara (RN-02)**: Definición de tipos de cámara agnósticos a las escenas (`DEFAULT`, `PANORAMIC`, `ACTION`, `CUSTOM`) con la configuración isométrica NDS como estándar universal por defecto (FOV 32°, Yaw -35°, Pitch 45°, Dist 9.8m, lift 0.55).
  - **Adaptador Reutilizable Universal (RN-03)**: Creación de `GodotFollowCameraAdapter` (`src/adapters/camera/godot_follow_camera_adapter.gd`) en modo `@tool`, encapsulando `Camera3D` con proyección perspectiva garantizada, getters, `@export` de selección de presets y parámetros tuning para el Inspector, y métodos universales `step(delta)` y `snap_to_target()`.
  - **Unificación 1:1 entre Escenas Jugables (RN-04)**: Erradicación del offset hardcodeado de `forest_level.gd` y del seguimiento duplicado en `inicio_level.gd`, integrando el adaptador universal en todas las escenas (`main.tscn`, `forest_level.tscn`, `inicio_level.tscn`) con preset `DEFAULT` por defecto y selector en Inspector.
  - **Menú START Modal y HUDs (RN-05)**: Incorporación de la opción ciclable "Tipo de Cámara" en la pestaña `[Opciones]` de `StartMenuCore` y en la tabla clásica de configuración, permitiendo al jugador alternar entre presets en caliente con transición inercial continua.
  - **Suite de Pruebas Exhaustiva**: Validación de 308 pruebas unitarias automatizadas (`308/308` tests pasando al 100% en verde con `.\test.cmd`), incluyendo `test_follow_camera_config.gd` y `test_follow_camera_adapter.gd`.
- [x] `65-dpad-camera-preset-shortcuts` (**Completado**): **Atajos de Control D-Pad para Presets de Cámara y Desacoplamiento de Movimiento**:
  - **Desacoplamiento de Movimiento en Gamepad (RN-01)**: En `GodotPlayerInputAdapter`, la cruceta direccional (`JOY_BUTTON_DPAD_*`) se desacopló por completo de `get_dpad_vector()`. El movimiento en mando es 100% analógico con el stick izquierdo, mientras que en teclado se mantiene `WASD` y flechas secundarias.
  - **Atajos Tácticos de Cámara en Tiempo Real (RN-02)**: Pulsar `D-Pad Derecha` (`JOY_BUTTON_DPAD_RIGHT`) o tecla `C` cicla inmediatamente al siguiente preset de cámara (`DEFAULT` → `PANORAMIC` → `ACTION` → `CUSTOM` → `DEFAULT`), mientras que `D-Pad Izquierda` (`JOY_BUTTON_DPAD_LEFT`) o tecla `Z` cicla hacia atrás, permitiendo ajustes dinámicos de encuadre en plena batalla sin pausar la acción.
  - **Preservación Estricta de Navegación en Menús (RN-03)**: Cuando el Menú START o la pantalla de configuración están abiertos, las pulsaciones del D-Pad se destinan con prioridad a navegar filas y ajustar valores numéricos sin mover al personaje ni disparar los atajos de cámara.
  - **Paridad Universal en Escenas Jugables (RN-04)**: Integración unificada del ciclo de cámara en tiempo real mediante `cycle_camera_preset(dir)` en `ForestLevel`, `InicioLevel` y `MainScene` (Tutorial).
  - **Leyendas y Prompts Adaptativos en HUDs (RN-05)**: Actualización de `InputDeviceCore` reflejando `[D-Pad ◄/►] Cámara` y `Stick L: Mover` para mandos, y `[Z/C] Cámara` para teclado.
  - **Suite de Pruebas Exhaustiva**: Cobertura de 315 pruebas unitarias automatizadas (`315/315` tests en verde con `.\test.cmd`), incluyendo `test_dpad_camera_shortcuts.gd`.
- [x] `66-central-hub-and-tutorial-extraction` (**Completado**): **HUB Central 3D, Extracción Canónica de Tutorial y Unificación Universal de Cámara**:
  - **Diagnóstico y Blindaje Universal de Zoom (RN-01)**: Auditoría que determinó la causa raíz de la disparidad de zoom entre niveles (`forest_level.tscn` tenía rezagos de `projection = 1` ortogonal con `size = 12.0`, mientras que la mazmorra usaba perspectiva con `fov = 32.0`). Se purgó la proyección ortogonal y se blindó en `GodotFollowCameraAdapter` la proyección `Camera3D.PROJECTION_PERSPECTIVE` con FOV 32°, distancia 9.8m y presets universales para todas las escenas.
  - **PlayerSessionCore y Persistencia Global (RN-02)**: Creación de `PlayerSessionCore` en `src/core/player/player_session_core.gd` gestionando el catálogo canónico de 6 modelos 3D (`Durazno`, `Clavat Knight`, `Kenney Cubito`, `Annia Mixamo`, `Esqueleto Guerrero`, `Orco Kenney`), persistiendo el avatar activo, escala de pixelado y preset de cámara entre transiciones de nivel sin pantallas de configuración.
  - **Extracción Canónica de la Mazmorra Tutorial (RN-03)**: Creación de `levels/tutorial/tutorial_level.tscn` y `tutorial_level.gd`, desacoplando la orquestación de los 5 stages modulares de `main.tscn`, integrando la técnica de pixelado retro con `SubViewportContainer` y manteniendo `src/scenes/main.gd` como envoltorio de retrocompatibilidad transparente.
  - **HUB Central 3D (Plaza del Reino) (RN-04)**: Creación de `levels/hub/hub_level.tscn` y `hub_level.gd`, un entorno 3D jugable con pedestal interactivo para ciclar avatares en tiempo real y 4 portales cardinales con carteles 3D hacia la Mazmorra Tutorial, Bosque Sagrado, Nivel Inicio y Showroom de Animaciones.
  - **Resolución de Físicas y Suelo Sólido en Hub e Inicio (Fix)**:
    - *Hub Central*: Implementación del bucle `_physics_process(delta)` en `hub_level.gd`, activación de `enable_auto_physics_step(true)` en el jugador y seguimiento de cámara con `_camera_adapter.step(delta)`. Desacoplamiento de `[Espacio]` (salto limpio) de `[E / Enter / (B)]` (interacción). Suelo de adoquines texturizado (`TEX_Ground_04.png`) con `StaticBody3D` (`BoxShape3D` 36x1x36m) y bordillos perimetrales anticaída.
    - *Corrección de Estado Inicial de Durazno*: En `GodotPlayerController._apply_model_switch()`, evaluación segura de `on_floor` en reposo inicial (`velocity.y <= 0.05 and absf(position.y) <= 0.3`), erradicando la pose congelada de salto `STATE_JUMP_FALL` al arrancar.
    - *Nivel Inicio (Cyclops)*: Adición de `RuntimeFloorCollision` (`StaticBody3D` + `BoxShape3D` 20x1x20m a $Y = -0.5\text{m}$) para evitar atravesar el lienzo greybox, e incorporación del alias `format_telemetry_line()` en `PerformanceMonitorCore` resolviendo el Script Error que pausaba la ejecución.
  - **Suite de Pruebas Exhaustiva (RN-05)**: Cobertura completa con 322 pruebas unitarias pasando al 100% en verde (`.\test.cmd`), incluyendo `test_central_hub_level.gd`, `test_player_session_core.gd`, `test_tutorial_level.gd` y `test_boot_selector.gd`.
- [x] `67-hub-boot-return-crystal-and-transition-polish` (**Completado**): **Hub como Escena Principal, Portal de Retorno de Cristal, Navegación Dinámica y Transiciones**:
  - **Arranque Directo al Hub**: `project.godot` configurado con `run/main_scene="res://levels/hub/hub_level.tscn"`, erradicando la pantalla intermedia de selección para iniciar de inmediato en la Plaza 3D.
  - **Portal de Retorno de Cristal Unificado (`ReturnCrystalPortal`)**: Creación de `src/adapters/level/return_crystal_portal.gd` con arco luminoso (`TorusMesh`), cristal flotante con oscilación senoidal y giro armónico, etiqueta billboard 3D "REGRESAR AL HUB" y detección `Area3D` con señal `return_requested`.
  - **Retorno al Hub en Todos los Mapas**:
    - *Mazmorra Tutorial*: Integrado en la entrada sur y conectado a la interacción con la Crónica Mística / Altar.
    - *Bosque Sagrado*: Ubicado en el claro sur (`Vector3(0, 0, 10)`) e integrado en la interacción del cristal central. Opción 10 del menú actualizada a "Salir al HUB".
    - *Zona Prototipo (ex-Cyclops)*: Renombrado oficial de carteles y telemetría a "ZONA PROTOTIPO" y portal en `Vector3(0, 0, 7.5)`.
    - *Showroom de Animaciones*: Portal en `Vector3(0, 0, 4.5)` y retorno directo con botón [ESC] / Return.
  - **Restauración de Transiciones de Stage (`ScreenTransitionCore`)**: Integración de `GodotScreenTransitionAdapter` en `tutorial_level.gd`, envolviendo los cambios de habitación en un fundido retro `DIAMOND_WIPE`. Transición añadida en portales del Hub hacia cada destino.
  - **Descongelamiento de Movimiento en Tutorial**: Llamada a `player.enable_auto_physics_step(true)` en `tutorial_level.gd`, asegurando locomoción inmediata y fluida para Durazno y todos los personajes sin quedarse inmovilizado.
  - **Navegación Dinámica en Selector**: `boot_selector.gd` adaptado para ciclar sobre `_nav_buttons.size()`, eliminando el límite rígido de 4 opciones.
  - **Suite de Pruebas**: 324/324 pruebas unitarias pasando al 100% en verde (`.\test.cmd`), incluyendo `test_return_crystal_portal.gd`.
- [x] `68-editor-friendly-wyvern-boss` (**Completado**): **Integración Editor-Friendly del Jefe Wyvern en Bosque Sagrado**:
  - **Componente `@tool` `GodotWyvernBoss`**: Creación de `res://src/adapters/boss/godot_wyvern_boss.gd` con estructura reactiva (`VisualPivot`, `StaticBody3D` con `CapsuleShape3D` dinámica y `Label3D` billboard con offset y color personalizables).
  - **Escena Prefabricada Reutilizable**: Creación de `res://src/scenes/bosses/wyvern_boss.tscn` lista para colocarse en cualquier escena o nivel del juego sin programar.
  - **Erradicación de Spawn Procedural en `forest_level.gd`**: Eliminación completa de `_setup_wyvern_boss()`, vinculando el encuentro mediante `@export var wyvern_boss_node: GodotWyvernBoss` o fallback directo al nodo existente en el árbol de escena.
  - **Instanciación Visual en `forest_level.tscn`**: Wyvern colocado físicamente en el claro del bosque bajo `SubViewportContainer/SubViewport/World/WyvernBoss` (`Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, -8)`), permitiendo al Level Designer seleccionarlo con el ratón, moverlo con gizmos 3D y calibrar sus parámetros en el Inspector.
  - **Suite de Pruebas**: `game/tests/unit/test_wyvern_boss.gd` validando jerarquía, reactividad en modo tool, físicas y presencia en el nivel Bosque. 328/328 pruebas unitarias pasando al 100% en verde (`.\test.cmd`).
- [x] `69-editor-friendly-universal-player` (**Completado**): **Integración Universal y Editor-Friendly del Jugador en Todos los Mapas**:
  - **Prefab Oficial del Jugador (`player_character.tscn`)**: Creación de `res://src/scenes/player/player_character.tscn` en modo `@tool` con `GodotPlayerController`, rig visual (`VisualPivot`), `CollisionShape3D` y previsualización inmediata de Durazno en reposo en el editor.
  - **Erradicación de Spawns Ciegos por Código**: Eliminación de la instanciación procedural en `forest_level.gd`, `hub_level.gd` e `inicio_level.gd`, vinculando el héroe mediante `@export var player_node: GodotPlayerController` y resolución defensiva.
  - **Instanciación Visual en Todos los Mapas**: `PlayerCharacter` serializado físicamente en `forest_level.tscn`, `hub_level.tscn` e `inicio_level.tscn`, visible y posicionable con gizmos 3D directamente en el viewport de Godot.
  - **Persistencia en Runtime y Aislamiento de Físicas**: Físicas y lectura de input estrictamente inactivas en editor (`if Engine.is_editor_hint(): return`); en runtime, sincronización automática con el avatar elegido en el pedestal del HUB (`PlayerSessionCore`).
  - **Suite de Pruebas**: `game/tests/unit/test_universal_player_scene.gd` validando prefab, no-duplicación y presencia en escenas. 333/333 pruebas unitarias pasando al 100% en verde (`.\test.cmd`).
- [x] `70-hub-town-prototype-and-input-fix` (**Completado**): **HubTownPrototype en Inglés y Corrección de InputDeviceCore**:
  - **Corrección de Runtime Crash**: `InputDeviceCore` enriquecido con el método defensivo wrapper `handle_input_event(event: InputEvent) -> bool` que delega en `process_input_event(event)`, resolviendo de raíz el error `Invalid call. Nonexistent function 'handle_input_event' in base 'RefCounted (InputDeviceCore)'`.
  - **Estandarización de Mapas al Inglés (`HubTownPrototype`)**: Renombrado integral del nivel de prototipado a `HubTownPrototype`:
    - Código y Controlador: `res://levels/hub_town_prototype/hub_town_prototype.gd` con `class_name HubTownPrototype`.
    - Escena 3D: `res://levels/hub_town_prototype/hub_town_prototype.tscn` con nodo raíz `HubTownPrototype`, geometría Cyclops intacta y prefab declarativo `PlayerCharacter`.
    - Eliminación limpia de los archivos antiguos en español (`game/levels/inicio/`).
  - **Integración con HUB Central y Selector de Arranque**:
    - `hub_level.gd`: Portal cardinal Norte actualizado a `"dest_name": "HUB TOWN PROTOTYPE"` y destino `res://levels/hub_town_prototype/hub_town_prototype.tscn`.
    - `boot_selector.gd`: Botón 4 actualizado a `[ 4 ] 🧱 Hub Town Prototype (Cyclops 2x2 Canvas)`.
  - **Suite de Pruebas**: `game/tests/unit/test_hub_town_prototype.gd` y `test_input_device_core.gd` validando sin crash de input tanto teclado como gamepad, presets de cámara y presencia de bloques 2x2. 334/334 pruebas unitarias pasando al 100% en verde (`.\test.cmd`).
- [x] `71-playable-character-standardization-and-combat-parity` (**Completado**): **Estandarización de Personajes Jugables y Paridad de Combate**:
  - **Catálogo Válido de 4 Personajes (`PlayerSessionCore`)**: Retiro de modelos no válidos (`clavat_knight` y `skeleton`). Catálogo estandarizado a `durazno` (FBX), `cubito` (GLB), `annia` (FBX) y `orc` (GLB).
  - **Locomoción y Salto Universal (`GodotCharacterVisualAdapter`)**: Mapeo completo de animaciones Idle, Walk/Run y Jump para todos los personajes. Integración de `Annia_Jump_Raw` desde `res://assets/models/characters/deeply/Jumping.fbx` recortado (0.50s a 1.04s) e inyectado con aliases como `Annia_Jump`, `Jump` y `Jumping`.
  - **Paridad de Combate Híbrido Procedural**: Estandarización de combos de 3 golpes (`[A]->[A]->[A]`) y golpe con salto (`Jump Attack`) usando el sistema procedural de la espada (`_sword_pivot`, cortes en arco y chispas) para garantizar que los 4 personajes ataquen con la misma consistencia y fluidez sin congelarse.
  - **Instanciación Declarativa en Tutorial Level (`tutorial_level.tscn`)**: Prefab `PlayerCharacter` serializado directamente en `tutorial_level.tscn` y expuesto como `@export var player_node: GodotPlayerController` en `tutorial_level.gd`, eliminando duplicados mediante búsqueda defensiva en `GodotArenaBuilderAdapter`.
  - **Suite de Pruebas**: `game/tests/unit/test_playable_characters_standardization.gd` y actualización de `test_player_session_core.gd` y `test_universal_player_scene.gd`. 338/338 pruebas unitarias pasando al 100% en verde (`.\test.cmd`).
- [x] `72-tutorial-input-and-combat-fix` (**Completado**): **Corrección de Entrada, Salto y Ataque en Nivel Tutorial**:
  - **Erradicación del Doble Polling**: Se eliminó la llamada duplicada a `player.get_input_adapter().poll_frame()` dentro del `_physics_process()` de `tutorial_level.gd`. Al tener `auto_physics_step = true`, `GodotPlayerController` gestiona su propio polling de forma atómica y autosuficiente una sola vez por frame a 60 Hz, preservando los flancos `just_pressed` de salto y ataque.
  - **Caching Canónico de `_player`**: `TutorialLevel` almacena de forma persistente su referencia `var _player: GodotPlayerController` inicializada en `_ready()` y vinculada explícitamente en el Inspector mediante `@export var player_node` en `tutorial_level.tscn`.
  - **Paridad 1:1 de Acciones**: Restaurada la respuesta inmediata al pulsar Espacio / `(A)` para saltar, `J` / Clic / `(B)` para el combo de 3 golpes, y picada aérea (`Jump Attack`) para los 4 personajes jugables (`durazno`, `cubito`, `annia`, `orc`).
  - **Suite de Pruebas**: Creación de `game/tests/unit/test_tutorial_input_and_combat.gd` con simulación física de teclas y modelos. 339/339 pruebas unitarias pasando al 100% en verde (`.\test.cmd`).
- [x] `wyvern-animations-and-rig-polish` (**Completado en Blender**): **Estandarización y Pulido de Animaciones del Wyvern Boss**:
  - **Cola Tensa y Depredadora**: Ajuste de curvatura en `Walk` y `Run` manteniendo la cola horizontal y contenida como timón de tiburón agresivo ($Z \approx 1.45\text{ m}$ con oscilación controlada $\pm 0.20\text{ m} - 0.35\text{ m}$).
  - **Corrección de Bucle en `Run`**: Eliminación de discontinuidades ($C^1$ continuity) en las 77 curvas NLA a 30 FPS exactos (frames 1 a 13, playback 1 a 12).
  - **Nueva Animación de Salto (`Jump`)**: Ciclo parabólico fluido y simétrico de 1 a 24 frames a 30 FPS con anticipación (F1-F4), impulso (F5-F8), ápice suspendido (F9-F14), descenso (F15-F18), amortiguación de impacto (F19-F21) y recuperación elástica idéntica a F1 (error de costura $0.000000\text{ m}$ y $< 0.12^\circ$).
  - **Eliminación de Torsión Axial (Swing-Twist)**: Descomposición cinemática Swing-Twist en patas delanteras para `Walk`, `Run`, `Death` y `Jump`, reduciendo la torsión axial parásita de más de $50^\circ$ a $0.04^\circ$ y evitando colapsos de malla tipo "candy-wrapper".
  - **Corrección de Trayectoria Lateral**: Bloqueo del eje Z parásito en rodillas y codos, reduciendo el desvío lateral de zancada de $33\text{ cm}$ a $3.9 - 6\text{ cm}$ para un avance frontal recto y atlético.
- [x] `73-unified-control-profiles-and-menus` (**Completado**): **Unificación de Perfiles de Control (Teclado + Ratón) y Menús en Todos los Mapas**:
  - **Desacoplamiento de Teclas**: Reasignado Lift & Carry a `[F]` (además de Clic Derecho e `[I]`), eliminando `KEY_Z` de ataque y `KEY_C` de interacción de carga, reservando `[Z]` (anterior) y `[C]` (siguiente) exclusivamente para presets de cámara sin colisiones.
  - **Filas Deshabilitadas en Menú (`GodotClassicConfigMenuAdapter`)**: Soporte del flag `disabled: bool` para opciones no aplicables al entorno actual (Colorimetría, Viento, etc.), renderizadas con valor `[No disponible]`, atenuación visual y bloqueo de ajustes con feedback amigable.
  - **Menú START Modal en Todos los Niveles**: Integración en `HubLevel` y `HubTownPrototype` al presionar `[ESC]` o `[Start]`, pausando al jugador (`enable_auto_physics_step(false)`).
  - **Etiqueta Unificada de Salida**: Estandarización de la opción `"Volver al Hub"` en niveles secundarios (`Tutorial`, `Forest`, `HubTownPrototype`) y `"Salir al Selector"` en el Hub Central.
  - **Suite de Pruebas**: `game/tests/unit/test_unified_control_profiles_and_menus.gd` validando no-colisión de teclas, filas disabled y presencia de menús en todos los mapas. `346/346` tests pasando al 100% en verde (`.\test.cmd`).
- [x] `74-showroom-universal-parity-and-controls` (**Completado**): **Unificación y Paridad Universal en el Showroom de Animaciones**:
  - **Menú Modal Retro en Showroom**: Integración de `GodotClassicConfigMenuAdapter` con 11 opciones canónicas, pausando la física del jugador al abrir con `[ESC]` / Gamepad `[Start]`, opciones no aplicables (Colorimetría, Viento, Glifo) deshabilitadas (`[No disponible]`) y fila 10 como `"Volver al Hub"`.
  - **Desacoplamiento de Clics de Ratón**: Liberación de Clic Izquierdo para Ataque Melee (`J / Clic Izq`) y Clic Derecho para Lift & Carry (`F / Clic Der`), reservando el Clic Central (botón medio / rueda pulsada) para la órbita de cámara 360° y rueda para zoom.
  - **Limpieza de UI Residual**: Eliminación de las tarjetas fijas de botones invasivos, reemplazándolas por un badge minimalista de modelo (`ModelBadgePanel`) y pie de página adaptativo canónico (`AdaptiveFooterPanel`).
  - **Suite de Pruebas**: `game/tests/unit/test_showroom_universal_parity.gd` validando apertura modal con `[ESC]`, filas disabled, botón `"Volver al Hub"` y desacoplamiento de clics de ratón. `350/350` tests pasando al 100% en verde (`.\test.cmd`).
- [x] `75-unified-menu-fixes-and-cyclops-geometry` (**Completado**): **Corrección Universal de Menú y Geometría Cyclops Editor-Friendly**:
  - **Navegación Completa 0 a 10**: Eliminación del truncamiento de opciones en el menú modal, permitiendo recorrer cíclicamente las 11 opciones clásicas (hasta "Volver al Hub").
  - **Centrado Simétrico Universal**: Corrección de desalineación a la derecha en Hub y Tutorial, estandarizando la ventana modal a 680x420 px simétricos (`anchor = 0.5`, `offset_left = -340.0`, `offset_right = 340.0`, `GROW_DIRECTION_BOTH`).
  - **Desacoplamiento de Input en Tutorial (Zero-Freeze)**: Migración completa de la navegación modal de menú en `TutorialLevel` a `_unhandled_input()`, erradicando el bloqueo mutuo con la física del jugador.
  - **Geometría Cyclops Editor-Friendly en Tutorial**: Integración de bloques nativos `CyclopsBlocks` y `CyclopsBlock` en `stage_01_movement.tscn` en sustitución de las mallas visuales `BoxMesh` de Godot, con detección en `GodotStageMapReader` y `GodotArenaBuilderAdapter` para suprimir mallas nativas duplicadas.
  - **Suite de Pruebas**: `game/tests/unit/test_unified_menu_fixes_and_cyclops.gd` validando navegación 0-10, centrado, ausencia de freeze y detección de Cyclops. `355/355` tests pasando al 100% en verde (`.\test.cmd`).
- [x] `76-cyclops-geometry-in-all-levels`: **Sustitución de Mallas Nativas por Geometría Cyclops Editor-Friendly en Tutorial, Showroom y Hub**:
  - **Tutorial Stage 01 (`stage_01_movement.tscn`)**: Serializados bloques `CyclopsBlock` dentro de `Decor/CyclopsBlocks` para suelo (`Block_Floor_Main`), puente (`Block_South_Bridge`), escalones de elevación (`Block_Step_Low_05m`, `Block_Step_Mid_10m`, `Block_Step_High_15m`), muros perimetrales (`Block_Wall_West`, `Block_Wall_East`, `Block_Wall_North_Left`, `Block_Wall_North_Right`) y bordillos (`Block_Curb_South_Left`, `Block_Curb_South_Right`).
  - **Showroom (`animation_showroom_level.tscn` / `animation_showroom_level.gd`)**: Erradicada por completo la generación procedural de `ShowroomPlatform` (`CylinderMesh`), reestructurando `Block_0` bajo un contenedor nativo `CyclopsBlocks` en el árbol de escena (100% Editor-Friendly).
  - **Hub Central (`hub_level.tscn` / `hub_level.gd`)**: Reemplazado el nodo `Ground` (`PlaneMesh` y `BoxShape3D`) por un contenedor `CyclopsBlocks` con `Block_Floor_Hub` de 32x32 m con colisión y material Cyclops nativos.
  - **Adaptador de Nivel (`GodotArenaBuilderAdapter.gd`)**: `_is_cyclops_active()` optimizado para escanear jerarquías ascendentes de forma segura, suprimiendo la instanciación de `MeshInstance3D` procedurales cuando la escena cuenta con Cyclops.
  - **Suite de Pruebas**: `game/tests/unit/test_cyclops_geometry_editor_friendly.gd` con `358/358` tests pasando al 100% en verde (`.\test.cmd`).
- [x] `77-cyclops-geometry-tutorial-stages`: **Migración Integral de Stages de Mazmorra Tutorial a Geometría Cyclops y Enlace Canónico de Secuencia**:
  - **Enlace Canónico de Secuencia (`tutorial_dungeon.tres`)**: Reescrito el recurso de secuencia para vincular directamente como `ExtResource` los archivos `.tscn` externos (`stage_01_movement.tscn` a `stage_05_magic.tscn`), eliminando las PackedScenes embebidas obsoletas que instanciaban primitivas BoxMesh viejas en tiempo de ejecución.
  - **Geometría Cyclops Editor-Friendly en Todos los Stages (Stage 01 a Stage 05)**:
    - `stage_01_movement.tscn`: Suelo (`Block_Floor_Main`), puente (`Block_South_Bridge`), escalones y muros perimetrales.
    - `stage_02_combat.tscn`: Suelo principal (13x11m), puente sur, muros oeste, este, norte y bordillos con `CyclopsBlocks`.
    - `stage_03_loot.tscn`: Geometría Cyclops completa con cofres interactivos preservados.
    - `stage_04_puzzles.tscn`: Geometría Cyclops completa con pedestal, baldosas y barriles.
    - `stage_05_magic.tscn`: Geometría Cyclops completa con altar mágico y guardianes.
  - **Erradicación de Mallas Primitivas Residuales**: Eliminados todos los nodos `CliffSkirt` y `SouthBridge` con `BoxMesh` procedurales de Godot en los 5 stages.
  - **Suite de Pruebas**: `game/tests/unit/test_all_tutorial_stages_cyclops.gd` validando los 5 stages externos y ausencia de `BoxMesh`. `360/360` tests pasando al 100% en verde (`.\test.cmd`).
- [x] `78-stage-01-minimal-rebuild`: **Reconstrucción Minimalista de Stage 1 del Tutorial (Arena 4x4 y Reto de Movimiento y Salto)**:
  - **Arena Limpia y Minimalista 4x4**: Rediseñado `stage_01_movement.tscn` a un suelo plano contenido de 4x4 metros con delimitación perimetral y vanos limpios para puertas.
  - **Eliminación Total de Escalones**: Erradicados los escalones de elevación (`Block_Step_Low_05m`, `Block_Step_Mid_10m`, `Block_Step_High_15m`) y sus marcadores en favor de una sala 100% despejada.
  - **Geometría Cyclops Nativa**: Bloques `CyclopsBlock` (`Block_Floor_Main` de 4x4, puente sur de 2x1.4x1.5m, muros laterales y bordillos sur) serializados de forma 100% Editor-Friendly.
  - **Reto de Movimiento y Salto**: La Puerta Norte se desbloquea dinámicamente al registrar el salto [B] del personaje en la arena.
  - **Portales y Spawns Preservados**: Return Crystal Portal accesible en el extremo sur para regresar al Hub y puerta hacia el Stage 2 en el norte.
  - **Suite de Pruebas**: `test_tutorial_stages.gd`, `test_cyclops_geometry_editor_friendly.gd` y `test_stage_map_reader.gd` adaptados a las nuevas cotas y pasando con `360/360` tests en verde (`.\test.cmd`).
- [x] `79-stage-01-pure-cyclops-minimal-arena` (**Completado**): **Stage 1 Pure Cyclops Minimal Arena (Zero Non-Cyclops Meshes & Zero Gizmo Instantiation)**:
  - **Supresión Total de Mallas Auxiliares (`StageMarkerBase`)**: Modificado `StageMarkerBase` para erradicar por completo la instanciación de `__EditorGizmoHelper` (`MeshInstance3D` con `BoxMesh`) en el editor de Godot, garantizando que los marcadores sean solo metadatos y transformaciones lógicas transparentes.
  - **Marco de Puerta Norte en Cyclops**: Sustituido el nodo `NorthDoorFrame` con mallas `BoxMesh` primitivas por bloques puros `CyclopsBlock` dentro de `Decor/CyclopsBlocks` (`Block_Door_Pillar_Left`, `Block_Door_Pillar_Right`, `Block_Door_Beam_Top`).
  - **Arena Abierta 100% Minimalista**: Eliminados todos los muros perimetrales envolventes y bordillos extras, dejando la arena con el personaje, suelo 4x4m (`Block_Floor_Main`), acceso sur (`Block_South_Bridge`), vano de puerta norte y portales activos.
  - **Zero Non-Cyclops Meshes**: Cero mallas o bloques de Godot fuera de los bloques de Cyclops Level Builder en toda la escena.
  - **Suite de Pruebas**: `test_cyclops_geometry_editor_friendly.gd` con aserciones de cero mallas nativas no-Cyclops y 360/360 pruebas unitarias pasando al 100% en verde (`.\test.cmd`).
- [x] `80-stage-01-challenge-and-gate-fix` (**Completado**): **Corrección de Reto de Movimiento/Salto y Apertura Permanente de Puerta Norte en Stage 1**:
  - **Erradicación del Interruptor de Peso Fantasma**: En `GodotCombatArenaAdapter`, inicializado `DungeonPuzzleCore` pasando explícitamente `has_sw = layout_config.has_weight_switch()` y `has_ped = layout_config.has_crystal_pedestal()`. Esto eliminó el interruptor invisible que se creaba en `(0, 0, 0)` y abría/cerraba la puerta según si el jugador pisaba o saltaba en el centro de la sala.
  - **Sincronización Reactiva de Puerta en Tiempo Real**: En `TutorialLevel._step_tutorial_stage_progression()`, se sincroniza frame a frame `is_north_gate_open()` hacia `_layout_config` y `_combat_arena_adapter`, bajando inmediatamente las rejas visuales y apagando la colisión bloqueadora de forma permanente una vez que el jugador salta.
  - **Zona de Reto Coherente (4x4m)**: `jump_advance_zone` ampliada a 4x4m para cubrir todo el suelo caminable de la arena, y eliminado el beacon pasivo `north_door_beacon`.
  - **Suite de Pruebas**: `test_tutorial_stages.gd` con validación de ausencia de interruptor fantasma y apertura permanente post-salto. 361/361 pruebas pasando al 100% en verde (`.\test.cmd`).
- [x] `81-fix-minimap-bounds-stage-transition` (**Completado**): **Corrección de MinimapCore en Transición entre Stages de Mazmorra**:
  - **Resolución de Error de Runtime**: Corregido el crash `Invalid call. Nonexistent function 'set_bounds' in base 'RefCounted (MinimapCore)'` originado al llamar a `set_bounds()` en lugar de `set_world_bounds()` durante `do_stage_swap()` en `TutorialLevel`.
  - **Alias Universal en Core (`MinimapCore`)**: Implementado `func set_bounds(bounds: Rect2) -> void` como alias directo hacia `set_world_bounds(bounds)` en `MinimapCore`, blindando el API contra futuros llamadores.
  - **Actualización de Adaptador**: Actualizado `TutorialLevel` para llamar canónicamente a `set_world_bounds(_layout_config.get_bounds_rect())`.
  - **Suite de Pruebas**: `test_minimap_core.gd` (verificación de alias) y `test_tutorial_level.gd` (simulación de salto, apertura de puerta y cruce hacia Stage 2 sin errores). 363/363 pruebas unitarias pasando al 100% en verde (`.\test.cmd`).
- [x] `82-stage-02-pure-cyclops-8x8-arena` (**Completado**): **Reconstrucción de Stage 2 en Cyclops Puro y Arena 8x8m**:
  - **Geometría Cyclops Pura (8x8m)**: `game/levels/tutorial/stage_02_combat.tscn` reconstruido con suelo `Block_Floor_Main` de 8x8m y grosor 1m, centrado en `(0, 0)`, sin mallas nativas procedurales (`MeshInstance3D` con `BoxMesh`).
  - **Marco de Puerta Norte en Cyclops**: Pilares (`Block_Door_Pillar_Left`, `Block_Door_Pillar_Right`) y dintel (`Block_Door_Beam_Top`) modelados exclusivamente como bloques `CyclopsBlock` en Z = -4.05 con vano libre de 1.6m.
  - **Arena Abierta y Minimalista**: Eliminados todos los muros envolventes y bordillos extras residuales.
  - **Reto y Posicionamiento Coherente**: Puertas en $\pm 3.9$, spawns en $\pm 3.2$, puente sur `Block_South_Bridge` en `(-1.0, -1.4, 3.9)` y objetivos de combate centrados armónicamente en el espacio 8x8: Training Dummy en `(0, 0, 1.0)`, Orc Raider A en `(-2.0, 0, -1.0)` y Orc Warrior B en `(2.0, 0, -1.0)`.
  - **Sincronización en Tests**: Actualizado `StageDefinitionBuilder.tutorial_stage(1)`, `test_stage_map_reader.gd`, `test_tutorial_stages.gd` y añadido test de pureza geométrica en `test_cyclops_geometry_editor_friendly.gd`. 364/364 pruebas pasando al 100% en verde (`.\test.cmd`).
- [x] `83-tutorial-stages-cyclops-8x8-and-editor-previews` (**Completado**): **Estandarización de Stages 3, 4 y 5 a Cyclops 8x8m y Marcadores Editor-Friendly**:
  - **Geometría Cyclops Pura (8x8m) en Stages 3, 4 y 5**: Reconstruidas las escenas `stage_03_loot.tscn`, `stage_04_puzzles.tscn` y `stage_05_magic.tscn` con suelo Cyclops 8x8m (`Block_Floor_Main`), puente sur (`Block_South_Bridge`) y marco norte en Cyclops (`Block_Door_Pillar_Left`, `Block_Door_Pillar_Right`, `Block_Door_Beam_Top`), erradicando muros envolventes y `NorthDoorFrame` nativos.
  - **Previsualización 3D Editor-Friendly (@tool)**: `StageMarkerBase` actualizado para instanciar en tiempo de diseño en el editor (`Engine.is_editor_hint()`) un preview tridimensional (`__EditorPreview`) intuitivo para el diseñador (Cofre dorado, Dummy de madera, Orcos verde/rojo, Barril, Llave, Placa de presión, Pedestal, Altar, Puertas y Spawns), destruyéndolo de forma estricta e inmediata en tiempo de ejecución (`not Engine.is_editor_hint()`).
  - **Retos Preservados**: Stage 3 (Cofre centrado), Stage 4 (Baldosa, Pedestal, 2 Barriles, Llave), Stage 5 (Altar y 2 Guardianes).
  - **Sincronización de Tests**: Actualizado `StageDefinitionBuilder.tutorial_stage(idx)` para idx 2, 3 y 4, [test_stage_map_reader.gd](file:///e:/www/Deeply/clone-ffcc/game/tests/integration/test_stage_map_reader.gd) y añadida suite de verificación de los 5 stages en [test_cyclops_geometry_editor_friendly.gd](file:///e:/www/Deeply/clone-ffcc/game/tests/unit/test_cyclops_geometry_editor_friendly.gd). 365/365 pruebas pasando al 100% en verde (`.\test.cmd`).
- [x] `84-toon-hatching-shader-sandbox` (**Completado**): **Sala de Pruebas Toon Hatching Shader en Blanco y Negro**:
  - **Core Determinista (`ToonHatchingSandboxCore`)**: En [toon_hatching_sandbox_core.gd](file:///e:/www/Deeply/clone-ffcc/game/src/core/shaders/toon_hatching_sandbox_core.gd), lógica pura para rotar el cubo con el Stick Izquierdo (`WASD`) y orbitar la fuente de iluminación con el Stick Derecho (`Flechas`), con deadzone, límites de elevación (`[-82°, +82°]`) y función `reset()`.
  - **Shader Toon Hatching B/N (`toon_hatching.gdshader`)**: En [toon_hatching.gdshader](file:///e:/www/Deeply/clone-ffcc/game/assets/shaders/toon_hatching.gdshader), cuantización difusa por bandas (`cuts`, `wrap`, `steepness`), proyección triplanar en espacio local del objeto (`use_local_triplanar = true`) y superposición progresiva de hatching y cross-hatching en blanco y negro (`paper_color` / `ink_color`), además de soporte para textura externa (`hatch_texture`), rim light y especular.
  - **Escena y Adaptador Editor-Friendly (`@tool`)**: En [sandbox_toon_hatching.tscn](file:///e:/www/Deeply/clone-ffcc/game/src/scenes/sandbox_toon_hatching.tscn) y [sandbox_toon_hatching.gd](file:///e:/www/Deeply/clone-ffcc/game/src/scenes/sandbox_toon_hatching.gd), cubo único centrado sin suelo ni paredes, indicador visual 3D de dirección de la luz (`LightIndicator` + `LightRayArrow`), y todos los parámetros del shader expuestos en el Inspector con `@export` y vista previa reactiva.
  - **Accesos y Pruebas**: Integrado botón `[ 5 / T ]` en [boot_selector.gd](file:///e:/www/Deeply/clone-ffcc/game/src/scenes/boot_selector.gd), quinto portal en [hub_level.gd](file:///e:/www/Deeply/clone-ffcc/game/levels/hub/hub_level.gd) y suite de pruebas en [test_toon_hatching_sandbox.gd](file:///e:/www/Deeply/clone-ffcc/game/tests/unit/test_toon_hatching_sandbox.gd). 368/368 pruebas pasando al 100% en verde (`.\test.cmd`).
- [x] `85-editor-friendly-knockback-tuning` (**Completado**): **Ajuste de Knockback de Combate en el Inspector (Editor-First)**:
  - **Control Individual por Enemigo (`CombatTargetMarker` y `CombatTargetCore`)**: Expuestos `@export_range(0.0, 3.0) var knockback_multiplier: float = 1.0` y `@export_range(0.10, 0.98) var knockback_damping: float = 0.80` en [combat_target_marker.gd](file:///e:/www/Deeply/clone-ffcc/game/src/adapters/stage_map/markers/combat_target_marker.gd) y propagados hacia [combat_target_core.gd](file:///e:/www/Deeply/clone-ffcc/game/src/core/combat/combat_target_core.gd) desde `GodotCombatArenaAdapter.setup_targets_from_config()`.
  - **Control Global en el Jugador (`GodotPlayerController`)**: Expuesto el grupo `@export_group("Combat & Knockback Tuning")` en [godot_player_controller.gd](file:///e:/www/Deeply/clone-ffcc/game/src/adapters/godot_player_controller.gd) (`attack_1_knockback_fx32`, `attack_2_knockback_fx32`, `attack_3_knockback_fx32`, `charge_attack_knockback_fx32`, `jump_attack_knockback_fx32` y `knockback_damping_per_frame`), compartiendo `player.get_combat_config()` con `CombatResolverCore` en `TutorialLevel` y `Main`. 369/369 pruebas pasando al 100% en verde (`.\test.cmd`).
- [x] `86-player-inspector-audit-and-cleanup` (**Completado**): **Auditoría, Limpieza de Bugs Legacy y Exposición Completa del Inspector de Player**:
  - **Eliminación de Bugs Legacy en `setup()` y Escenas**: Erradicados los hardcodeos en `GodotPlayerController.setup()` que pisaban `quantize_8_directions`, `camera_relative_axes` y `smooth_character_turn`. Ahora `setup()` reutiliza de forma no-destructiva las instancias de `_locomotion_config`, `_combat_config` y `_visual_config` y sincroniza todos los `@export` mediante `_sync_all_configs_from_exports()`. Limpiadas también las sobrescrituras forzadas en `ForestLevel._setup_player()` y `GodotArenaBuilderAdapter.build_spawn_placeholder()`.
  - **Exposición Completa por Grupos en el Inspector (`GodotPlayerController`)**:
    1. `Character Model & Collider`: `character_preset` (4 personajes oficiales + `CUSTOM_FILE`), `character_model_path`, `capsule_height` y `capsule_radius`.
    2. `Jump & Locomotion Tuning`: `move_speed`, `jump_velocity`, `gravity`, `max_fall_speed`, `dpad_deadzone`, `quantize_8_directions`, `camera_relative_axes`, `smooth_character_turn`, `turn_speed_rad_per_sec`.
    3. `Combat, Damage & Knockback Tuning`: `attack_1/2/3/charge/jump_damage`, `melee_reach`, `charge_attack_radius`, `attack_2/3_step_fx32`, `attack_1/2/3_hitstop_frames`, `attack_1/2/3/charge/jump_knockback_fx32`, `knockback_damping_per_frame`.
    4. `Animation, Slash Trails & Blob Shadow`: `walk_animation_speed`, `run_animation_speed`, `walk/run_speed_threshold`, `animation_fps`, `animation_blend_time`, `landing_squash_depth`, `landing_recovery_speed`, `show_debug_hitbox`, `slash_trail_enabled`, `slash_trail_color`, `spin_disc_radius`, `spin_disc_color`, `max/min_shadow_scale`, `max/min_shadow_alpha`.
    5. `Occlusion Silhouette`: `silhouette_enabled`, `silhouette_color`, `silhouette_occlusion_bias`, `silhouette_min_height`.
  - **Suite de Pruebas**: [test_player_inspector_audit.gd](file:///e:/www/Deeply/clone-ffcc/game/tests/unit/test_player_inspector_audit.gd) validando todos los grupos y la preservación no-destructiva de referencias. 372/372 pruebas pasando al 100% en verde (`.\test.cmd`).
- [x] `87-metric-jump-and-dynamic-collider-sync` (**Completado**): **Estandarización Métrica de Salto (1 Unidad Cyclops) y Colisión Dinámica In-Place**:
  - **Anclaje In-Place del Hueso Hips en Saltos FBX (`GodotCharacterVisualAdapter._trim_animation`)**: Eliminado el doble desplazamiento vertical en `Durazno_Jump` y `Annia_Jump` (`Jumping.fbx`), anclando las pistas `TYPE_POSITION_3D` de `Hips` al valor base de despegue y conservando todas las rotaciones esqueléticas. Ahora Durazno permanece siempre alineado dentro de su `CollisionShape3D` igual que Cubito.
  - **Estándar Métrico de Salto Basado en Unidades Cyclops (`PlayerLocomotionConfig` y `GodotPlayerController`)**: Expuestos `use_metric_jump = true`, `target_jump_height = 1.20` (`1.0 m` de bloque Cyclops + `0.20 m` de holgura) y `jump_time_to_apex = 0.30`, calculando automáticamente `jump_velocity = 8.0 m/s` y `gravity = 26.67 m/s²`.
  - **Cápsula de Colisión Dinámica en el Aire (*Jump Leg-Tuck*)**: Expuestos `dynamic_jump_collider = true` y `jump_collider_tuck = 0.22` en `GodotPlayerController`. Al saltar, el `CapsuleShape3D` encoge su base inferior en `0.22 m` (acompañando las piernas flexionadas y evitando enganches con bordes de bloques de `1.0 m`) y restaura su altura original al aterrizar.
  - **Suite de Pruebas**: [test_metric_jump_and_collider_sync.gd](file:///e:/www/Deeply/clone-ffcc/game/tests/unit/test_metric_jump_and_collider_sync.gd). 375/375 pruebas pasando al 100% en verde (`.\test.cmd`).
- [x] `88-stage-01-scale-and-house-reference-blocks` (**Completado**): **Zona de Referencia de Escalas Cyclops y Casa de 2 Pisos en Stage 1**:
  - **Explanada Este y Ruta de Salto (`1u -> 2u -> 3u`)**: Añadidos en [stage_01_movement.tscn](file:///e:/www/Deeply/clone-ffcc/game/levels/tutorial/stage_01_movement.tscn) el suelo `Block_Floor_East_Patio` (`13×8 u`) y los escalones urbanos `Block_Crate_1u` (`1 u`), `Block_Awning_2u` (`2 u`) y `Block_Balcony_3u` (`3 u`).
  - **Casa de 2 Pisos en Unidades de Cyclops (`6×6 u` planta, `8 u` altura total)**: Planta baja de `3 u` de alto con vano de puerta libre de `2×2 u` (`Block_House_Door_Lintel_2u` sobre muros laterales) e interior caminable, forjado de 2do piso a `3 u` (`Block_House_Floor_2F`), cuerpo de 2do piso a `6 u` (`Block_House_Wall_2F_Back`), peldaños a azotea (`4 u` y `5 u`) y tejado escalonado de `7 u` y `8 u` (`Block_House_Roof_Base_7u`, `Block_House_Roof_Ridge_8u`).
  - **Área Caminable Expandida (`17×8 u`)**: `stage_floor_main` ampliado para cubrir desde `X = -2` hasta `X = +15` sin muros invisibles. 375/375 pruebas pasando al 100% en verde (`.\test.cmd`).
- [x] `89-cyclops-unit-grid-uv-and-block-fix` (**Completado**): **Corrección de UVs Triplanares 1:1 y Bloques en Unidades Enteras de Cyclops (Stages 1 a 5)**:
  - **UV0 Triplanar 1:1 Exacto por Dimensión `(sx, sy, sz)`**: Generados los recursos `uv0` propios para cada dimensión de bloque (`4×1×4`, `8×1×8`, `14×1×8`, `2×1×2`, `2×2×2`, `2×3×3`, `1×3×1`, `4×1×1`, `1×3×2`, `1×1×2`, `5×3×1`, `1×3×4`, `5×1×6`, `2×3×6`, `2×1×6`, `1×1×6`) siguiendo la proyección nativa de `ConvexVolume.build_face_vertices()`. Erradicado el estiramiento de la textura `grid.tres` en todas las caras (`±X`, `±Y`, `±Z`).
  - **100% Unidades Enteras (`1u` Grid Snap)**: Eliminadas todas las medidas y posiciones decimales (`0.3`, `0.5`, `1.4`, `2.4`, `-4.05`, `-1.1`) en `stage_01_movement.tscn` a `stage_05_magic.tscn`. Puentes (`2×1×2`), pilares (`1×3×1`), dinteles (`4×1×1`) y forjado de 2do piso (`5×1×6` en `Y = 2..3`) alineados estrictamente a enteros.
  - **Auditoría Automatizada**: Añadido `test_all_stages_cyclops_blocks_have_integer_unit_grid_and_exact_1_to_1_uv_texel_density` en [test_cyclops_geometry_editor_friendly.gd](file:///e:/www/Deeply/clone-ffcc/game/tests/unit/test_cyclops_geometry_editor_friendly.gd). 376/376 pruebas pasando al 100% en verde (`.\test.cmd`).
- [x] `75-reference-buildings-asset-pipeline` (**En progreso — iteración 1 validada**)**: **Pipeline de Assets de Construcciones y Árboles (Poblado Medieval Mediterráneo)**:
  - **Método de Autoría**: modelado por código `bpy` sobre Blender 5.2.2 LTS mediante el MCP `mcp-for-blender` (`execute_blender_code`), en la colección aislada `75_reference_buildings`; scripts idempotentes y no destructivos con la escena del usuario.
  - **Convenciones Canónicas**: escala `1 unidad = 1 metro`, fachada hacia `-Y`, origen del asset en el centro de la base `(0,0,0)`, un `.glb` por activo con una única raíz Empty nombrada con el `asset_id`.
  - **Paleta Mediterránea Plana**: teja `#A8573B`, cumbrera `#8F4A32`, estuco `#E6DAC0`, piedra `#9A9082`, madera `#66422F`, madera clara `#8F6A45`, hierro `#3E3A36`, vidrio `#75817D`, olivo `#7D8B5A`, ciprés `#4F6247`.
  - **Casa `house_a`**: 2 plantas, `8.76 × 7.83 × 6.77 m`, `1.144` tris, tejado a dos aguas a `34°`, alero `0.38 m`, cumbrera `6.65 m`, cimiento de piedra, entramado de madera, vigas de hastial en relieve, puerta arqueada a la izquierda de la fachada, 7 ventanas y 2 escalones.
  - **Componentes Reutilizables**: `door_arched` (`1.14 × 0.32 × 2.11 m`, `164` tris) y `window_rect` (`0.90 × 0.20 × 1.26 m`, `96` tris), exportados por separado para instanciar en cualquier edificio.
  - **Vegetación Low-Poly**: `olive_tree_a` (`4.05 × 3.09 × 3.68 m`, `108` tris) y `cypress_a` (`1.41 × 1.37 × 5.22 m`, `68` tris).
  - **Validación**: `0` aristas non-manifold en los 5 activos, glTF 2.0 con una raíz por asset y revisión visual iterativa v1→v4 contra la referencia (corrección de distribución de huecos, pendiente, paleta y hastiales).
- [x] `91-combo-attack-pose-editor-tuning` (**Completado**): **Calibración Frontal del Combo de 3 Golpes, Espada por Rig y After Image Sincronizado (Editor-First)**:
  - **Perfiles de Pose Editables (`AttackPoseProfile` y `.tres`)**: Creación de [attack_pose_profile.gd](file:///e:/www/Deeply/clone-ffcc/game/src/core/combat/attack_pose_profile.gd) y los recursos [attack_1_pose.tres](file:///e:/www/Deeply/clone-ffcc/game/assets/resources/combat/attack_1_pose.tres), [attack_2_pose.tres](file:///e:/www/Deeply/clone-ffcc/game/assets/resources/combat/attack_2_pose.tres) y [attack_3_pose.tres](file:///e:/www/Deeply/clone-ffcc/game/assets/resources/combat/attack_3_pose.tres) con 3 poses clave en grados (Anticipación, Impacto Frontal y Seguimiento) y ventana activa de estela (`trail_start_t`, `trail_end_t`). En `impact_t`, el yaw del torso queda centrado (`±5°`) y la hoja apunta directamente hacia el frente (`+Z` dentro de `±10°`).
  - **Empuñadura por Rig y Articulación de Brazo en Mixamo (`WeaponGripProfile`)**: Creación de [weapon_grip_profile.gd](file:///e:/www/Deeply/clone-ffcc/game/src/core/combat/weapon_grip_profile.gd) tomando a Durazno (`MIXAMO`) como referencia y propagando el mismo combo a los 4 personajes jugables (`durazno`, `cubito`, `annia`, `orc`). En Mixamo se crean los drivers `MixamoRightArmDriver` / `MixamoLeftArmDriver` y se aplica override sobre el hueso `mixamorig_RightArm` del `Skeleton3D` (`≥ 20°` respecto a Idle) con recuperación inercial suave al volver a `IDLE`.
  - **After Image Sincronizado con la Punta (`SwordTrailBufferCore` y `SwordRibbonTrailMesh`)**: Creación de [sword_trail_buffer_core.gd](file:///e:/www/Deeply/clone-ffcc/game/src/core/combat/sword_trail_buffer_core.gd) que muestrea cuadro a cuadro la base y la punta real de la espada en el espacio de `_visual_pivot` (desacoplado de `_character_root` para no girar con el torso), generando una cinta con gradiente de opacidad de cabeza a cola.
  - **Previsualizador `@tool` Descentralizado en `PlayerCharacter` y `AnimationPlayer` Nativo (Opción A)**: El prefab universal [player_character.tscn](file:///e:/www/Deeply/clone-ffcc/game/src/scenes/player/player_character.tscn) (instanciado en Showroom, Hub, Bosque, Tutorial y Hub Town Prototype) incluye un nodo hijo `AnimationPlayer` visible en el árbol `Scene` del Editor y sincronizado automáticamente desde [godot_player_controller.gd](file:///e:/www/Deeply/clone-ffcc/game/src/adapters/godot_player_controller.gd) (`_process` -> `sync_editor_animation_preview`) y [godot_character_visual_adapter.gd](file:///e:/www/Deeply/clone-ffcc/game/src/adapters/godot_character_visual_adapter.gd) (`sync_editor_animation_player_dock_preview`).
  - **Aislamiento de `AnimationLibrary` y Caminata Original Mixamo**: Se clona una `AnimationLibrary` aislada por instancia antes de inyectar `Attack_1`, `Attack_2`, `Attack_3` y `RESET`, impidiendo que el recurso importado `Durazno_Walking.fbx` se contamine en memoria entre mapas. Durante la locomoción (`STATE_WALK`, `STATE_RUN`, `STATE_IDLE`, `STATE_JUMP_FALL`), la espada sigue la posición y el balanceo real de `mixamorig_RightHand` sin bloquear el esqueleto ni hacer ataques en el aire.
  - **Suite de Pruebas**: [test_combo_attack_pose_and_trail_sync.gd](file:///e:/www/Deeply/clone-ffcc/game/tests/unit/test_combo_attack_pose_and_trail_sync.gd) (10/10 escenarios pasando al 100% en verde junto con toda la suite de combate y estelas).
- [x] `92-jump-landing-animation-transition` (**Completado**): **Transición de Aterrizaje Cancelable (`STATE_LANDING`) entre Salto e Idle**:
  - **Estado Transitorio Cancelable (`CharacterVisualCore` & `CharacterVisualConfig`)**: Añadido `STATE_LANDING = "LANDING"` (`JUMP_FALL -> LANDING -> IDLE`) durante `landing_duration_sec` (`0.18s`) con evaluación continua a 60 Hz, cancelación inmediata ante movimiento, salto, magia o combate, y aislamiento total respecto a `STATE_JUMP_ATTACK`.
  - **Clip Real de Aterrizaje y Blend Diferenciado (`GodotCharacterVisualAdapter`)**: Extraído el tramo `[1.04s, 1.32s]` de `Jumping.fbx` con `hips` anclados in-place como `Durazno_Land` / `Annia_Land` / `Land` en el `AnimationPlayer` (visible en el panel `Animation` del Editor), aplicando `landing_blend_time` (`0.14s`) al volver a `IDLE` en todos los personajes.
  - **Controles Editor-First (`GodotPlayerController`)**: Expuestos `landing_duration_sec` y `landing_blend_time` en `Transitions & Landing Squash`.
  - **Suite de Pruebas**: [test_durazno_transitions_and_landing.gd](file:///e:/www/Deeply/clone-ffcc/game/tests/unit/test_durazno_transitions_and_landing.gd) (`8/8` escenarios pasando con `FakeCharacterVisual` y `GodotPlayerController`).
- [x] `93-jump-collider-and-landing-sync` (**Completado**): **Sincronización de Collider de Salto y Recuperación de Aterrizaje (Opción A)**:
  - **Cálculo Determinista en Core (`PlayerLocomotionCore`)**: Añadido `compute_dynamic_collider_step(...)` en [player_locomotion_core.gd](file:///e:/www/Deeply/clone-ffcc/game/src/core/locomotion/player_locomotion_core.gd) manteniendo `jump_collider_tuck` activo durante toda la fase aérea (eliminando la restauración anticipada a `0.36 m` que disparaba `STATE_LANDING` en el aire) y calculando `y_compensation` al contacto real con el suelo o bloques.
  - **Adaptador y Compensación al Aterrizar (`GodotPlayerController`)**: Actualizado `_update_dynamic_jump_collider()` en [godot_player_controller.gd](file:///e:/www/Deeply/clone-ffcc/game/src/adapters/godot_player_controller.gd) con `@export var snap_y_on_tuck_restore: bool = true` para restaurar la cápsula sin hundimiento ni rebote al tocar `ground_y`.
  - **Suite de Pruebas**: [test_jump_collider_and_landing_sync.gd](file:///e:/www/Deeply/clone-ffcc/game/tests/unit/test_jump_collider_and_landing_sync.gd) (`5/5` escenarios pasando; `394/395` totales en `.\test.cmd`, con 1 fallo preexistente en `stage_01_movement.tscn`).
- [x] `94-showroom-camera-modes-and-hud-hide` (**Completado**): **Modos de Cámara por Gatillos y Ocultación de HUD en Showroom**:
  - **5 Modos de Cámara (`OrbitInspectionCameraCore`)**: Añadido `CameraMode` (`FREE`, `PROFILE_RIGHT`, `FRONT`, `PROFILE_LEFT`, `BACK`) con `cycle_mode()`, `set_mode()` e `is_free_mode()` en [orbit_inspection_camera_core.gd](file:///e:/www/Deeply/clone-ffcc/game/src/core/camera/orbit_inspection_camera_core.gd), bloqueando la órbita manual en modos fijos pero conservando el zoom.
  - **Gatillos `LT/RT`, Bloqueo en Centro y HUD Oculto (`AnimationShowroomLevel`)**: En [animation_showroom_level.gd](file:///e:/www/Deeply/clone-ffcc/game/src/scenes/showroom/animation_showroom_level.gd), el cambio de modo se controla con `LT` / `RT` (con histéresis de flanco) y `[` / `]`; en modos no libres el jugador queda centrado en `(0, y, 0)` con `lock_horizontal_movement = true`. Ocultados `ModelBadgePanel` y `AdaptiveFooterPanel` por defecto (`show_hud = false`) manteniendo el menú `ESC`.
  - **Suite de Pruebas**: [test_orbit_inspection_camera.gd](file:///e:/www/Deeply/clone-ffcc/game/tests/unit/test_orbit_inspection_camera.gd) y [test_animation_showroom.gd](file:///e:/www/Deeply/clone-ffcc/game/tests/unit/test_animation_showroom.gd) (`397/398` totales en `.\test.cmd`).
- [x] `95-dynamic-rig-foot-grounding-jump-land` (**Completado**): **Alineación Dinámica de Pies al Suelo por Rig en Salto y Aterrizaje**:
  - **Evaluación Cinemática Síncrona (`GodotCharacterVisualAdapter`)**: Añadidos `_compute_animation_min_foot_y(...)` y `_ground_animation_hips_to_idle_feet(...)` en [godot_character_visual_adapter.gd](file:///e:/www/Deeply/clone-ffcc/game/src/adapters/godot_character_visual_adapter.gd) para medir dinámicamente sobre el `Skeleton3D` de cada personaje la altura mínima de sus pies en `Idle` (`idle_foot_y`) y re-anclar verticalmente `Hips` en `Durazno_Jump`, `Durazno_Land`, `Annia_Jump` y `Annia_Land`.
  - **Resultado Medido en Durazno**: Los pies en `Durazno_Jump` pasan de `+0.61 m` a `+0.02–0.04 m` en despegue/aterrizaje (con flexión aérea natural de `+0.29 m` en el punto medio) y `Durazno_Land` apoya en `+0.028 m` (vs `Idle` `+0.0315 m`).
  - **Suite de Pruebas**: [test_jump_collider_and_landing_sync.gd](file:///e:/www/Deeply/clone-ffcc/game/tests/unit/test_jump_collider_and_landing_sync.gd) (`398/399` totales en `.\test.cmd`, con 1 fallo preexistente en `stage_01_movement.tscn`).
- [x] `96-global-session-settings-and-hub-parity` (**Completado**): **Unificación de Configuración Global de Sesión y Paridad con el HUB**:
  - **Fix de Escala de Pixelado (`tutorial_level.gd` y `forest_level.gd`)**: Añadido `set_pixel_scale(factor)` en [tutorial_level.gd](file:///e:/www/Deeply/clone-ffcc/game/levels/tutorial/tutorial_level.gd) y corregida la llamada inicial para pasar el factor de `PlayerSessionCore` en lugar de usarlo como índice (`2x → 3x`).
  - **Velocidad Base Unificada (`4.5 m/s`)**: Alineada la velocidad por defecto a `4.5 m/s` en [player_locomotion_config.gd](file:///e:/www/Deeply/clone-ffcc/game/src/core/locomotion/player_locomotion_config.gd), [godot_player_controller.gd](file:///e:/www/Deeply/clone-ffcc/game/src/adapters/godot_player_controller.gd), [forest_level.gd](file:///e:/www/Deeply/clone-ffcc/game/levels/forest/forest_level.gd) y [animation_showroom_level.gd](file:///e:/www/Deeply/clone-ffcc/game/src/scenes/showroom/animation_showroom_level.gd), manteniendo el salto métrico Cyclops (`1.20 m`).
  - **Persistencia del Menú START y Overrides Aislados (`PlayerSessionCore`)**: Ampliado [player_session_core.gd](file:///e:/www/Deeply/clone-ffcc/game/src/core/player/player_session_core.gd) con `apply_to_start_menu()` y `sync_from_start_menu()` para persistir `360°/8-Dir`, `Giro Suave`, `15/60 FPS`, `Glifo`, `Hitbox` y `Telemetría` entre mapas; añadido `@export var override_global_settings: bool = false` en `forest_level.gd` para permitir overrides locales sin contaminar la sesión global.
  - **Suite de Pruebas**: [test_global_session_parity.gd](file:///e:/www/Deeply/clone-ffcc/game/tests/unit/test_global_session_parity.gd) y [test_player_session_core.gd](file:///e:/www/Deeply/clone-ffcc/game/tests/unit/test_player_session_core.gd) (`403/404` totales en `.\test.cmd`, con 1 fallo preexistente en `stage_01_movement.tscn`).

### Guía Rápida: Cómo Editar o Crear un Stage en Godot
1. **Abrir o Duplicar Escena**: Abrir cualquier mapa en `res://levels/tutorial/stage_*.tscn`.
2. **Nodo Raíz (`StageMapRoot`)**: Configura en el Inspector el `stage_title`, `objective_text`, color de suelo y `challenge_type` (`NONE`, `REACH_ZONE`, `DEFEAT_ENEMIES`, `OPEN_CHEST_AND_LOOT`, `SOLVE_PUZZLES`, `CAST_ON_ALTAR`).
3. **Colocar Marcadores**:
   - `FloorAreaMarker`: Arrastra y dimensiona `size_xz`. Varios suelos forman salas con forma de L o T.
   - `WallMarker`: Delimita muros perimetrales o esquinas.
   - `PlayerSpawnMarker`: Coloca el spawn `ENTRY` (llegada Sur) y `RETURN` (llegada Norte).
   - `GateMarker`: Configura `side = NORTH` o `SOUTH`.
   - `CombatTargetMarker` / `CarryableMarker` / `WeightSwitchMarker` / `CrystalPedestalMarker` / `MagicAltarMarker`: Coloca entidades en la vista 3D. Cada marcador genera una ayuda visual translúcida solo visible en el editor.
4. **Decoración Libre**: Todo nodo colocado bajo el hijo `Decor` (marcos de puerta, faldones de roca, antorchas) se transfiere automáticamente a `LevelDecor` con shader retro NDS.
5. **Secuencia**: Agrega la escena al recurso `res://levels/tutorial/tutorial_dungeon.tres`.

### Roadmap Planificado (Hacia el Vertical Slice)
- `30-retro-vfx-impacts-and-magic`: **Biblioteca de Efectos Visuales e Impactos Retro (`VFX`)**:
  - Pipeline de importación y optimización de flipbooks/spritesheets (`assets/VFX/`): chispas (`Sparks`), proyectiles (`Fireball1`, `EnergyBall`), impactos melee (`Effect_SmallHit`, `Effect_BigHit`, `Effect_BloodImpact`), aura de carga (`Effect_Charged`) y efectos de loot (`Effect_PuffAndStars`).
  - Sustitución e integración en el combate melee (combos 1-2-3 y spin attack), hechizos de `MagicCasterCore` y cofres del Test Arena.
  - Escena sandbox de galería VFX para disparo y ajuste interactivo de cada efecto mediante teclado y gamepad.
- `30-character-archetypes-import`: **Arquetipos de Personajes y Modelos Adicionales (`characters`)**:
  - Importación y adaptación al pipeline visual retro NDS (`retro_nds.gdshader` con `filter_nearest`) de `Child` (aldeano/clavat base) y `Vivi` (arquetipo Mago Negro / aliado Yuke).
  - Configuración de esqueletos, sockets de manos y compatibilidad con `CharacterVisualCore` (animación stepped a 15 FPS y sombras blob).
  - Escena showroom para inspección 3D de poses, escalas y fidelidad visual comparativa con el Clavat Knight.
- `31-party-system-and-ally-ai`: **Sistema de Party y Compañeros IA**:
  - Orquestación de grupo (1 Jugador + Aliados IA con alternancia de líder en caliente `[L]`/`[R]` usando a Clavat y Vivi).
  - Navegación en formación, combate coordinado, transporte colaborativo y *Spell Stacking* cooperativo con los nuevos proyectiles y efectos VFX.
- `32-dungeon-bestiary-and-enemies`: **Bestiario y Monstruos de Mazmorra**:
  - Arquetipos de monstruos (Goblin Melee, Goblin Mago, Esqueleto con Escudo) con máquina de estados desacoplada (`EnemyAICore`).
- `33-peaceful-village-and-commerce`: **Aldea / Hub Tranquilo y Comercio**:
  - Escena de la Aldea con NPCs (`DialogueCore`), Tienda de consumibles y Forja de armamento (`ShopCore` / `BlacksmithCore`).
- `34-crystal-dungeon-and-giant-boss`: **Mazmorra de Ruinas y Jefe Gigante**:
  - Nivel completo de mazmorra con puzzles de Llave de Cristal y combate de cierre contra el Golem Gigante con hitboxes segmentadas.
