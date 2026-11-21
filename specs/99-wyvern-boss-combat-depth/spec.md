# Especificación: Profundidad de Combate del Wyvern (Repertorio, Enrage, Telegrafía, Stagger y HUD de Jugador)

- **ID**: `99-wyvern-boss-combat-depth`
- **Estado**: Completado
- **Fecha**: 2026-11-19

## 1. Objetivo y Resumen
Elevar la profundidad táctica y la sensación de riesgo del combate contra el Wyvern (y su base `EnemyAICore`), añadiendo variedad de ataques (frontal, coletazo 360° y proyectil de fuego a distancia), una **Fase 2 (*Enrage* `< 50% HP`)** con combos encadenados, **telegrafía visual en el suelo**, **ruptura de postura (*Stagger*)** mediante Ataque Cargado o Magia, y **HUD de Vida del Jugador + Camera Shake** al recibir impactos.

---

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Repertorio de 3 Ataques en `EnemyAICore` / `WyvernBossCore`)**:
  - Se define el tipo de ataque activo (`AttackPattern`: `FRONT_BITE`, `TAIL_SWEEP`, `FIRE_BREATH`):
    - **`FRONT_BITE`**: Embestida frontal cuando el jugador está dentro de `attack_range` y frente al enemigo.
    - **`TAIL_SWEEP`**: Barrido circular 360° de radio `tail_sweep_radius` cuando el jugador está cerca (`<= tail_sweep_radius`) pero fuera del cono frontal (p. ej. detrás o a los flancos), evitando el *circle-strafing* infinito.
    - **`FIRE_BREATH`**: Proyectil/bola de fuego a distancia cuando el jugador se encuentra entre `attack_range` y `ranged_attack_max_dist` y el `ranged_cooldown` ha expirado.
- **RN-02 (Proyectil de Fuego a Distancia)**:
  - Al finalizar el `WINDUP` de `FIRE_BREATH`, el Wyvern no embiste sino que lanza un proyectil de fuego hacia la posición del jugador en el plano XZ a velocidad `projectile_speed_mps`.
  - Si el proyectil impacta al jugador (sin *i-frames*), aplica `ranged_damage`, *knockback* y *camera shake*, y se destruye; si supera su alcance máximo o tiempo de vida, se destruye limpiamente.
- **RN-03 (Telegrafía Visual en el Suelo durante `WINDUP`)**:
  - Durante `WINDUP`, `GodotWyvernBoss` proyecta un indicador rojo translúcido en el suelo (`TelegraphDecal`) acorde al patrón activo:
    - `FRONT_BITE`: rectángulo/zona frontal en la dirección del ataque.
    - `TAIL_SWEEP`: círculo de radio `tail_sweep_radius` centrado en el Wyvern.
    - `FIRE_BREATH`: franja/línea direccional hacia el objetivo.
  - El indicador se oculta inmediatamente al pasar a `RECOVER`, `STAGGERED`, `DEAD` o al ejecutar `reset_boss()`.
- **RN-04 (Fase 2 / *Enrage* al `< 50% HP`)**:
  - Cuando `current_hp <= max_hp * 0.5` (y el boss está vivo), `WyvernBossCore` activa `is_enraged = true`:
    - Multiplica `move_speed` por `enrage_speed_mult` (`1.30x`).
    - Reduce `windup_sec` (`0.75x`) y `attack_cooldown_sec` (`0.70x`).
    - Encadena **2 ataques consecutivos** antes de entrar en `RECOVER`.
    - Muestra feedback visual claro (`[ENRAGE]` en el label debug y tinte rojizo sutil en el boss).
  - Al usar `reset_boss()`, `is_enraged` vuelve a `false`.
- **RN-05 (Ruptura de Postura / *Stagger* por Ataque Cargado o Magia)**:
  - Los ataques normales (`Slash 1/2/3`) siguen respetando la super-armadura del Wyvern.
  - Un **Ataque Cargado (`Spin Slash`)** o un **Hechizo mágico (`MagicCasterCore`)** rompe la postura del Wyvern, llevándolo al estado `STAGGERED` durante `stagger_duration_sec` (`1.5s`), cancelando cualquier `WINDUP` o `ATTACK` en curso y ocultando su hitbox ofensivo.
  - Mientras está en `STAGGERED`, todo daño recibido por el Wyvern se multiplica por `stagger_damage_mult` (`1.5x`).
- **RN-06 (HUD de Vida del Jugador Universal)**:
  - `GodotPlayerController` muestra en runtime un HUD compacto de HP estilo FFCC en esquina superior izquierda (`GodotPlayerHealthHud`, configurable con `@export var show_player_hp_hud: bool = true`) sincronizado en tiempo real con `ClavatStatsCore.get_current_hp() / get_max_hp()`.
- **RN-07 (Camera Shake al Impacto)**:
  - Al recibir daño del Wyvern o de su proyectil (`player_hit`), se dispara un impulso breve de *Camera Shake* (`FollowCameraCore` / `GodotFollowCameraAdapter`) con intensidad y duración configurables sin desalinear el seguimiento de la cámara.
- **RN-08 (Exposición Editor-First `@export` y Compatibilidad)**:
  - Todos los nuevos parámetros (`tail_sweep_radius`, `ranged_attack_max_dist`, `projectile_speed`, `enrage_hp_ratio`, `stagger_duration_sec`, `stagger_damage_mult`, `show_telegraph_decals`) se exponen en `GodotWyvernBoss` y funcionan de forma agnóstica a la escena.

---

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Coletazo 360° ante jugador detrás del boss
- **Dado** un Wyvern vivo en `CHASE` o listo para atacar
- **Cuando** el jugador se posiciona detrás del Wyvern dentro de `tail_sweep_radius`
- **Entonces** selecciona `TAIL_SWEEP`, muestra el círculo rojo de telegrafía en el suelo durante `WINDUP` y ejecuta un ataque 360° en `ATTACK`.

### Escenario 2: Proyectil de fuego a distancia
- **Dado** un Wyvern en `CHASE` con `ranged_cooldown == 0`
- **Cuando** el jugador permanece entre `attack_range` y `ranged_attack_max_dist`
- **Entonces** el Wyvern selecciona `FIRE_BREATH`, telegrafía la dirección y al completar `WINDUP` dispara un proyectil de fuego que daña al jugador al impactar.

### Escenario 3: Activación de Fase 2 (*Enrage*)
- **Dado** un Wyvern con `100 / 100 HP`
- **Cuando** recibe `55` de daño quedando en `45 HP` (`< 50%`)
- **Entonces** activa `is_enraged = true`, aumenta su velocidad, reduce su `windup_sec` y encadena 2 ataques seguidos antes de entrar en `RECOVER`.

### Escenario 4: *Stagger* por Ataque Cargado o Magia
- **Dado** un Wyvern ejecutando `WINDUP`
- **Cuando** el jugador lo golpea con un Ataque Cargado (`Spin Slash`) o un Hechizo
- **Entonces** el Wyvern entra en `STAGGERED` durante `1.5s`, cancela su ataque y recibe `1.5x` de daño durante esa ventana.

### Escenario 5: HUD de Vida del Jugador y Camera Shake
- **Dado** un jugador con `120 / 120 HP` en escena
- **Cuando** recibe `12` de daño del Wyvern
- **Entonces** el HUD del jugador actualiza su HP en pantalla y la cámara ejecuta un *Camera Shake* breve recuperando su encuadre suavemente.

---

## 4. Casos Borde y Manejo de Errores
- **Muerte durante `STAGGERED` o `ENRAGE`**: Salta inmediatamente a `DEAD`, oculta cualquier `TelegraphDecal` y desactiva proyectiles pendientes de spawn.
- **Reset Boss**: Restaura `is_enraged = false`, limpia `STAGGERED`, oculta el `TelegraphDecal` y destruye proyectiles activos si corresponde.
- **Escenas sin `GodotFollowCameraAdapter`**: Si una escena usa una cámara sin adaptador, el *Camera Shake* se omite de forma segura sin errores nulos.

---

## 5. Fuera de Alcance (Out of Scope)
- Fases de vuelo libre o destrucción de partes individuales del cuerpo del boss.
- Efectos de estado elementales prolongados (quemadura/parálisis por ticks en el tiempo).
