# Especificación: Animación y Feedback Visual de Ataque Cargado (Esfera de Energía + Líneas Cinéticas)

- **ID**: `101-charge-attack-animation-and-vfx`
- **Estado**: Completado
- **Fecha**: 2026-11-20

## 1. Objetivo y Resumen
Dotar al Ataque Cargado de una animación/pose clara de preparación y ejecución (`STATE_CHARGING`, `STATE_CHARGE_READY`, `STATE_CHARGE_ATTACK`) y de un feedback visual inconfundible justo en la mano del personaje: una **esfera de energía blanca** que crece conforme se llena la carga y **líneas cinéticas convergentes** que viajan desde el exterior hacia la mano.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Cálculo Determinista de Progreso de Carga)**: `MeleeCombatCore` expone `get_charge_progress() -> float` en rango `[0.0, 1.0]`, progresando linealmente desde `charge_threshold_frames` (`0.0`) hasta `charge_ready_frames` (`1.0`), manteniéndose en `1.0` durante `STATE_CHARGE_READY` y reseteándose a `0.0` fuera de carga.
- **RN-02 (Pose de Carga y Vibración Listo)**:
  - Durante `STATE_CHARGING`, el personaje adopta una postura de preparación recogiendo el brazo derecho / espada hacia atrás con una torsión ligera de torso (compatible con rigs `Mixamo`, `KayKit` y `Kenney Cubito`).
  - Al alcanzar `STATE_CHARGE_READY`, mantiene la postura con una vibración sutil continua (*ready shake*) que comunica al jugador que el ataque ya puede soltarse.
- **RN-03 (Animación Marcada de Ataque Cargado 360°)**:
  - Durante `STATE_CHARGE_ATTACK`, el personaje extiende el brazo de la espada en plano horizontal y ejecuta un giro 360° marcado junto con el disco/estela de giro, independientemente de si el rig usa clips nativos o animación procedural.
- **RN-04 (Esfera de Energía y Líneas Cinéticas en la Mano)**:
  - Justo en `_right_hand_socket` (la mano del arma), se muestra una esfera luminosa de color blanco (`Color(1.0, 1.0, 1.0, 0.92)` por defecto) cuyo radio escala progresivamente desde `0.0` hasta `charge_sphere_max_radius` según el progreso de carga (`0.0..1.0`), con pulso sutil al llegar a `1.0`.
  - Alrededor de la mano, `charge_kinetic_line_count` líneas cinéticas blancas convergen continuamente desde `charge_kinetic_outer_radius` hacia el centro de la mano (`0.0`) a velocidad `charge_kinetic_speed`, desvaneciéndose al entrar en la esfera.
  - Al soltar el ataque (`STATE_CHARGE_ATTACK`) o cancelar la carga (`STATE_IDLE`, `STATE_JUMP_FALL`, `STATE_CASTING_STANCE`, daño, etc.), la esfera y las líneas cinéticas se ocultan de inmediato.
- **RN-05 (Editor-First `@export`)**:
  - Exponer en `GodotPlayerController` (y sincronizar hacia `CharacterVisualConfig`) un `@export_group("Charge Attack Animation & VFX")` con color, radio máximo de esfera, cantidad y velocidad de líneas cinéticas, radio exterior, ángulo de pose de brazo y amplitud de vibración.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Progreso de carga y llenado de esfera en la mano
- **Dado** un personaje con `MeleeCombatCore` en `STATE_IDLE`
- **Cuando** el jugador mantiene `[A]` superando `charge_threshold_frames` hasta alcanzar `charge_ready_frames`
- **Entonces** `get_charge_progress()` avanza de `0.0` a `1.0`, la esfera en `_right_hand_socket` se hace visible y crece proporcionalmente en color blanco, y las líneas cinéticas convergen desde el exterior hacia la mano.

### Escenario 2: Postura de preparación, estado listo y ataque 360°
- **Dado** el personaje en `STATE_CHARGING` -> `STATE_CHARGE_READY` -> `STATE_CHARGE_ATTACK`
- **Cuando** se actualizan las poses visuales en `GodotCharacterVisualAdapter`
- **Entonces** en `STATE_CHARGING` el brazo de la espada se recoge hacia atrás, en `STATE_CHARGE_READY` añade vibración sutil, y en `STATE_CHARGE_ATTACK` extiende el brazo con giro 360° y oculta la esfera/líneas de carga.

### Escenario 3: Cancelación / limpieza de VFX
- **Dado** el personaje cargando (`STATE_CHARGING` o `STATE_CHARGE_READY`)
- **Cuando** el estado cambia a `STATE_IDLE`, `STATE_CASTING_STANCE` o `STATE_JUMP_FALL`
- **Entonces** la esfera de energía y las líneas cinéticas quedan ocultas (`visible = false`) y la pose vuelve a locomoción normal.

## 4. Casos Borde y Manejo de Errores
- Rig sin `_right_hand_socket` (ej. antes de construir el rig o en modo headless): no debe lanzar errores por referencias nulas.
- `charge_ready_frames <= charge_threshold_frames`: evitar división por cero retornando `1.0` en `STATE_CHARGE_READY` / `STATE_CHARGING`.
- `charge_vfx_enabled = false`: la animación de pose sigue funcionando, pero la esfera y líneas permanecen ocultas.

## 5. Fuera de Alcance (Out of Scope)
- Efectos de partículas complejos con texturas/flipbooks externos (se añadirán en una iteración futura de VFX).
- Efectos de sonido (SFX) de carga.
