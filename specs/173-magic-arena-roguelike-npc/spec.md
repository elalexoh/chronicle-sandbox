# Especificación: NPC Mago Configurador, Casteo Libre y Arena Roguelike por Oleadas

- **ID**: `101-magic-arena-roguelike-npc`
- **Estado**: Aprobado
- **Fecha**: 2026-12-02

## 1. Objetivo y Resumen
Evolucionar la Arena Mágica (`TestArena.tscn`) a un MVP jugable estilo *Roguelike + Vampire Survivors* donde:
1. Un **NPC Mago** interactuable (`GodotNpcInteractable`) abre un menú de 2 pestañas para configurar en tiempo real:
   - **Pestaña 1 — Modo de Casteo:** alternar entre *Target Ring FFCC* (canalizar en el suelo) y **Casteo Libre Instantáneo** (sin detenerse ni bloquearse, disparando al instante al pulsar `[Y]` o `[A]` sin arma hacia donde mira Durazno, incluso corriendo o saltando).
   - **Pestaña 2 — Mezclador de Cartas y Propiedades:** activar/desactivar y reordenar cartas en el mazo (`Array[SpellCard]`) y ajustar multiplicadores globales (`damage_multiplier`, `spread_multiplier`, `multicast_bonus`).
2. Un **Director de Oleadas (`MagicArenaWaveCore`)** genera oleadas continuas con contador de tiempo y bajas (*kills*), pausando/permitiendo reconfigurar con el NPC Mago entre oleadas o al solicitarlo.
3. Los enemigos de `GodotCombatArenaAdapter` / `EnemyBestiaryCatalog` despliegan **3 arquetipos activos**:
   - **Perseguidor Rápido** (*Goblin Runner*): avanza directo hacia el jugador a alta velocidad.
   - **Mago a Distancia** (*Goblin Mage*): mantiene distancia y dispara proyectiles hacia el jugador.
   - **Tanque con Carga** (*Skeleton Tank*): alta vida, lento, con embestida telegrafiada al acercarse.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Casteo Libre Instantáneo en `MagicCasterCore`):**
  - `MagicCasterCore` expone `instant_cast_mode: bool = false`.
  - Cuando `instant_cast_mode == true` y `has_modular_spell_deck()`, pulsar `[Y]` (just pressed) o disparar acción rápida sin arma (`[A]` cuando `combat_enabled == false`) compila el mazo con `SpellCompiler.compile(deck, base_modifiers)` y emite `on_modular_spell_cast(...)` en la dirección `facing_rad` de Durazno **sin entrar en `_is_channeling`**, **sin importar `is_on_floor`** (funciona en el aire/saltando) y **sin bloquear la locomoción**.
- **RN-02 (Mezclador de Propiedades `SpellDeckTuning`):**
  - Estructura pura `SpellDeckTuning` (`RefCounted`) con `damage_multiplier: float = 1.0`, `spread_multiplier: float = 1.0`, `multicast_bonus: int = 0`, `enabled_cards: Array[SpellCard]` y método `build_effective_deck()` + `apply_tuning_to_state(state: CastState)`.
- **RN-03 (NPC Mago con UI de 2 Pestañas):**
  - `GodotNpcInteractable` en `TestArena.tscn` abre `GodotMagicWizardUI` (`CanvasLayer` con bloqueo temporal de input de combate/movimiento y cierre limpio con `Esc` / `[B]`).
  - Pestaña 1: Toggle de *Casteo Libre Instantáneo* + botón *Iniciar / Reiniciar Oleada*.
  - Pestaña 2: Lista de cartas disponibles con toggles activar/desactivar, botones subir/bajar orden (`↑` / `↓`), y sliders para `Daño x`, `Dispersión x` y `Multicast +`.
- **RN-04 (Arena Roguelike por Oleadas — `MagicArenaWaveCore`):**
  - `MagicArenaWaveCore` (`RefCounted`) gestiona `wave_number`, `elapsed_time_sec`, `kills_count`, `active_enemies_count`, `wave_state` (`PREPARING`, `ACTIVE`, `INTERMISSION`).
  - En estado `ACTIVE`, emite solicitudes de spawn cada `spawn_interval_sec` alrededor del jugador (anillo de radio configurable dentro de los límites de la arena), escalando cantidad y mezcla de los 3 arquetipos por número de oleada.
  - Entre oleadas (`INTERMISSION`), el jugador puede acercarse al NPC Mago para reconfigurar su mazo y multiplicadores antes de la siguiente oleada (o iniciar inmediatamente).

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Casteo libre en movimiento y en el aire
- **Dado** `MagicCasterCore` con `instant_cast_mode = true` y un mazo equipado.
- **Cuando** Durazno está en el aire (`is_on_floor = false`) o corriendo, y pulsa `[Y]` (just pressed).
- **Entonces** dispara inmediatamente `on_modular_spell_cast` hacia su dirección frontal sin activar `_is_channeling` ni bloquear su movimiento.

### Escenario 2: Mezcla de propiedades y reordenamiento
- **Dado** `SpellDeckTuning` con `[Elemento Fuego, Orbe Arcano]` y `damage_multiplier = 2.0`, `multicast_bonus = 1`.
- **Cuando** se compila el mazo con el tuning aplicado.
- **Entonces** el daño resultante se duplica y se añade el bonus de multicast configurado.

### Escenario 3: Progresión de oleadas y 3 arquetipos
- **Dado** `MagicArenaWaveCore` en oleada 1 pasando a oleada 2.
- **Cuando** transcurre el tiempo de oleada o se derrotan los enemigos requeridos.
- **Entonces** incrementa `kills_count`, avanza a `INTERMISSION`, y en la oleada 2 genera los 3 arquetipos (Perseguidor, Mago a distancia y Tanque).

## 4. Casos Borde y Manejo de Errores
- **Mazo vacío tras desactivar todas las cartas:** el mezclador mantiene al menos 1 carta o `SpellCompiler.compile([])` retorna `CastState` vacío sin crashear.
- **UI del NPC abierta durante oleada:** pausa el avance del timer de oleada y el movimiento del jugador hasta cerrar el panel.
- **Límites de arena al spawnear:** las posiciones de spawn se clampa al rectángulo jugable de `ArenaLayoutConfig` para evitar spawns fuera del suelo Cyclops.

## 5. Fuera de Alcance (Out of Scope)
- Guardado persistente en disco del mazo entre sesiones.
- Pantalla de Game Over definitiva con tabla de puntuaciones online.
