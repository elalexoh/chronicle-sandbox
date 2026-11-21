# Especificación: Unificación de Configuración Global de Sesión y Paridad con el HUB

- **ID**: `96-global-session-settings-and-hub-parity`
- **Estado**: Completado
- **Fecha**: 2026-11-19

## 1. Objetivo y Resumen
Corregir las inconsistencias de escala de pixelado, velocidad de movimiento y preferencias de control/visualización al viajar desde el **HUB Central** (`hub_level.tscn`) hacia cualquier otro mapa conectado (`tutorial_level.tscn`, `forest_level.tscn`, `hub_town_prototype.tscn`, `animation_showroom_level.tscn` y `main.tscn`).

El HUB actúa como **referencia canónica** de configuración base: todas las preferencias globales de sesión (`PlayerSessionCore`) y parámetros de locomoción base (`4.5 m/s`) deben aplicarse de forma idéntica en todos los mapas al instanciarse, permitiendo únicamente sobrescrituras locales explícitas mediante un flag `@export` (`override_global_settings`) sin contaminar la sesión global.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Escala de Pixelado Global Consistente)**:
  - `PlayerSessionCore.get_active_pixel_scale()` almacena y devuelve el **factor de escala** (`1, 2, 3, 4, 6, 8`; por defecto `2`).
  - Todo nivel con `SubViewportContainer` (`hub_level`, `tutorial_level`, `forest_level`) debe aplicar dicho factor usando `set_pixel_scale(factor)` (buscando el valor en `_pixel_scales`), **nunca** pasando el factor como índice a `set_pixel_scale_index()`.
  - Cambiar la escala de pixelado en cualquier mapa (mediante teclas numéricas o Menú START) actualiza `PlayerSessionCore` (salvo si el mapa tiene `override_global_settings = true`).
- **RN-02 (Velocidad y Cinemática Base Unificada a `4.5 m/s`)**:
  - La velocidad base de movimiento horizontal queda estandarizada en **`4.5 m/s`** (referencia actual del HUB y `player_character.tscn`) en `PlayerLocomotionConfig` (`move_step_fx32` equivalente o `move_speed = 4.5`), `GodotPlayerController`, `forest_level.gd` (`player_move_speed = 4.5`) y `animation_showroom_level.gd` (`player_move_speed = 4.5`).
  - El salto métrico base también queda alineado con `player_character.tscn` (`target_jump_height = 1.30 m`, `jump_time_to_apex = 0.30 s`, `jump_velocity ≈ 8.667 m/s`, `gravity ≈ 28.889 m/s²`), salvo que un test unitario o nivel con `override_global_settings = true` configure otros valores explícitamente.
- **RN-03 (Persistencia Global de Preferencias del Menú START)**:
  - `PlayerSessionCore` ampliará su estado global para almacenar las preferencias compartidas del Menú START:
    - `free_360_movement` (default `true`)
    - `camera_relative_axes` (default `true`)
    - `smooth_character_turn` (default `true`)
    - `stepped_15fps` (default `true`)
    - `glyph_visibility_mode` (default `0` / `XRAY_ON_TOP`)
    - `show_debug_hitbox` (default `false`)
    - `show_debug_telemetry` (default `false`)
  - Al abrir o inicializar cualquier mapa, `StartMenuCore` se sincroniza con `PlayerSessionCore`, y cada mapa aplica dichas preferencias al jugador (`_player`) y adaptadores en `_ready()` (incluido `hub_level.gd`).
  - Al modificar cualquiera de estas opciones en el Menú START de un mapa (sin `override_global_settings`), el cambio se persiste en `PlayerSessionCore`.
- **RN-04 (Precedencia de Overrides Locales sin Contaminación Global)**:
  - Los controladores de nivel con `@export` de configuración (`forest_level.gd`, etc.) incluirán `@export var override_global_settings: bool = false`.
  - Si `override_global_settings == false` (comportamiento por defecto): al iniciar `_ready()`, el mapa **ignora** sus valores `@export` locales de pixelado/cámara/locomoción y aplica los valores globales de `PlayerSessionCore` y el prefab base.
  - Si `override_global_settings == true`: el mapa aplica sus `@export` locales al instanciarse, **sin sobrescribir** `PlayerSessionCore`, preservando la sesión global intacta al regresar al HUB o viajar a otro mapa.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Transición de Pixelado del HUB a Stage 1 (Tutorial)
- **Dado** que el jugador inicia en `hub_level.tscn` con la escala de pixelado global en `2x` (`PlayerSessionCore.get_active_pixel_scale() == 2`).
- **Cuando** viaja por el portal hacia `tutorial_level.tscn` (Stage 1).
- **Entonces** `tutorial_level` configura `SubViewportContainer.stretch_shrink = 2` (`2x`) y `PlayerSessionCore.get_active_pixel_scale()` permanece en `2` (no sube a `3x`).

### Escenario 2: Paridad de Velocidad entre HUB, Tutorial, Bosque, Showroom y Main
- **Dado** que el jugador se mueve en el HUB, en Stage 1 del Tutorial, en el Bosque o en `main.tscn`.
- **Cuando** se instancia el personaje sin `override_global_settings`.
- **Entonces** `player.move_speed` y `player.get_locomotion_config().move_speed` son exactamente `4.5` en todos los mapas.

### Escenario 3: Persistencia de Preferencias del Menú START entre Mapas
- **Dado** que el jugador en el HUB abre el Menú START y cambia `Movimiento del Stick` a `8 Direcciones` y `Animación Clásica DS` a `60 FPS`.
- **Cuando** viaja hacia `tutorial_level.tscn` o `forest_level.tscn`.
- **Entonces** el nuevo mapa arranca con `quantize_8_directions = true` y `animation_fps = 60.0` reflejados tanto en el comportamiento del personaje como en el Menú START.

### Escenario 4: Override Local Aislado en ForestLevel
- **Dado** que `forest_level.tscn` tiene `override_global_settings = true`, `pixel_scale = SCALE_4X` y `player_move_speed = 6.0`.
- **Cuando** el jugador viaja desde el HUB (`2x`, `4.5 m/s`) al Bosque y luego regresa al HUB.
- **Entonces** en el Bosque se aplica `4x` y `6.0 m/s`, pero al regresar al HUB la sesión global sigue en `2x` y `4.5 m/s`.

## 4. Casos Borde y Manejo de Errores
- **Escala de pixelado inválida en `PlayerSessionCore`**: Si se pasa un factor fuera de `[1, 2, 3, 4, 6, 8]` (ej. `5` o `0`), `set_pixel_scale()` debe hacer fallback seguro a `2x` sin crashear.
- **Mapas sin `SubViewportContainer`** (`hub_town_prototype.tscn`, `animation_showroom_level.tscn`): No deben fallar al intentar sincronizar `PlayerSessionCore`; aplican el resto de preferencias globales (avatar, cámara si aplica, locomoción, opciones de menú) de forma segura.
- **Tests unitarios existentes de `PlayerLocomotionConfig`**: Deben revisarse y actualizarse si asumen `6.0` hardcoded o mantenerse alineados con `4.5 m/s` (`move_step_fx32 = 307` -> `(307/4096)*60 ≈ 4.497` o `move_speed = 4.5` explícito).

## 5. Fuera de Alcance (Out of Scope)
- Añadir `SubViewportContainer` a escenas que actualmente no lo usan (`hub_town_prototype.tscn`, `animation_showroom_level.tscn`, `main.tscn`).
- Persistencia en disco (`.cfg` / `ConfigFile`) entre cierres completos del juego; la sesión vive en memoria durante la ejecución (`PlayerSessionCore`).
- Persistencia de inventario/HP entre escenas (pertenece a un futuro sistema de Save/Party).
