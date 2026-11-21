# Especificación: Unificación y Paridad Universal en el Showroom de Animaciones

- **ID**: `74-showroom-universal-parity-and-controls`
- **Estado**: Completado
- **Fecha**: 2026-11-16

## 1. Objetivo y Resumen
El nivel Showroom (`AnimationShowroomLevel`) se concibió inicialmente como un entorno aislado de inspección con controles hardcodeados y atajos propios. Esta especificación unifica el Showroom con la arquitectura universal del proyecto:
1. Reemplazo del botón flotante y salida abrupta de `[ESC]` por la integración del menú modal JRPG (`GodotClassicConfigMenuAdapter`) que pausa la física del jugador y muestra como última opción `"Volver al Hub"`.
2. Liberación de los botones de ratón: Clic Izquierdo = Ataque Melee (`J`), Clic Derecho = Levantar/Lanzar (`F`), idéntico al resto del juego.
3. Cámara de inspección orbital adaptada al ratón universal: órbita con Clic Central (rueda pulsada / botón medio) y zoom con la rueda, o con Stick Derecho y Gatillos en mando.
4. Supresión de la UI y botonera customizada de Showroom (`_setup_ui()`), sustituyéndola por el HUD universal adaptativo del juego (`J: Combo | F: Levantar | Shift: Magia | Z/C: Cámara`).
5. Paridad total de la escena del jugador con `GodotPlayerController` y catálogo estandarizado de modelos de `PlayerSessionCore`.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Menú Modal Universal en Showroom)**: Al pulsar `[ESC]` o Gamepad `[Start]`, se abre el menú modal de configuración `GodotClassicConfigMenuAdapter`, pausando al jugador (`enable_auto_physics_step(false)`). Las filas no aplicables (Colorimetría, Viento) se muestran atenuadas con `disabled: true`. La última opción (fila 10) es `"Volver al Hub"`, la cual reanuda `Engine.time_scale = 1.0` y cambia la escena a `res://levels/hub/hub_level.tscn`.
- **RN-02 (Controles de Ratón Unificados)**:
  - Clic Izquierdo ejecuta Melee Attack (`KEY_J` / Clic Izq).
  - Clic Derecho ejecuta Lift & Carry (`KEY_F` / Clic Der).
  - Clic Central (botón medio / rueda pulsada) activa la rotación orbital 360° de la cámara de inspección (`OrbitInspectionCameraCore`).
  - Rueda de ratón (Wheel Up / Wheel Down) realiza zoom in / zoom out.
- **RN-03 (Eliminación de la UI Flotante de Showroom)**: Se eliminan las tarjetas fijas de botones (`PanelContainer` superior izquierdo e inferior de ayuda propia). El nivel utiliza el HUD universal adaptativo del proyecto, manteniendo la coherencia visual y libre de bloqueos en pantalla.
- **RN-04 (Cambio de Modelo y Atajos de Inspección)**: Se mantiene la funcionalidad de inspección de modelos (`[TAB]` para rotar los personajes jugables del catálogo canónico de `PlayerSessionCore`: `durazno`, `cubito`, `annia`, `orc`), sin interferir con las teclas canónicas de combate (`J`, `F`, `Espacio`, `Shift`).
- **RN-05 (Scene-Agnostic Parity)**: El personaje en el Showroom debe comportarse con idéntica física, combos de 3 golpes, corte aéreo (`Jump Attack`) y salto determinista a 60 Hz que en el Hub, Mazmorra Tutorial y Bosque.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Apertura del Menú Modal en Showroom
- **Dado** que el jugador se encuentra en el Showroom de animaciones
- **Cuando** presiona la tecla `[ESC]` o el botón `[Start]` en Gamepad
- **Entonces** se despliega el menú modal retro `GodotClassicConfigMenuAdapter`
- **Y** la física del jugador se congela
- **Y** la opción 10 muestra `"Volver al Hub"`
- **Y** al activar la opción 10, se navega hacia `res://levels/hub/hub_level.tscn`.

### Escenario 2: Combate y Lift con Ratón en Showroom
- **Dado** que el jugador se encuentra en el Showroom sin menús abiertos
- **Cuando** hace Clic Izquierdo
- **Entonces** se activa el ataque melee (`is_action_attack_just_pressed`) sin bloquear la cámara
- **Y cuando** hace Clic Derecho
- **Entonces** se activa la acción de levantar/interactuar (`is_action_lift_carry_just_pressed`).

### Escenario 3: Órbita de Cámara con Botón Central
- **Dado** que el jugador mueve el ratón mientras mantiene presionado el botón central (rueda pulsada)
- **Cuando** arrastra el ratón
- **Entonces** la cámara de inspección orbita suavemente alrededor del jugador
- **Y cuando** gira la rueda del ratón, la distancia de cámara se acerca o aleja.

### Escenario 4: Limpieza de UI Residual
- **Dado** que la escena del Showroom está activa
- **Cuando** se inspecciona la jerarquía visual
- **Entonces** no existen paneles flotantes de botones invasivos en la esquina superior izquierda
- **Y** los controles en pantalla responden a la configuración canónica de todos los mapas.

## 4. Casos Borde y Manejo de Errores
- Si `Engine.time_scale` estaba alterado por pausas, al salir o navegar al Hub se restaura a `1.0`.
- El cambio de modelo con `[TAB]` debe validar índices contra el catálogo válido de personajes (`PlayerSessionCore`) para evitar colapsos o modelos inexistentes.
- En modo editor (`@tool`), los setters de plataforma, iluminación y modelo deben seguir funcionando en el inspector 3D sin arrojar errores.

## 5. Fuera de Alcance (Out of Scope)
- Reemplazo total de la cámara orbital por cámara fija (el Showroom sigue siendo un probador de modelos 360°, pero sus controles de ratón y menús se alinean con la arquitectura global).
