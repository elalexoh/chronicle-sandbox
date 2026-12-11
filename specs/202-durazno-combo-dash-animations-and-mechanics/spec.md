# Especificación: Nuevas Animaciones de Combo/Dash de Durazno y Adaptación de Mecánicas

- **ID**: `202-durazno-combo-dash-animations-and-mechanics`
- **Estado**: Completado
- **Fecha**: 2026-12-11

## 1. Objetivo y Resumen
Respaldar/mantener intactos los paquetes de animaciones actuales de Durazno en Godot (`durazno_lowpoly.glb`, `durazno_animations.fbx`, `durazno_animations.glb`) y exportar desde Blender (`durazno_animations.blend` / acción `PropB_FULL_COMBO_PREVIEW`) los nuevos clips de combate y desplazamiento en un paquete separado **`res://assets/models/characters/durazno/durazno_combo_v2.glb`**.  
Simultáneamente, adaptar `MeleeCombatCore`, `PlayerLocomotionCore`, `GodotCharacterVisualAdapter`, `GodotPlayerController` y `GodotPlayerInputAdapter` para que el combo de 3 golpes (con salto corto + slam en Ataque 3), el Ataque Cargado (estocada frontal en lugar de Spin 360°) y un nuevo **Dash evasivo independiente** funcionen sincronizados a 60 Hz (`FX32`) y sin colisiones de controles.

## 2. Reglas de Negocio / Mecánicas

### 2.1 Respaldo y Pipeline Model-First (`durazno_combo_v2.glb`)
- **RN-01 (Preservación de respaldo):** Los archivos actuales en `game/assets/models/characters/durazno/` (`durazno_lowpoly.glb`, `durazno_animations.fbx`, `durazno_animations.glb`) permanecen intactos como respaldo y fallback.
- **RN-02 (Nuevo paquete `durazno_combo_v2.glb`):** Desde `PropB_FULL_COMBO_PREVIEW` (60 fps) en `durazno_animations.blend` se recortan y exportan los siguientes clips *in-place* (con desplazamiento horizontal `Hips` limpiado a origen y manteniendo altura vertical `Z` local/salto):
  - `Durazno_Attack_1`: tramo `f24–f43` (o `f24–f50` incluyendo *follow-through*).
  - `Durazno_Attack_2`: tramo `f50–f77`.
  - `Durazno_Attack_3`: tramo `f77–f103` (salto + slam descendente), corrigiendo previamente el flip/salto de interpolación de `237.2°` en el brazo derecho en `f80`.
  - `Durazno_Charge_Stance`: pose/tramo de preparación agachada (`f154–f166`).
  - `Durazno_Charge_Attack`: tramo `f154–f181` (carga + estocada frontal).
  - `Durazno_Dash`: tramo `f166–f181` (desplazamiento rasante frontal).
- **RN-03 (Paridad de esqueleto y carga selectiva):** `GodotCharacterVisualAdapter` carga `durazno_combo_v2.glb` como fuente prioritaria para los clips de combate/dash de Durazno (manteniendo `Durazno_Idle`, `Durazno_Walk`, `Durazno_Run`, `Durazno_Jump`, etc. de `durazno_lowpoly.glb` sin romper otros modelos como Kenney/KayKit/Annia).

### 2.2 Adaptación de Combate Cuerpo a Cuerpo (`MeleeCombatCore` & `MeleeCombatConfig`)
- **RN-04 (Timings sincronizados a 60 Hz):** Las duraciones, ventanas activas (`WINDUP -> ACTIVE -> RECOVERY`) y *cancel windows* de `ATTACK_1`, `ATTACK_2`, `ATTACK_3` y `CHARGE_ATTACK` se calibran a los nuevos clips de `durazno_combo_v2.glb`.
- **RN-05 (Ataque 3 con salto corto + slam determinista):** Al entrar en `STATE_ATTACK_3` en el suelo, la física `FX32` ejecuta un arco de salto corto determinista (impulso vertical + gravedad + paso frontal con frenado *anti-overshoot* ante objetivos cercanos) sincronizado con `Durazno_Attack_3`, activando la hitbox de slam durante el descenso/impacto.
- **RN-06 (Ataque Cargado como estocada frontal):** Al mantener `[A]` más allá de `charge_threshold_frames` y soltar tras `charge_ready_frames`, `STATE_CHARGE_ATTACK` ejecuta una embestida/estocada frontal `FX32` (reemplazando el Spin 360°), con hitbox frontal de alto alcance/daño/knockback, frenado *anti-overshoot* y VFX coherentes con la estocada (sin disco 360° permanente si aplica al estilo frontal).

### 2.3 Nueva Mecánica de Dash Evasivo (`DASH`)
- **RN-07 (Dash independiente):** El jugador puede activar un Dash evasivo en tierra mediante su botón dedicado. Durante el Dash se aplica un impulso direccional rápido `FX32` a 60 Hz en la dirección de entrada cuantizada a 8 direcciones (o en el *facing* actual si no hay input direccional).
- **RN-08 (Invulnerabilidad y Cooldown):** El Dash otorga *i-frames* breves durante su fase activa (`dash_iframes_end_frame`), no genera hitbox de daño y tiene un *cooldown* corto configurable (`~0.45 s` / `27 frames` a 60 Hz) tras finalizar antes de poder encadenar otro Dash.
- **RN-09 (Cancelación de recuperación de combate):** El Dash puede cancelar la fase `FOLLOW_THROUGH` (después de `active_end`) de `ATTACK_1`, `ATTACK_2`, `ATTACK_3`, `CHARGE_ATTACK` y recuperación de aterrizaje de `JUMP_ATTACK` (respetando el *cooldown* de Dash y sin cancelar durante `hitstop`).
- **RN-10 (Restricciones de estado):** No se puede iniciar Dash mientras se está cargando un objeto (`is_carrying_object`), dentro de un diálogo/menú bloqueado, ni mientras ya hay un Dash activo o en *cooldown*.

### 2.4 Controles y No Regresión (`InputDeviceCore` & `GodotPlayerInputAdapter`)
- **RN-11 (Asignación sin colisiones):**
  - **Teclado:** `Ctrl` (`KEY_CTRL`).
  - **Gamepad:** `RT` o `LT` (`JOY_AXIS_TRIGGER_RIGHT > 0.5` o `JOY_AXIS_TRIGGER_LEFT > 0.5`).
- **RN-12 (Paridad de prompts y documentación):** `PlayerInputPort`, `GodotPlayerInputAdapter` (incluyendo tokens de bloqueo e *input latch*), `InputDeviceCore` (prompts dinámicos `[Ctrl]` / `[LT/RT]`) y la tabla canónica en `docs/contexto_proyecto.md` Sección 6 deben actualizarse manteniendo todas las asignaciones previas intactas.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Carga de `durazno_combo_v2.glb` sin perder respaldo
- **Dado** que `durazno_lowpoly.glb` y `durazno_animations.fbx` existen intactos en `game/assets/models/characters/durazno/`
- **Cuando** se instancia Durazno en cualquier nivel usando `GodotCharacterVisualAdapter`
- **Entonces** los clips `Durazno_Attack_1`, `Durazno_Attack_2`, `Durazno_Attack_3`, `Durazno_Charge_Stance`, `Durazno_Charge_Attack` y `Durazno_Dash` provienen de `durazno_combo_v2.glb` y las animaciones de locomoción/respaldo siguen funcionando sin errores de tracks.

### Escenario 2: Combo 1-2-3 con Ataque 3 de salto + slam
- **Dado** que el jugador está en el suelo y pulsa `[A]` tres veces respetando la ventana de combo
- **Cuando** entra en `STATE_ATTACK_3`
- **Entonces** ejecuta el arco vertical determinista `FX32` acompañado de `Durazno_Attack_3` (sin el flip de brazo del frame 80) y aplica daño/knockback de slam al caer sobre objetivos en rango.

### Escenario 3: Ataque Cargado como estocada frontal
- **Dado** que el jugador mantiene `[A]` hasta alcanzar `STATE_CHARGE_READY` y suelta `[A]`
- **Cuando** entra en `STATE_CHARGE_ATTACK`
- **Entonces** avanza frontalmente mediante velocidad `FX32` (frenando si ya está en rango *anti-overshoot* del enemigo), reproduce `Durazno_Charge_Attack` y golpea en arco/cono frontal sin girar 360°.

### Escenario 4: Dash evasivo independiente con i-frames, cooldown y cancelación
- **Dado** que el jugador está en tierra (o en `FOLLOW_THROUGH` de un ataque tras superar `active_end`) y el *cooldown* de Dash es `0`
- **Cuando** pulsa `Ctrl` (teclado) o `LT`/`RT` (mando)
- **Entonces** entra en estado `DASH`, se desplaza en la dirección de entrada (o facing), ignora daño entrante durante los *i-frames* activos, reproduce `Durazno_Dash`, y al terminar no puede volver a hacer Dash hasta transcurrir el *cooldown* (~27 frames).

### Escenario 5: No regresión de controles existentes
- **Dado** que se añade el botón de Dash (`Ctrl` / `LT` o `RT`)
- **Cuando** se ejecuta la suite de pruebas headless (`.\test.cmd`)
- **Entonces** pasan todas las pruebas de controles (`test_keyboard_controls_redesign.gd`, `test_input_device_core.gd`, `test_unified_ui_control_profile_and_all_levels_audit.gd`) y los nuevos tests de combo/dash/carga.

## 4. Casos Borde y Manejo de Errores
- **Sin input direccional al presionar Dash:** usa el `facing_rad` actual del personaje.
- **Dash durante `hitstop`:** se ignora o encola brevemente sin romper la congelación de frames del impacto.
- **Dash hacia un muro o borde:** usa el flujo normal de `move_and_slide()` en `GodotPlayerController` sin atravesar colisiones ni perder la altura de suelo.
- **Fallo/ausencia de `durazno_combo_v2.glb`:** fallback limpio a los clips actuales de `durazno_lowpoly.glb` / `durazno_animations.fbx` sin crashes ni referencias nulas.
- **Holding `Ctrl` o `LT`/`RT` al cerrar un menú UI:** protegido por `_resolve_latched_action` (*input latch*) igual que saltar/atacar.

## 5. Fuera de Alcance (Out of Scope)
- Corrección de topología/pesos de rodillas, caderas y hombros en la malla de Durazno (se abordará en una spec aparte si el usuario lo solicita).
- Dash aéreo en mitad de un salto (`not is_on_floor`).
- Reemplazo o eliminación de los archivos originales `durazno_animations.fbx`, `durazno_animations.glb` o `durazno_lowpoly.glb`.
