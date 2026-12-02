# Auditoría de Deuda Técnica y Estabilización de Pruebas (`clone-ffcc`)

**Fecha de Auditoría:** 2026-11-25  
**Alcance:** `game/src/core/`, `game/src/adapters/`, `game/src/scenes/`, `game/levels/`, `test.cmd` y `docs/contexto_proyecto.md`  
**Criterios:** Constitución y Matriz Canónica en `docs/contexto_proyecto.md`, reglas en `.agents/AGENTS.md` (SDD, Scene-Agnostic Gameplay, Editor-First `@tool`, Tipado Estático Estricto, Clean CLI).

---

## 1. Línea Base de Pruebas (`.\test.cmd`)

### Resultado de Ejecución
Al ejecutar `.\test.cmd` sobre el estado actual del repositorio:

```text
--------------------------------------------------
Resumen: 481 ejecutados | 481 exitosos | 0 fallidos
--------------------------------------------------
```

- **Estado:** Los **481/481** tests unitarios y de integración pasan en verde (`0` fallos funcionales en `stage_02` o `forest_level` Wyvern).
- **Observación Crítica:** Aunque las aserciones pasan, la ejecución headless de `.\test.cmd` emite **errores de runtime en consola** (`ERROR:`) y presenta una **condición de carrera en `test.cmd`** (detallados en el hallazgo **P0-3**).

---

## 2. Resumen Ejecutivo de Hallazgos

| Severidad | Cantidad | Temas Principales |
| :--- | :---: | :--- |
| **P0 (Crítico)** | 3 | Duplicación masiva de cableado jugador/menú/magia/party entre escenas; God-Objects de hasta 3,423 líneas; errores de runtime en tests headless y carrera en `test.cmd`. |
| **P1 (Alto)** | 4 | Falta de `@tool` y hardcodeo en `HubTownPrototype`; catálogos de modelos obsoletos en `ForestLevel` y Showroom; mutación de campos privados; entradas desactualizadas en `docs/contexto_proyecto.md`. |
| **P2 (Medio)** | 2 | Sombreo de variables y lambdas sin tipo de retorno; constantes de rutas de escenas duplicadas en cada nivel. |

---

## 3. Hallazgos Detallados y Recomendaciones SDD

### P0-1: Duplicación de Cableado de Jugador, Menús, Party, Magia y Pixelado entre Escenas (Violación de *Scene-Agnostic Gameplay*)

Cada controlador de nivel reimplementa manualmente el ciclo de creación, centrado, navegación por input y sincronización del menú `START`, `GodotClassicConfigMenuAdapter`, `GodotFfPauseMenuAdapter`, `GodotPartyOrchestrator`, `GodotMagicSystemOrchestrator`, `GodotScreenTransitionAdapter` y la escala de pixelado (`_pixel_scales`):

- `game/levels/tutorial/tutorial_level.gd`: `L53-L73`, `L154-L234`, `L554-L620`
- `game/levels/hub/hub_level.gd`: `L51-L82`, `L535-L690`
- `game/levels/hub_town_prototype/hub_town_prototype.gd`: `L27-L40`, `L191-L250`, `L330-L445`
- `game/levels/forest/forest_level.gd`: `L753-L900`
- `game/src/scenes/main.gd`: `L105-L200`
- `game/src/scenes/showroom/animation_showroom_level.gd`: `L172-L180`, `L691-L770`

**Divergencias y bugs concretos causados por esta duplicación:**
1. **Tamaño de ventana inconsistente:** `hub_town_prototype.gd` (`L217-L220`) usa `560×360` (`offset_left = -280.0`, `offset_right = 280.0`), mientras que `tutorial_level.gd` (`L584-L590`) y `hub_level.gd` (`L552-L558`) usan `680×420`.
2. **Doble polling de input en `main.gd`:** `main.gd` (`L185-L187`) continúa llamando manualmente a `player.get_input_adapter().poll_frame()` en `_physics_process()`, bug ya erradicado en `tutorial_level.gd` (Spec 72).
3. **Lectura directa de `Input` en Showroom:** `animation_showroom_level.gd` (`L738-L750`) lee `Input.get_joy_axis(0, ...)` directamente en lugar de delegar en `GodotPlayerInputAdapter` / `PlayerInputPort`.
4. **Menú sin envoltorio uniforme en `forest_level.gd`:** `forest_level.gd` (`L863-L875`) asigna `GodotClassicConfigMenuAdapter` directo a `_start_menu_panel`, distinto al patrón `PanelContainer` usado en Tutorial/Hub.

**Recomendación SDD (`specs/<NN>-universal-level-gameplay-orchestrator/`):**
- Crear un adaptador compartido `GodotLevelGameplayBootstrap` (y `GodotPauseMenuHost`) en `game/src/adapters/level/` que encapsule el ciclo completo de Menú START, Party, Magia, Transición de Pantalla, Pixelado y `_unhandled_input()`.
- Migrar los 5 niveles y `main.gd` para instanciar o componer este orquestador con parámetros declarativos (`allow_magic`, `return_scene_path`, `available_config_options`).

---

### P0-2: God-Objects de Gran Tamaño en Adaptadores y Niveles

Cuatro scripts concentran múltiples responsabilidades no relacionadas, dificultando la auditoría y aumentando el riesgo de regresiones:

1. `game/src/adapters/godot_character_visual_adapter.gd` (**3,423 líneas**): Combina carga de `.glb`/`.fbx`, retargeting de `Skeleton3D` Mixamo, recorte y *foot-grounding* de animaciones, generación procedural de espada/escudo/casco, cinta de estela (`SwordRibbonTrailMesh`), VFX de carga, partículas de pasto/viento/impacto, silueta X-Ray, *Blob Shadow* y preview de editor.
2. `game/levels/forest/forest_level.gd` (**1,731 líneas**): Combina presets de colorimetría, parches de pasto seco, sombras de nubes, colisiones procedurales de árboles/rocas, cableado de `WyvernBoss`, HUD personalizado, menú modal, party y magia.
3. `game/src/adapters/godot_combat_arena_adapter.gd` (**1,681 líneas**): Combina gestión de enemigos/targets 3D, drops de loot, números de daño flotantes, puzzles de mazmorra (interruptores, pedestales, rejas), objetos cargables y puentes de feedback mágico.
4. `game/src/adapters/godot_player_controller.gd` (**1,430 líneas**): Mezcla locomoción, combate, knockback/i-frames, collider dinámico de salto, sincronización de dock de animación y 5 grupos de `@export`.

**Recomendación SDD (`specs/<NN-modular-visual-and-forest-adapters>/`):**
- Dividir `GodotCharacterVisualAdapter` en sub-adaptadores especializados (`GodotRigAndAnimationLoader`, `GodotCombatVfxAdapter`, `GodotGrassReactionVfx`, `GodotBlobShadowAdapter`) coordinados por una fachada ligera.
- Extraer `ForestEnvironmentController` desde `ForestLevel` para aislar la lógica visual/climática del controlador de escena.

---

### P0-3: Errores de Runtime (`ERROR:`) en Suite Headless y Condición de Carrera en `test.cmd`

1. **Partículas reiniciadas fuera del `SceneTree`:** En `game/src/adapters/godot_character_visual_adapter.gd` (`L2790-L2792`), `trigger_grass_wind_gust()` llama a `_grass_wind_puff_particles.restart()` sin verificar `is_inside_tree()` (a diferencia de `L2636`, `L2645`, `L2654`), generando múltiples `ERROR: Condition "!is_inside_tree()" is true` en `test_grass_wind_gust_effects.gd`.
2. **Lectura de parámetro de shader sobre material nulo:** `game/src/adapters/godot_character_visual_adapter.gd` (`L1992` en `_attach_equipment_sockets`) dispara `ERROR: Parameter "material" is null` al ciclar modelos en `test_showroom_cycles_through_all_humanoid_models`.
3. **Acceso a `global_position` fuera del árbol en `HubTownPrototype`:** `game/levels/hub_town_prototype/hub_town_prototype.gd` (`L145`) evalúa `_player_spawn.global_position` sin comprobar `is_inside_tree()`, generando `ERROR: Condition "!is_inside_tree()" is true` en `test_hub_town_prototype.gd`.
4. **Colisión de archivo temporal en `test.cmd`:** `test.cmd` (`L47-L50`) redirige la salida a una ruta global única (`%TEMP%\clone_ffcc_test.log`), provocando `El proceso no tiene acceso al archivo porque está siendo utilizado por otro proceso` cuando se ejecutan dos instancias en paralelo (por ejemplo, en worktrees/swarms).

**Recomendación SDD (`specs/<NN-headless-error-cleanup>/`):**
- Añadir guardas `is_inside_tree()` y validación de material antes de invocar métodos de `Node3D`/`ShaderMaterial` en tests headless.
- Actualizar `test.cmd` para usar un nombre de log único por ejecución (p. ej. `%RANDOM%`) antes de `findstr` y `del`.

---

### P1-1: Violación de *Editor-First* (`@tool`) y Sobrescritura de Prefab en `HubTownPrototype`

- `game/levels/hub_town_prototype/hub_town_prototype.gd`:
  - `L1`: Carece de la anotación `@tool` (presente en `tutorial_level.gd`, `hub_level.gd` y `forest_level.gd`).
  - `L450`: `_physics_process(delta)` no está protegido con `if Engine.is_editor_hint(): return`.
  - `L164`: Llama a `_player.setup(null, 1.4, 0.35)`, sobrescribiendo parámetros del prefab `player_character.tscn`.

**Recomendación SDD:** Añadir `@tool`, guarda `Engine.is_editor_hint()` y eliminar el hardcodeo de cápsula en `HubTownPrototype`.

---

### P1-2: Catálogos de Modelos Obsoletos y Duplicados en `ForestLevel` y `AnimationShowroomLevel`

- `game/levels/forest/forest_level.gd` (`L46-L63`): Define `enum PlayerModelChoice` y `PRESET_MODEL_PATHS` incluyendo `KAYKIT_KNIGHT` y `SKELETON_WARRIOR`, modelos retirados del catálogo oficial en Spec 71 (`PlayerSessionCore.MODEL_CATALOG`).
- `game/src/scenes/showroom/animation_showroom_level.gd` (`L11-L47`): Mantiene `HUMANOID_MODELS` duplicado con `kaykit_knight.glb`, `kaykit_skeleton_warrior.glb` y `kaykit_skeleton_minion.glb`.

**Recomendación SDD:** Consumir directamente `PlayerSessionCore.get_catalog()` / `GodotPlayerController.CharacterPreset` como única fuente de verdad (SSOT).

---

### P1-3: Mutación Directa de Campos Privados de `StartMenuCore`

- `game/levels/hub_town_prototype/hub_town_prototype.gd` (`L405`, `L410`, `L415`, `L420`): Modifica directamente `_start_menu_core._free_360_movement`, `_start_menu_core._smooth_character_turn`, `_start_menu_core._stepped_15fps` y `_start_menu_core._show_debug_telemetry`, rompiendo la encapsulación de `StartMenuCore`.

**Recomendación SDD:** Exponer setters/toggles públicos en `StartMenuCore` y consumirlos exclusivamente a través del orquestador compartido.

---

### P1-4: Entradas Desactualizadas / Inconsistentes en `docs/contexto_proyecto.md`

- `docs/contexto_proyecto.md` (`L209` vs `L256`): La Matriz Canónica lista `lift_carry/dungeon_puzzle_core.gd` en `L209`, pero en `L256` referencia una ruta inexistente/inconsistente (`interaction/dungeon_puzzle_core.gd`).
- `docs/contexto_proyecto.md` (`L202-L260`): Falta entrada en la Matriz Canónica para `toon_hatching_sandbox_core.gd` (Spec 84, descrito en `L753` pero ausente en la tabla de navegación $O(1)$).
- `docs/contexto_proyecto.md` (`L115-L196`): El diagrama Mermaid aún presenta `TestArenaScene` (`main.gd`) como escena principal de entrada cuando el flujo actual pivota sobre `boot_selector.tscn` -> `hub_level.tscn`.

**Recomendación SDD:** Actualizar `docs/contexto_proyecto.md` al cerrar el siguiente hito de refactorización para mantener la arquitectura *Zero-Search* 100% verídica.

---

### P2-1: Sombreo de Variables, Alias Legacy y Lambdas sin Retorno Tipado

- `game/src/scenes/main.gd` (`L153`): `var player_ctrl: GodotPlayerController = ...` sombrea la variable homónima declarada en `L105`.
- `game/levels/hub/hub_level.gd` (`L17`): Mantiene constante alias legacy `PATH_INICIO_SCENE` (renombrada en Spec 70).
- `game/src/adapters/godot_character_visual_adapter.gd` (`L2785`): Lambda `func():` sin tipo de retorno explícito (`-> void`).

---

### P2-2: Constantes de Rutas de Escenas Duplicadas en Múltiples Niveles

- `PATH_HUB_SCENE`, `PATH_BOOT_SELECTOR` y `PATH_TUTORIAL_DUNGEON` están repetidas como constantes locales en `tutorial_level.gd` (`L9-L11`), `hub_level.gd` (`L14-L20`), `hub_town_prototype.gd` (`L7`) y `main.gd` (`L7`).

**Recomendación SDD:** Centralizar las rutas canónicas de escenas en `PlayerSessionCore` o en un recurso/constante compartida `SceneCatalog`.
