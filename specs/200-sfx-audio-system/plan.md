# Plan Técnico: Sistema de Audio Retro NDS (Mazmorra e Interacciones)

- **Spec Asociada**: `specs/200-sfx-audio-system/spec.md`
- **Fecha**: 2026-06-09

## 1. Arquitectura y Diseño de Solución
Se sigue la arquitectura **Clean Core (Hexagonal)** del proyecto:
1. **Capa Core (`game/src/core/audio/`):**
   - `AudioPort`: contrato puro `RefCounted` que abstrae la reproducción 2D de SFX, BGM y control de volumen de buses.
   - `AudioCatalogCore`: catálogo declarativo con las definiciones de los 11 SFX de interacción y `bgm_dungeon` (`BGM12dungeon1.wav`), incluyendo rutas en `res://assets/audio/`, *cooldown* mínimo, rango de *pitch* y volumen base en dB.
   - `AudioDirectorCore`: máquina de estado pura que valida el catálogo, aplica *cooldown* por `sfx_id`, calcula *pitch* aleatorio en `[pitch_min, pitch_max]`, evita reiniciar `bgm_dungeon` si ya está activo, y convierte porcentajes de volumen (`0–100%`) a decibelios (`-80.0` a `0.0 dB`).
2. **Persistencia de Sesión (`PlayerSessionCore`):**
   - Almacena `_master_volume_pct`, `_sfx_volume_pct` y `_bgm_volume_pct` (por defecto `100`) para mantener las preferencias entre escenas y stages.
3. **Capa Adaptador (`game/src/adapters/audio/`):**
   - `GodotAudioAdapter` (`Node` + implementa `AudioPort` vía wrapper/delegación): crea y gestiona un pool fijo de `16` `AudioStreamPlayer` (2D, bus `SFX`, reciclaje round-robin del más antiguo) y `1` `AudioStreamPlayer` (2D, bus `BGM`).
   - Asegura la existencia de los buses `SFX` y `BGM` bajo `Master` en `AudioServer` (complementado con `game/default_bus_layout.tres`).
   - Carga streams bajo demanda con caché; si un archivo `.wav`/`.ogg` no existe en disco (`not ResourceLoader.exists(path)`), ejecuta un *no-op* seguro sin errores.
   - Para `AudioStreamWAV` de BGM, habilita `loop_mode = AudioStreamWAV.LOOP_FORWARD` en caso de que no venga preconfigurado en `.import`.
4. **Integración en Bootstrap, Menú y Mazmorra:**
   - `GodotLevelGameplayBootstrap` instancia/hospeda `GodotAudioAdapter` + `AudioDirectorCore`, sincroniza los volúmenes desde `PlayerSessionCore` al iniciar y cuando `preferences_changed` se dispara.
   - `GodotPauseMenuHost` añade las filas `Volumen General`, `Volumen SFX` y `Volumen Música` en `_rebuild_config_options()` (ajustando el conteo de opciones en `StartMenuCore`).
   - `PocDungeonLevel` reproduce `bgm_dungeon` al iniciar y conecta los eventos de portal, diálogo y loot; `GodotPuzzleOrchestrator` emite los SFX de Lift & Carry, cajas, placas, receptores elementales, fuente nácar y apertura de rejas.

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/audio/audio_port.gd` | Crear | Puerto `RefCounted` con firmas de reproducción SFX/BGM y buses |
| `game/src/core/audio/audio_catalog_core.gd` | Crear | Catálogo de IDs, rutas, cooldowns y rangos de pitch |
| `game/src/core/audio/audio_director_core.gd` | Crear | Lógica pura de cooldown, pitch, estado BGM y conversión dB |
| `game/src/core/player/player_session_core.gd` | Modificar | Guardar y exponer `_master_volume_pct`, `_sfx_volume_pct`, `_bgm_volume_pct` |
| `game/default_bus_layout.tres` | Crear | Layout de buses `Master`, `SFX` y `BGM` para Godot |
| `game/src/adapters/audio/godot_audio_adapter.gd` | Crear | Pool de 16 `AudioStreamPlayer` SFX + 1 BGM, caché y *no-op* seguro |
| `game/src/adapters/level/godot_level_gameplay_bootstrap.gd` | Modificar | Inicializar audio, exponer `play_sfx()`/`play_bgm()` y aplicar volúmenes |
| `game/src/adapters/ui/godot_pause_menu_host.gd` | Modificar | Añadir controles `Master`, `SFX` y `BGM` al menú de configuración |
| `game/src/adapters/interaction/godot_puzzle_orchestrator.gd` | Modificar | Disparar SFX de Lift & Carry, cajas, placas, receptores, fuente y rejas |
| `game/levels/poc_dungeon/poc_dungeon_level.gd` | Modificar | Iniciar `bgm_dungeon` y disparar SFX de portal, diálogo y loot |
| `game/assets/audio/bgm/BGM12dungeon1.wav` | Copiar | Pista BGM de mazmorra desde `C:\Users\alexa\Music\coralbone - music` |
| `game/tests/fakes/fake_audio_port.gd` | Crear | Doble de prueba que registra llamadas SFX, BGM y volúmenes |
| `game/tests/unit/test_audio_system_core.gd` | Crear | Suite unitaria de `AudioDirectorCore`, catálogo, cooldown, BGM y dB |
| `docs/contexto_proyecto.md` | Modificar | Registrar el subsistema de Audio en la Matriz Canónica $O(1)$ |

## 3. Contratos, Modelos e Interfaces
- `AudioPort`:
  - `play_sfx(sfx_id: String, pitch_scale: float = 1.0, volume_db: float = 0.0) -> void`
  - `play_bgm(bgm_id: String, volume_db: float = 0.0) -> void`
  - `stop_bgm() -> void`
  - `set_bus_volume_db(bus_name: String, volume_db: float) -> void`
- `AudioDirectorCore`:
  - `play_sfx(sfx_id: String) -> bool`
  - `play_bgm(bgm_id: String) -> bool`
  - `stop_bgm() -> void`
  - `step(delta: float) -> void`
  - `set_bus_volume_pct(bus_name: String, pct: int) -> void`
  - `static func percent_to_db(pct: int) -> float`

## 4. Estrategia de Pruebas y Mocks (Obligatorio)
- **Mocks / Fakes requeridos:** `FakeAudioPort` (`game/tests/fakes/fake_audio_port.gd`) que implementa `AudioPort` almacenando `played_sfx: Array[Dictionary]`, `played_bgm: Array[String]`, `bgm_stopped_count: int` y `bus_volumes: Dictionary`.
- **Casos de prueba unitarios (`test_audio_system_core.gd`):**
  1. Validación de catálogo inicial (11 SFX de interacción + `bgm_dungeon`).
  2. Reproducción de SFX con variación de *pitch* dentro del rango `[0.92, 1.08]`.
  3. Bloqueo por *cooldown* ante disparos repetidos en `< cooldown_ms` y liberación tras avanzar `step(delta)`.
  4. Resiliencia ante `sfx_id` o `bgm_id` desconocido (retorna `false` sin error).
  5. Continuidad de BGM: llamar `play_bgm("bgm_dungeon")` dos veces consecutivas solo emite 1 llamada al puerto; `stop_bgm()` limpia el estado y permite reiniciar.
  6. Conversión de volumen `0% -> -80.0 dB`, `100% -> 0.0 dB`, `50% -> ~-6.02 dB` y clamp fuera de rango.
  7. Persistencia de volúmenes en `PlayerSessionCore`.
- **Verificación de regresión:** Ejecutar `.\test.cmd` completo (todos los tests existentes + nuevos en verde).

## 5. Riesgos y Consideraciones Técnicas
- **Peso de `BGM12dungeon1.wav` (~15.8 MB):** Para el vertical slice se copia directo en `game/assets/audio/bgm/BGM12dungeon1.wav`; en el futuro puede comprimirse a `.ogg` sin cambiar el código gracias al catálogo por ID.
- **Modo Headless (`.\test.cmd`):** Godot headless usa el driver `Dummy`; `GodotAudioAdapter` no debe fallar si `AudioServer` no tiene salida física, y los tests de Core usan `FakeAudioPort`.
- **Sincronización de `StartMenuCore`:** Al agregar 3 filas de volumen en `GodotPauseMenuHost`, actualizar `_start_menu_core.set_custom_options_count(_option_ids.size())` para evitar que el cursor quede bloqueado antes de las últimas filas.
