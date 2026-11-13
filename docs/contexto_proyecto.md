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
   - **Core 100% Libre de Addons Externos**: Ningún addon visual o de terceros se acopla a `game/src/core/`, garantizando la ejecución pura y rápida de `.\test.cmd` en modo headless.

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
  - **Suite de Pruebas**: 10 suites unitarias/integración con `91/91` tests pasando en verde mediante `.\test.cmd`.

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
- `12-party-ai-and-enemies`: Sistema de Party (1 Jugador + Compañeros IA con cambio de líder `[L]/[R]`) y arquetipos de monstruos para la mazmorra.
- `13-vertical-slice-village-dungeon-boss`: Integración de la Aldea (tienda/forja), la Mazmorra de Ruinas/Cristal (puzzles + combate) y el Jefe Gigante con puntos débiles.
