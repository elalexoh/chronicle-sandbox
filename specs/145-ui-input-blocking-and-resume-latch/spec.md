# Especificación: Bloqueo de Controles en Menús/Diálogos e Input Latch al Reanudar

- **ID**: `145-ui-input-blocking-and-resume-latch`
- **Estado**: Completado
- **Fecha**: 2026-12-02

## 1. Objetivo y Resumen
Evitar acciones accidentales (como saltos involuntarios, ataques, levantamiento de objetos o lanzamiento de hechizos) tanto mientras el jugador navega interfaces modales (Menú de Pausa/Configuración, Diálogos NPC, Tienda/Forja y Diario de Misiones) como en el instante de reanudar el gameplay tras cerrarlas. Además, limpiar el estado de movimiento/combate/canalización en curso al abrir una interfaz para evitar que el personaje quede "caminando solo", cargando un ataque o canalizando el *Target Ring* al pausar o interactuar.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Fuentes de Bloqueo Modal)**: Deben activar el bloqueo de gameplay todas las interfaces modales activas del juego:
  1. Menú de Pausa / Configuración (`GodotPauseMenuHost`).
  2. Diálogos NPC (`GodotDialogueFloatingUI`).
  3. Tienda / Forja (`GodotShopBlacksmithUI`).
  4. Diario de Misiones (`GodotQuestJournalHud`), cuando se muestre de forma modal/interactiva.
- **RN-02 (Conteo de Bloqueos / Stack Seguro)**: El bloqueo en `GodotLevelGameplayBootstrap` y/o `GodotPlayerInputAdapter` debe manejar múltiples fuentes activas sin desbloquear prematuramente (ej. si se abre la Tienda desde un Diálogo NPC o el Menú de Pausa sobre un Diálogo, el gameplay solo se reanuda cuando **todas** las fuentes modales se hayan cerrado).
- **RN-03 (Sistemas Pausados/Bloqueados en Modo Modal)**: Mientras exista al menos una interfaz modal abierta:
  - `GodotPlayerInputAdapter` entra en modo bloqueado: todos los botones de acción (`A`, `B`, `X`, `Y`, `L`, `R`, `Start`, `SwitchParty`), atajos de cámara D-Pad y dirección de movimiento devuelven estado inactivo (`false` / `Vector2.ZERO`).
  - Se pausa el stepping de físicas/combate del jugador (`enable_auto_physics_step(false)`) y del aliado (`GodotPartyOrchestrator`).
  - Se bloquea el procesamiento de `GodotMagicSystemOrchestrator` (Target Ring / hechizos), cambio de líder (`GodotPartyOrchestrator`) y atajos de cámara D-Pad en `GodotLevelGameplayBootstrap`.
- **RN-04 (Reset de Estado en Curso al Entrar en Bloqueo)**: Al activarse el bloqueo (pasar de `0` a `>= 1` fuentes activas), se debe limpiar inmediatamente el estado en curso del jugador:
  - Detener velocidad horizontal en `PlayerLocomotionCore` / `GodotPlayerController` para que no quede inercia residual al reanudar.
  - Cancelar cualquier carga melee en curso (`MeleeCombatCore` al mantener `[A]`).
  - Cancelar cualquier canalización activa del *Target Ring* (`MagicCasterCore` / `GodotMagicSystemOrchestrator` al mantener `[Y]`) sin disparar el hechizo al soltar la tecla durante el menú/diálogo.
- **RN-05 (*Input Latch* al Reanudar)**: Al desactivarse el bloqueo (pasar de `>= 1` a `0` fuentes activas):
  - **Botones de acción (`A`, `B`, `X`, `Y`, `L`, `R`, `Start`, `SwitchParty`) y atajos de cámara**: cualquier botón que se encuentre físicamente presionado en el frame de reanudación queda *latcheado* (bloqueado). Mientras permanezca presionado, `is_button_*_held()` y `is_button_*_just_pressed()` deben devolver `false`. El *latch* de cada botón se libera individualmente solo después de detectar al menos un frame en el que ese botón fue soltado (`down == false`).
  - **Movimiento (D-Pad / Stick izquierdo)**: NO se *latchea*; si el jugador mantiene una dirección al cerrar el menú o diálogo, el movimiento se reanuda de forma fluida e inmediata.
- **RN-06 (Arquitectura Scene-Agnostic)**: La lógica de bloqueo, limpieza de estado y *latch* debe vivir de forma centralizada en `GodotPlayerInputAdapter` y `GodotLevelGameplayBootstrap` (y los adaptadores UI conectados a él), garantizando paridad 1:1 en todas las escenas (`hub_level`, `hub_town_prototype`, `tutorial_level`, `forest_level`, `poc_sandbox`, `animation_showroom_level`, `main`).

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Cerrar menú o diálogo manteniendo pulsado B / Espacio / Enter / J
- **Dado** que el jugador está en el Menú de Pausa o en un Diálogo NPC y presiona `B` (Espacio / Esc) o `A` (`Enter` / `J`) para cerrarlo,
- **Cuando** la interfaz se cierra y el jugador sigue manteniendo físicamente ese botón durante los frames siguientes,
- **Entonces** `GodotPlayerInputAdapter` mantiene el botón *latcheado* devolviendo `false` tanto en `just_pressed` como en `is_held`, evitando un salto o ataque accidental.
- **Y cuando** el jugador suelta físicamente el botón y vuelve a presionarlo en un frame posterior,
- **Entonces** el botón responde con normalidad.

### Escenario 2: Abrir menú o diálogo mientras el jugador camina, carga `[A]` o canaliza `[Y]`
- **Dado** que el jugador está caminando, manteniendo `[A]` para cargar *Spin Slash* o manteniendo `[Y]` para proyectar el *Target Ring*,
- **Cuando** abre el Menú de Pausa o inicia un diálogo/tienda,
- **Entonces** la velocidad horizontal se pone a cero, la carga de `[A]` y la canalización de `[Y]` se cancelan limpiamente (sin disparar ataque ni hechizo al soltar dentro del menú), y las físicas del jugador y aliado quedan pausadas.

### Escenario 3: Mantener dirección de movimiento al cerrar diálogo o menú
- **Dado** que el jugador cierra un diálogo o menú mientras mantiene pulsada la dirección `W` / `Stick Arriba`,
- **Cuando** se reanuda el gameplay,
- **Entonces** el personaje camina inmediatamente en esa dirección sin necesidad de soltar y volver a presionar la tecla direccional, mientras que los botones de acción mantenidos sí permanecen *latcheados*.

### Escenario 4: Bloqueo compuesto (Diálogo -> Tienda -> Diálogo)
- **Dado** que el jugador habla con un NPC (fuente 1 activa) y desde el diálogo abre la Tienda/Forja (fuente 2 activa),
- **Cuando** cierra la Tienda/Forja pero sigue en el diálogo,
- **Entonces** el gameplay permanece bloqueado hasta que también se cierre el diálogo NPC.

## 4. Casos Borde y Manejo de Errores
- **Doble llamada a `set_input_blocked` / fuentes duplicadas**: Registrar las fuentes activas por identificador (ej. `StringName` o conjunto de tokens) para que llamar dos veces `acquire_input_block(&"pause_menu")` no deje el contador desbalanceado al liberar una vez.
- **Cambio de líder de party**: Si por algún flujo interno se reasignara el líder o se recreara una UI, `GodotPlayerInputAdapter` es compartido/consultado de forma consistente y no pierde el estado de *latch*.
- **Simulación en tests headless (`set_simulated_key` / `set_simulated_button`)**: El *input latch* y el bloqueo deben funcionar de manera idéntica tanto con hardware real como con entradas simuladas en pruebas unitarias headless.

## 5. Fuera de Alcance (Out of Scope)
- Remapeo personalizable de teclas/botones por el usuario.
- Modificación de escenas no relacionadas (`poc_sandbox.tscn`, `stage_05_magic.tscn`).
- Rediseño visual de los menús de Pausa, Diálogo, Tienda o Diario.
