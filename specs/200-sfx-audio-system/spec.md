# Especificación: Sistema de Audio Retro NDS (SFX y BGM Básico)

- **ID**: `200-sfx-audio-system`
- **Estado**: Aprobado
- **Fecha**: 2026-12-09

## 1. Objetivo y Resumen
Implementar la base del sistema de audio desacoplado bajo arquitectura **Clean Core** (`RefCounted` + Puertos + Adaptador Godot) enfocada inicialmente en la **mazmorra (`poc_dungeon`)**: reproducción básica de la música de mazmorra (`BGM12dungeon1.wav`) y efectos de sonido (**SFX**) relativos a las **interacciones de mazmorra y puzzles** (levantar/lanzar objetos, empujar cajas, placas de peso, receptores elementales, fuente nácar, apertura de rejas/puertas, recoger loot, portal y diálogo), manteniendo el estilo portátil **2D no posicional de Nintendo DS**, control de volumen en el menú de configuración, variación de *pitch* y protección contra saturación de voces. El catálogo queda extensible para sumar combate, magia, UI y el resto de pistas BGM en iteraciones posteriores.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Audio 2D estilo NDS):** Todos los SFX (mundo y UI) y BGM se reproducen de forma global no posicional (`AudioStreamPlayer` 2D), sin atenuación 3D, replicando la experiencia acústica de portátil NDS.
- **RN-02 (Buses de Audio):** El sistema organiza la salida en 3 buses jerárquicos: `Master`, `SFX` (hija de `Master`) y `BGM` (hija de `Master`).
- **RN-03 (Catálogo por ID y Resiliencia ante Assets Faltantes):** Toda solicitud de reproducción desde Core o Adaptadores usa un identificador lógico (ej. `sfx_box_push`, `sfx_loot_pickup`, `bgm_dungeon`). El adaptador resuelve la ruta esperada en `game/assets/audio/sfx/` o `game/assets/audio/bgm/`; si el archivo `.wav`/`.ogg` no existe aún en disco, el sistema ejecuta un *no-op* seguro sin lanzar errores ni detener la ejecución.
- **RN-04 (Variación de Pitch y Game Feel):** Los SFX de interacción repetitivos (empujar caja, recoger loot, blips de diálogo, levantar/lanzar) soportan variación aleatoria de *pitch* configurable por evento (rango por defecto `0.92–1.08`), mientras que eventos puntuales o críticos pueden conservar *pitch* fijo (`1.0`).
- **RN-05 (Límite de Polifonía y Cooldown):** Para evitar saturación de audio en combates múltiples o pulsaciones rápidas, el Core aplica un *cooldown* mínimo por `sfx_id` (ej. `40–60 ms` en impactos/pasos) y un tope máximo de voces SFX simultáneas en el pool (ej. `16` voces, reciclando la más antigua si se excede).
- **RN-06 (Reproducción Básica de BGM de Mazmorra):** El sistema soporta reproducción en loop de `bgm_dungeon` (`OLDBGM17cave3.wav`) mediante `play_bgm(bgm_id)` y `stop_bgm()`, evitando reiniciar la pista si ya está sonando al cambiar entre stages de la misma mazmorra. El catálogo de BGM queda preparado para registrar `bgm_town`, `bgm_castle` y `bgm_adventure` en iteraciones futuras.
- **RN-07 (Controles de Volumen en Menú de Configuración):** `GodotClassicConfigMenuAdapter` (y su respaldo en Core) expone controles de volumen independientes para `Master`, `SFX` y `BGM` (rango `0%–100%` en pasos de `10%`, mapeados a decibelios en `AudioServer`), persistiendo durante la sesión y aplicándose en tiempo real.
- **RN-08 (Aislamiento Clean Core y Modo Headless):** La lógica de catálogo, cooldown, polifonía, estado de BGM actual y cálculo de volumen vive en `game/src/core/audio/` sin dependencias de `SceneTree` ni `AudioServer`. En tests headless (`.\test.cmd`), el Core se valida con un `FakeAudioPort`.

## 3. Catálogo Inicial de Eventos de Audio (Alcance Mazmorra e Interacciones)

### 3.1 SFX de Interacción, Puzzles, Loot y Diálogo
- **Lift & Carry:** `sfx_lift_object`, `sfx_throw_object`
- **Cajas y Placas:** `sfx_box_push`, `sfx_plate_press`, `sfx_plate_release`
- **Puzzles Elementales y Puertas:** `sfx_receptor_activate`, `sfx_fountain_heal`, `sfx_gate_open`
- **Loot, Portal y Diálogo:** `sfx_loot_pickup`, `sfx_portal_enter`, `sfx_dialogue_blip`

### 3.2 BGM Inicial
- `bgm_dungeon` → `OLDBGM17cave3.wav` (Mazmorra `poc_dungeon` / stages)

## 4. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Reproducción de SFX de interacción con variación de pitch y cooldown
- **Dado** un evento de interacción `sfx_box_push` con variación de pitch habilitada (`0.92–1.08`) y cooldown de `60 ms`
- **Cuando** se solicita reproducir `sfx_box_push` dos veces seguidas en `10 ms`
- **Entonces** solo se emite una reproducción hacia el puerto de audio con un `pitch_scale` dentro de `[0.92, 1.08]`, ignorando la segunda por cooldown.

### Escenario 2: Resiliencia ante archivo de audio faltante
- **Dado** un `sfx_id` registrado en el catálogo cuyo archivo `.wav`/`.ogg` no existe en `game/assets/audio/sfx/`
- **Cuando** el gameplay dispara dicho evento
- **Entonces** el adaptador omite la reproducción silenciosamente (*no-op*) sin generar errores fatales ni interrumpir el gameplay.

### Escenario 3: Control de volumen en menú de configuración
- **Dado** el usuario en el menú de configuración (`GodotClassicConfigMenuAdapter`)
- **Cuando** ajusta el volumen `SFX` de `100%` a `50%` y `BGM` a `0%`
- **Entonces** el Core actualiza los niveles normalizados y el adaptador aplica la conversión a dB en los buses `SFX` y `BGM` de `AudioServer` (silenciando `BGM` en `0%`).

### Escenario 4: Continuidad de BGM entre stages de una misma mazmorra
- **Dado** que `bgm_dungeon` ya se está reproduciendo en `stage_01`
- **Cuando** el jugador cruza el portal hacia `stage_02` de la misma mazmorra que también solicita `bgm_dungeon`
- **Entonces** el sistema mantiene la reproducción continua sin reiniciar la pista desde el inicio.

## 5. Casos Borde y Manejo de Errores
- **ID desconocido:** Si se solicita un `sfx_id` o `bgm_id` no registrado, se ignora de forma segura con advertencia opcional en debug.
- **Saturación de pool:** Si las `16` voces de `AudioStreamPlayer` están ocupadas simultáneamente, se reutiliza el reproductor más antiguo en lugar de crear nodos ilimitados.
- **Volumen `0%`:** Un volumen de `0.0` debe mutear el bus o fijar `-80.0 dB` (evitando `log(0)` / `-INF` inválido).
- **Entorno Headless / CI:** En `.\test.cmd` sin dispositivo de audio físico, las pruebas de Core operan exclusivamente contra `FakeAudioPort` sin depender de drivers de sonido del SO.

## 6. Fuera de Alcance (Out of Scope)
- Audio espacial 3D (`AudioStreamPlayer3D`), oclusión acústica o reverberación por sala.
- SFX de locomoción, combate melee, magia, jefe Wyvern y navegación de UI (se añadirán en iteraciones posteriores sobre esta misma base).
- Pistas BGM fuera de la mazmorra (`bgm_town`, `bgm_castle`, `bgm_adventure`).
- Crossfades complejos multi-pista o música dinámica por capas (stems).
- Descarga automática de packs externos por script (los archivos `.wav`/`.ogg` de SFX se copian manualmente a `game/assets/audio/sfx/`, mientras que `BGM12dungeon1.wav` se integrará en `game/assets/audio/bgm/`).
