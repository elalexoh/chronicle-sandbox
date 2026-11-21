# Especificación: Comportamiento e IA Genérica de Enemigos y Ciclo de Combate del Wyvern

- **ID**: `98-wyvern-enemy-ai`
- **Estado**: Completado
- **Fecha**: 2026-11-19

## 1. Objetivo y Resumen
Dotar al **Wyvern** (y sentar la base arquitectónica reutilizable para futuros enemigos del bestiario) de una máquina de estados de Inteligencia Artificial determinista a `60 Hz` en `src/core/`, capaz de detectar al jugador, perseguirlo, telegrafiar ataques cuerpo a cuerpo, infligir daño real con *knockback* e invulnerabilidad temporal, y otorgar recompensas físicas al morir.

Para garantizar extensibilidad hacia futuros arquetipos (Goblins, Esqueletos), la lógica de decisión y tiempos vivirá en un núcleo genérico **`EnemyAICore`** (`game/src/core/enemy/`), el cual será compuesto por **`WyvernBossCore`** (`game/src/core/boss/wyvern_boss_core.gd`) manteniendo compatibilidad total con la Spec 97 y funcionamiento agnóstico en cualquier escena (`TutorialLevel`, `ForestLevel`, `StageMapRoot` o escenas libres).

---

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Arquitectura Core Genérica `EnemyAICore` + Composición en `WyvernBossCore`)**:
  - Se crea `EnemyAICore` (clase `RefCounted` pura, cero dependencias de `SceneTree`) en `game/src/core/enemy/` para gestionar la máquina de estados de combate melee enemigo a `60 Hz`.
  - `WyvernBossCore` compone `EnemyAICore` junto con `CombatTargetCore`, preservando sus métodos existentes (`get_state()`, `is_alive()`, `apply_damage()`, `tick()`) y exponiendo los datos de IA (posición objetivo, orientación, estado de ataque activo y hitbox).
- **RN-02 (Máquina de Estados de Combate Melee)**:
  - `EnemyAICore` opera con los siguientes estados deterministas:
    - `IDLE`: Enemigo en reposo/vigilancia esperando que el jugador entre en `aggro_radius`.
    - `CHASE`: Persigue al jugador hasta situarse dentro de `attack_range`.
    - `WINDUP`: Fase de telegrafía previa al golpe durante `windup_sec`; detiene la persecución y advierte al jugador antes del impacto.
    - `ATTACK`: Fase activa del golpe durante `attack_duration_sec` con desplazamiento frontal (*lunge*) y ventana de daño activa una sola vez por ataque sobre cada objetivo.
    - `RECOVER`: Enfriamiento posterior al ataque durante `attack_cooldown_sec` antes de volver a evaluar `CHASE` o `IDLE`.
    - `RETURNING` (o retorno al punto de spawn): Si el jugador abandona `leash_radius` respecto al spawn, el enemigo vuelve hacia su posición inicial y recupera `IDLE` al llegar.
    - `DEAD`: Estado terminal al llegar a `0 HP`; detiene toda lógica de IA y ataque.
- **RN-03 (Detección, Persecución y Leash)**:
  - Desde `IDLE`, si la distancia horizontal XZ al jugador vivo es `<= aggro_radius`, transiciona a `CHASE`.
  - Durante `CHASE`, avanza hacia el jugador a `move_speed` (m/s) orientando su frente (`facing`) hacia él.
  - Si la distancia desde el punto de spawn supera `leash_radius` (o si el jugador muere/desaparece), cancela la persecución y regresa a su spawn (`IDLE`).
  - Si durante `CHASE` la distancia al jugador es `<= attack_range`, transiciona a `WINDUP`.
- **RN-04 (Telegrafía `WINDUP` y Ataque `ATTACK`)**:
  - Durante `WINDUP` (`windup_sec`), el enemigo orienta su frente hacia el jugador al inicio de la telegrafía y proyecta una señal visual clara (ej. cambio de tinte/brillo de advertencia o postura de anticipación) sin infligir daño todavía.
  - Al agotarse `windup_sec`, pasa a `ATTACK` (`attack_duration_sec`), ejecutando una embestida frontal (*lunge*) controlada y activando el hitbox de ataque frontal (`attack_reach`, `attack_hitbox_radius`).
  - Cada ciclo de `ATTACK` puede impactar al jugador **como máximo una vez** (controlado por `attack_swing_id`).
- **RN-05 (Recuperación `RECOVER`)**:
  - Al finalizar `attack_duration_sec`, transiciona a `RECOVER` durante `attack_cooldown_sec`, desactivando el hitbox ofensivo y quedando vulnerable a los golpes del jugador.
  - Al terminar `attack_cooldown_sec`, reevalúa: si el jugador sigue vivo y dentro de `aggro_radius` (o `leash_radius`), pasa a `CHASE` (o `WINDUP` si ya está en `attack_range`); en caso contrario, pasa a `IDLE`.
- **RN-06 (Daño Real al Jugador, Knockback e Invulnerabilidad)**:
  - Cuando el hitbox activo del enemigo alcanza al jugador y éste no se encuentra invulnerable:
    - Se resta `attack_damage` de la salud actual del jugador (integrado con `ClavatStatsCore` / estado de salud del jugador).
    - Se aplica *knockback* empujando al jugador en la dirección del ataque, junto con parpadeo/feedback visual y número de daño flotante.
    - El jugador recibe un periodo de invulnerabilidad breve (`player_invuln_sec`, p. ej. `0.8s`) para evitar múltiples impactos consecutivos instantáneos.
    - Si la salud del jugador llega a `0`, se dispara una reacción controlada de derrota/respawn en la escena actual sin colapsar el juego.
- **RN-07 (Super-Armadura del Wyvern)**:
  - El Wyvern conserva `knockback_multiplier = 0.0` (super-armadura de jefe): al recibir daño del jugador muestra parpadeo/hitstop y pierde HP normalmente, pero **no** es empujado ni interrumpido durante `WINDUP` o `ATTACK`.
- **RN-08 (Muerte, Recompensas Físicas y Retos de Stage)**:
  - Al alcanzar `0 HP`, `WyvernBossCore` transiciona a `DEAD`, desactiva su hitbox ofensivo y su colisión física (si `disable_collision_on_death = true`), y reproduce la animación `Death`.
  - Al morir (una sola vez), solicita la generación de drops físicos (`LootSystemCore`: Guiles y/o Magicite configurables) en su posición actual.
  - Si está en un Stage con reto `DEFEAT_ENEMIES`, su derrota contabiliza para completar el objetivo de la sala.
- **RN-09 (Control Editor-First `@export` y Paridad entre Escenas)**:
  - `GodotWyvernBoss` expone en un `@export_group("IA y Comportamiento")`:
    - `enable_ai: bool = true`
    - `aggro_radius: float = 8.0`
    - `leash_radius: float = 14.0`
    - `attack_range: float = 2.4`
    - `move_speed: float = 2.8`
    - `attack_damage: int = 12`
    - `windup_sec: float = 0.55`
    - `attack_duration_sec: float = 0.30`
    - `attack_cooldown_sec: float = 1.10`
    - `drop_gil_amount: int = 25`
  - La IA solo se ejecuta en runtime (`if not Engine.is_editor_hint():`).
  - El comportamiento es 100% agnóstico a la escena: funciona igual en `TutorialLevel`, `ForestLevel`, `StageMapRoot` o cualquier escena libre donde se instancie `wyvern_boss.tscn`.
- **RN-10 (Barra de Vida de Jefe Estilo FFCC)**:
  - Cuando un jefe (`GodotWyvernBoss`) está activo y vivo en la escena (`enable_combat = true` y `show_boss_hp_bar = true`), muestra una barra de vida en la parte superior central de la pantalla inspirada en *Final Fantasy Crystal Chronicles*:
    - Barra horizontal centrada en la zona superior del viewport.
    - Marco oscuro metálico con adornos laterales tipo gema/ojo ámbar en ambos extremos.
    - Fondo gris neutro para la vida perdida y relleno rojo carmesí proporcional a `current_hp / max_hp`.
  - Se actualiza en tiempo real al recibir daño y se oculta automáticamente al morir (`DEAD`) o cuando el jefe no está en combate (configurable con `hp_bar_always_visible` / visibilidad al entrar en rango o combate).
  - Es 100% agnóstica a la escena (no requiere cableado manual por nivel).

---

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Detección y Persecución (`IDLE` -> `CHASE`)
- **Dado** un Wyvern vivo en estado `IDLE` con `enable_ai = true` y `aggro_radius = 8.0`
- **Cuando** el jugador se acerca a una distancia horizontal `<= 8.0 m`
- **Entonces** el Wyvern transiciona a `CHASE`, orienta su modelo hacia el jugador, se desplaza hacia él a `move_speed` y reproduce animación de movimiento (`Walk` o `Run`).

### Escenario 2: Telegrafía, Ataque Melee e Impacto al Jugador (`CHASE` -> `WINDUP` -> `ATTACK` -> `RECOVER`)
- **Dado** un Wyvern en `CHASE` que alcanza `distance <= attack_range`
- **Cuando** transcurre `windup_sec` sin que el Wyvern muera
- **Entonces** entra en `WINDUP` (telegrafía visible sin daño aún), luego pasa a `ATTACK` ejecutando una embestida frontal y activando su hitbox; si el jugador está dentro del área y sin i-frames, recibe `attack_damage` real en su HP, *knockback* e invulnerabilidad temporal, y finalmente el Wyvern pasa a `RECOVER` durante `attack_cooldown_sec`.

### Escenario 3: Super-armadura ante Contraataque
- **Dado** un Wyvern ejecutando `WINDUP` o `ATTACK`
- **Cuando** el jugador golpea al Wyvern con un ataque melee o mágico
- **Entonces** el Wyvern reduce su HP y muestra feedback de impacto, pero no sufre retroceso (`knockback = 0`) ni cancela su ataque en curso.

### Escenario 4: Retorno por Leash (`CHASE` -> retorno -> `IDLE`)
- **Dado** un Wyvern persiguiendo al jugador
- **Cuando** el jugador se aleja más allá de `leash_radius` desde el spawn del Wyvern
- **Entonces** el Wyvern aborta la persecución, regresa hacia su posición inicial y vuelve a estado `IDLE`.

### Escenario 5: Muerte, Drops Físicos y Reto de Stage
- **Dado** un Wyvern con HP bajo en una escena o Stage con reto `DEFEAT_ENEMIES`
- **Cuando** un ataque del jugador reduce su HP a `0`
- **Entonces** transiciona a `DEAD`, desactiva cualquier hitbox/ataque pendiente, suelta sus drops físicos en el suelo una única vez, reproduce `Death` y suma como enemigo derrotado para el reto del Stage.

---

## 4. Casos Borde y Manejo de Errores
- **`enable_ai = false` o `enable_combat = false`**: El Wyvern permanece en `IDLE` estático (comportamiento idéntico a Spec 97) sin perseguir ni atacar.
- **Muerte durante `WINDUP` o `ATTACK`**: Si el HP llega a `0` en medio de una telegrafía o embestida, el estado salta inmediatamente a `DEAD` y cancela cualquier hitbox activo para no dañar al jugador post-mortem.
- **Jugador no presente o muerto**: Si no hay referencia de jugador válida o su HP es `0`, la IA no lanza errores nulos y retorna pacíficamente a `IDLE` / spawn.
- **Invulnerabilidad del jugador (i-frames)**: Si el jugador es alcanzado durante sus i-frames activos o ya fue golpeado por el mismo `attack_swing_id`, el ataque no vuelve a restar HP.
- **Ejecución en Editor (`@tool`)**: `Engine.is_editor_hint()` bloquea el avance de estados de IA y desplazamiento, manteniendo intacta la vista previa de posición/animación en el Inspector.

---

## 5. Fuera de Alcance (Out of Scope)
- Ataques a distancia (proyectiles de fuego / aliento elemental) o fases aéreas de vuelo.
- Navegación compleja con `NavigationServer3D` / *pathfinding* alrededor de múltiples obstáculos laberínticos (se usa movimiento directo XZ con colisión física estándar en esta iteración).
- Pantallas de *Game Over* completas (en esta spec el jugador respawnea/reinicia salud de forma segura al llegar a `0 HP`).
- Implementación de los modelos y escenas de Goblins/Esqueletos (esta spec deja listo `EnemyAICore` para ellos, pero solo instancia la IA en el Wyvern).
