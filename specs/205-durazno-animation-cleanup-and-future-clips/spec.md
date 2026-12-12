# Especificación: Limpieza de Animaciones de Durazno e Integración de Clips Futuros

- **ID**: `205-durazno-animation-cleanup-and-future-clips`
- **Estado**: Completado
- **Fecha**: 2026-12-12

## 1. Objetivo y Resumen
Depurar los archivos redundantes y obsoletos de animaciones de Durazno tanto en Godot (`game/assets/models/characters/durazno/`) como en Blender (`blender/`), eliminando por completo la **Propuesta A** y el clip duplicado `Durazno_Idle_Pack`, sin alterar los respaldos protegidos (`archive/backup_durazno/`, `durazno_lowpoly.glb` base y `durazno_animations.fbx`).

Simultáneamente, integrar en el pipeline **Clean Core + Adaptadores** los clips ya horneados en [durazno_lowpoly.glb](file:///e:/www/Deeply/clone-ffcc/game/assets/models/characters/durazno/durazno_lowpoly.glb) que permanecían sin cablear en runtime:
- `Durazno_Cast_Release` (liberación de hechizo)
- `Durazno_Lift_Carry_Idle` (espera/transporte cargando objeto)
- `Durazno_Lift_Throw` (lanzamiento de objeto)
- `Durazno_Hurt` (reacción de daño / hitstun)
- `Durazno_Death` (derrota a `0 HP`, tanto en Party/Game Over como secuencia breve antes del auto-revive en solitario)

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Preservación Estricta de Backups):**
  - Queda prohibido modificar o eliminar `archive/backup_durazno/` y `game/assets/models/characters/durazno/durazno_animations.fbx` (exigido por `test_melee_combat.gd`).
  - Se conserva `durazno_combo_v2.glb` para su posterior pulido de 3 fases e IK en la Spec 204.
- **RN-02 (Limpieza de Assets Obsoletos en Godot y Redirección):**
  - Redirigir las referencias residuales a `Durazno_Walking.fbx` en [forest_level.gd](file:///e:/www/Deeply/clone-ffcc/game/levels/forest/forest_level.gd), [animation_showroom_level.gd](file:///e:/www/Deeply/clone-ffcc/game/src/scenes/showroom/animation_showroom_level.gd) y `animation_showroom_level.tscn` hacia `res://assets/models/characters/durazno/durazno_lowpoly.glb`.
  - Eliminar de `game/assets/models/characters/durazno/` (con sus `.import` y texturas extraídas asociadas): `durazno_animations.glb`, `durazno_lowpoly.fbx` (`_0/_1/_2.png`), `durazno_lowpoly_nohair.fbx`, `durazno_lowpoly_nohair.glb` (+ 4 PNG), `Durazno_Walking.fbx` (`_0/_1.png`) y `Durazno_Breathing_Idle.fbx` (`_0/_1.png`).
- **RN-03 (Limpieza de Propuesta A y Unificación en Blender):**
  - En `blender/durazno_master.blend`, eliminar la acción duplicada `Durazno_Idle_Pack` y re-exportar `durazno_lowpoly.glb` limpio conservando escala `1.0`, pies en `Y=0` y las 16 acciones útiles restantes.
  - Consolidar el archivo fuente de trabajo para combate/animaciones en `blender/durazno_animations.blend` (partiendo del `.blend` actual), eliminando `Armature_PropA_Ref`, todas las mallas `*_PropA_Ref`, las acciones `PropA_*`, `DD_*` y duplicados `Durazno_Idle_Pack`.
  - Eliminar los archivos `.blend` duplicados del repositorio (`blender/durazno_daggers_combo_proposals.blend*` y `blender/durazno_daggers_DD_actual.blend*`).
- **RN-04 (Estados Visuales y Prioridad Determinista en `CharacterVisualCore`):**
  - Incorporar `STATE_CAST_RELEASE`, `STATE_CARRY_IDLE`, `STATE_LIFT_THROW`, `STATE_HURT` y `STATE_DEATH` en `CharacterVisualConfig` y `CharacterVisualCore`.
  - Jerarquía determinista de resolución visual: `DEATH > HURT > CAST_RELEASE / LIFT_THROW > COMBAT / CASTING > CARRY_IDLE > LOCOMOTION (JUMP_FALL / RUN / WALK / IDLE)`.
  - Los estados transitorios (`CAST_RELEASE`, `LIFT_THROW`, `HURT`, `DEATH`) se actualizan a `60 Hz` continuos sin loop (`Animation.LOOP_NONE`) y `CARRY_IDLE` reproduce `Durazno_Lift_Carry_Idle` en loop.
- **RN-05 (Activación desde Mecánicas Reales):**
  - `CAST_RELEASE`: se dispara al liberar un hechizo en `MagicCasterCore._release_and_cast_spell(...)` (duración visual configurable, default `~0.35s`, cancelable si el jugador ataca o hace dash).
  - `CARRY_IDLE`: se activa automáticamente cuando el jugador carga un objeto (`_is_carrying_object == true`) y está en suelo sin caminar; al caminar sigue usando locomoción (`WALK`) con los brazos/manos gestionados sin romper el objeto cargado.
  - `LIFT_THROW`: se dispara al lanzar un objeto desde `GodotPuzzleOrchestrator` cuando el objeto pasa a estado lanzado (`was_carrying and not now_carrying`), con duración configurable (`~0.40s`).
  - `HURT`: se activa automáticamente mientras `PlayerDamageReceiverCore.is_stunned()` sea verdadero y el jugador siga vivo (sin cancelar el daño ni los i-frames).
  - `DEATH`: se activa al recibir un golpe letal (`defeated == true`):
    - En **Party / Game Over** (`auto_revived == false`): permanece en `STATE_DEATH` mientras `not stats.is_alive()`.
    - En **Solitario** (`auto_revived == true`): reproduce una secuencia breve (`death_solo_sequence_sec`, default `~0.85s`) antes de regresar a `IDLE`, manteniendo el comportamiento existente de `PlayerDamageReceiverCore` (`auto_revived == true` en core).
- **RN-06 (Compatibilidad Multi-Personaje):**
  - Los personajes sin estos clips (`Kenney`, `Annia`, `Kenney Orc` o fallback) deben hacer fallback limpio a `Idle` o al clip genérico disponible sin errores en consola ni regresiones en tests.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Limpieza verificada y backups intactos
- **Dado** el repositorio tras ejecutar la limpieza
- **Cuando** se inspeccionan `archive/backup_durazno/`, `game/assets/models/characters/durazno/` y `blender/`
- **Entonces** `archive/backup_durazno/`, `durazno_animations.fbx` y `durazno_combo_v2.glb` permanecen intactos; `durazno_lowpoly.glb` no contiene `Durazno_Idle_Pack`; no existen los archivos obsoletos en `durazno/` ni `durazno_daggers_*.blend`; y `blender/durazno_animations.blend` no contiene `Armature_PropA_Ref`, `PropA_*` ni `DD_*`.

### Escenario 2: Liberación de magia dispara `Durazno_Cast_Release`
- **Dado** el jugador canalizando Target Ring (`STATE_CASTING_STANCE`)
- **Cuando** suelta el botón de magia y `MagicCasterCore` ejecuta `_release_and_cast_spell`
- **Entonces** `MagicCasterCore.consume_cast_release_trigger()` devuelve `true` una sola vez y el adaptador visual reproduce `Durazno_Cast_Release` antes de volver a `IDLE`.

### Escenario 3: Carga y lanzamiento de objeto disparan `Lift_Carry_Idle` y `Lift_Throw`
- **Dado** el jugador cargando un objeto o caja en suelo
- **Cuando** permanece quieto y luego presiona Interactuar para lanzarlo
- **Entonces** en reposo reproduce `Durazno_Lift_Carry_Idle` y al lanzar dispara `Durazno_Lift_Throw` una vez sin loop.

### Escenario 4: Daño (`Hurt`) y derrota (`Death`) en solitario y en party
- **Dado** el jugador recibiendo daño enemigo
- **Cuando** recibe daño no letal con stun (`is_stunned() == true`), el estado visual cambia a `STATE_HURT` (`Durazno_Hurt`); cuando recibe daño letal (`defeated == true`) en party permanece en `STATE_DEATH` (`Durazno_Death`), y en solitario reproduce la secuencia breve `STATE_DEATH` antes de retornar a `IDLE`.

## 4. Casos Borde y Manejo de Errores
- **Cancelación inmediata por nueva acción:** Si el jugador ataca o salta durante `CAST_RELEASE` o `LIFT_THROW`, el combate/salto toma prioridad limpia sin quedar bloqueado.
- **Muerte en solitario vs hitstun:** Durante la secuencia breve de `DEATH` en solitario, `DEATH` tiene prioridad sobre `HURT` aunque `stun_timer_sec` esté activo.
- **Niveles sin `GodotPuzzleOrchestrator`:** Si no hay objetos cargables en la escena, `trigger_lift_throw_animation()` simplemente no se invoca y no genera errores.

## 5. Fuera de Alcance (Out of Scope)
- Reconstrucción de las 3 fases de combo (`Attack_1..3`, `Charge_Attack`, `Dash`) e IK de codos en `durazno_combo_v2.glb` (permanece en **Spec 204**, que se retomará inmediatamente después de cerrar esta Spec 205).
- Sistema completo de Game Over / pantalla de derrota en Party (solo se integra el estado y clip visual `Durazno_Death` ante `defeated`).
