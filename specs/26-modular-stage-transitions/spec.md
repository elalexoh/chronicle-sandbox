# Especificación: Transiciones Modulares entre Stages y Escenas (`Modular Transitions`)

- **ID**: `26-modular-stage-transitions`
- **Estado**: Completado
- **Fecha**: 2026-11-13

## 1. Objetivo y Resumen
Integrar el shader `transition.gdshader` (`assets/Modular Transitions/`) en la arquitectura canónica del proyecto para sustituir los cortes secos de cámara y cambios de nivel abruptos por un sistema fluido y cinematográfico de transiciones de pantalla estilo Nintendo DS.

El sistema debe operar de forma desacoplada mediante un núcleo lógico puro (`ScreenTransitionCore` en `src/core/`) que controle tiempos y factores de avance a 60 Hz, y un adaptador visual (`GodotScreenTransitionAdapter` en `src/adapters/`) sobre `CanvasLayer` con `ColorRect` y shader material. Se aplicará a la navegación entre Stages de la Mazmorra Tutorial, entre escenas del juego (`boot_selector` $\leftrightarrow$ `main` $\leftrightarrow$ `forest_level`) y contará con una escena de galería/sandbox interactiva para calibrar y previsualizar cada preset con facilidad.

---

## 2. Reglas de Negocio / Mecánicas

- **RN-01 (Progreso Determinista y Núcleo Puro)**: Toda la máquina de estados de transición (`STATE_IDLE`, `STATE_FADING_OUT`, `STATE_COVERED`, `STATE_FADING_IN`) y el cálculo del `factor` de progreso normalizado ($0.0 \rightarrow 1.0 \rightarrow 0.0$) residen en `ScreenTransitionCore` (`RefCounted`), garantizando pruebas unitarias headless deterministas.
- **RN-02 (Ejecución en Pantalla Oculta)**: La acción de cambio de escena (`change_scene_to_file`) o cambio de Stage en mazmorra (`load_stage`) se dispara exclusivamente en el estado `STATE_COVERED` (`factor = 1.0`), garantizando que el jugador nunca presencie el desmontaje o recolocación de geometría.
- **RN-03 (Bloqueo Preventivo de Entrada)**: Durante los estados `FADING_OUT` y `COVERED`, el sistema bloquea los inputs del jugador para evitar desplazamientos, saltos o ataques fantasmas en plena transición.
- **RN-04 (Catálogo de Presets Retro NDS)**: El shader debe admitir al menos 3 estilos seleccionables:
  1. `FADE_BLACK`: Desvanecimiento suave tradicional a negro/azul oscuro.
  2. `DIAMOND_WIPE`: Cortinilla retro por rombos/mosaico basada en textura de máscara.
  3. `CIRCLE_IRIS`: Círculo que se contrae hacia el centro de la pantalla y se expande en la nueva sala.
- **RN-05 (Parámetros Configurables en Inspector)**: El adaptador expone propiedades `@export` tipadas para color base (`base_color`), duración de salida (`fade_out_duration`), tiempo de espera en cubierta (`hold_duration`), duración de entrada (`fade_in_duration`) y preset predeterminado.
- **RN-06 (Ejecución Defensiva en Headless)**: Los tests headless (`.\test.cmd`) validan el ciclo de transición y callbacks sin depender del renderizado por GPU ni del SceneTree gráfico.
- **RN-07 (Escena Sandbox Interactiva)**: Provisión de una escena aislada `res://src/scenes/sandbox_transitions.tscn` accesible desde el selector o con tecla directa para probar y calibrar cada estilo en tiempo real.

---

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Transición Completa de Escena (Fade Out $\rightarrow$ Hold $\rightarrow$ Fade In)
- **Dado** que el juego está en `STATE_IDLE` en cualquier escena.
- **Cuando** se solicita una transición de escena con estilo `DIAMOND_WIPE` y duración de 0.3s.
- **Entonces** el estado avanza a `STATE_FADING_OUT` aumentando `factor` de 0.0 a 1.0.
- **Y** al llegar a `factor = 1.0` pasa a `STATE_COVERED`, ejecuta la carga de la nueva escena y emite la señal `covered`.
- **Y** tras el `hold_duration`, pasa a `STATE_FADING_IN` reduciendo `factor` a 0.0 y finaliza en `STATE_IDLE`.

### Escenario 2: Transición Fluida entre Stages de Mazmorra
- **Dado** que el jugador cruza la `NorthGate` en el `Stage 1`.
- **Cuando** se activa el cambio al `Stage 2`.
- **Entonces** la pantalla realiza una transición hacia negro antes de cambiar de sala.
- **Y** al aparecer en el spawn del `Stage 2`, la pantalla se abre de forma suave sin saltos de cámara visibles.

### Escenario 3: Bloqueo de Control Durante Transición
- **Dado** que una transición está en progreso en estado `STATE_FADING_OUT` o `STATE_COVERED`.
- **Cuando** el usuario pulsa botones de movimiento, ataque o salto en teclado o gamepad.
- **Entonces** el `ScreenTransitionCore` reporta `is_input_blocked() == true` y no se transfieren impulsos físicos al personaje.

### Escenario 4: Galería Interactiva / Sandbox de Transiciones
- **Dado** que el desarrollador abre la escena `sandbox_transitions.tscn`.
- **Cuando** presiona teclas numéricas (`1` para Fade, `2` para Diamond, `3` para Iris) o pulsa el botón de prueba.
- **Entonces** visualiza en vivo la animación completa del shader con feedback visual de duración y factor.

---

## 4. Casos Borde y Manejo de Errores

1. **Solicitud de Transición Simultánea**: Si se solicita una transición mientras otra está en curso, se ignora la segunda solicitud o se encola defensivamente sin reiniciar el factor para evitar parpadeos visuales (*flickering*).
2. **Delta Alto o Pérdida de Cuadro**: Si ocurre un tirón de frames (`delta > 0.1s`), el incremento de tiempo se limita (*clamped*) para garantizar un avance monótono sin saltos de $0.0$ a $1.0$ instantáneos.
3. **Escena Inexistente o Inválida**: Si la ruta de destino es vacía o falla `ResourceLoader.exists()`, el sistema completa el fade in de retorno a la escena actual emitiendo advertencia sin colapsar el motor.

---

## 5. Fuera de Alcance (Out of Scope)

- Transiciones 3D de geometría o morphing de mallas (el alcance es de postproceso / canvas item en pantalla completa).
- Integración de shaders de cielo `GodotSkys` (reservado para la Spec 27).
- Efectos de partículas de fuego/magia VFX (reservado para la Spec 28).