# Especificación: IA de Horda, Drops de XP/Fragmentos, Level-Up Roguelike y Game Feel

- **ID**: `102-horde-ai-xp-roguelike-feel`
- **Estado**: Aprobado
- **Fecha**: 2026-12-02

## 1. Objetivo y Resumen
Transformar el combate de la Arena Mágica (`TestArena.tscn`) en un bucle fluido estilo *Vampire Survivors* + *Roguelike*:
- Los enemigos persiguen activamente a Durazno desde cualquier punto de la arena (`aggro_radius` y `leash_radius` globales) con **steering Seek + Separation** para rodear sin apilarse ni trabarse.
- Densidad de horda de **18 a 35 enemigos activos** generados en lotes de 2–4 cada `0.6s`.
- Al morir, los enemigos de oleada sueltan **únicamente gemas de XP / Fragmentos de Hechizo** (sin Guiles ni Pociones) con rebote inicial e **imán acelerado** hacia Durazno.
- Al llenar la barra de XP, el juego hace una pausa limpia y muestra **1 de 3 mejoras instantáneas** aleatorias (estadísticas o cartas nuevas para el mazo).
- **Game Feel**: *hit flash* blanco, *knockback* escalado por peso del arquetipo y micro-hitstop solo en impactos pesados o de `TRIGGER` (sin frenar ráfagas rápidas).

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (IA de Horda — Seek + Separation):**
  - `EnemyBestiaryCatalog.build_horde_ai_config(archetype_id)` asigna `aggro_radius = 999.0`, `leash_radius = 999.0` y `windup_sec` ágil (`0.22s–0.35s`) para eliminar pausas torpes.
  - `HordeSteeringCore` (`RefCounted`) calcula el vector de separación entre enemigos cercanos dentro de `separation_radius` para que se abran en abanico alrededor de Durazno.
- **RN-02 (Densidad de Oleada):**
  - `MagicArenaWaveCore` escala `max_active_enemies` de `18` (oleada 1) hasta `35` en oleadas superiores, con `spawn_interval_sec = 0.6` y lotes de `2–4` enemigos.
- **RN-03 (Drops Exclusivos de XP/Fragmentos + Level-Up 1 de 3):**
  - En modo arena mágica (`suppress_standard_loot = true`), `GodotCombatArenaAdapter` no genera Guiles ni Pociones.
  - `XpShardDrop3D` salta al morir el enemigo y se acelera exponencialmente hacia Durazno al entrar en `magnet_radius`.
  - `SpellRoguelikeProgressionCore` (`RefCounted`) acumula XP/Fragmentos y, al subir de nivel, genera **3 opciones únicas** de mejora que modifican `SpellDeckTuning` o añaden cartas al mazo al ser elegidas.
- **RN-04 (Game Feel Selectivo):**
  - Todo impacto de proyectil aplica *hit flash* blanco y *knockback* según el peso (`knockback_multiplier`).
  - Solo impactos pesados (`damage >= 25.0`) o disparos de `TRIGGER` aplican micro-hitstop (`~20-35ms`) para no entrecortar ráfagas rápidas.

## 3. Escenarios y Criterios de Aceptación
- **Escenario 1:** Un enemigo generado a `10m` de Durazno entra inmediatamente en persecución (`CHASE`) sin quedarse en `IDLE`.
- **Escenario 2:** Dos enemigos en la misma posición reciben un vector de separación opuesto de `HordeSteeringCore`.
- **Escenario 3:** Al recolectar suficiente XP en `SpellRoguelikeProgressionCore`, sube de nivel, devuelve 3 opciones únicas y al aplicar una actualiza `SpellDeckTuning`.

## 4. Casos Borde
- Si el jugador ya tiene todas las cartas activas, las opciones de mejora priorizan multiplicadores (`Daño`, `Multicast`, `Velocidad`, `Rebote`, `Radio de Imán`).
- Si la UI de Level-Up está abierta, el timer de oleada y el movimiento del jugador permanecen pausados hasta elegir una opción.
