# Especificación: Precisión del 3er Golpe y Pasos Dinámicos del Combo

- **ID**: `103-combo-step-precision-and-footwork`
- **Estado**: Aprobado
- **Fecha**: 2026-11-20

## 1. Objetivo y Resumen
Corregir la imprecisión del combo cuerpo a cuerpo (especialmente el avance excesivo de `~2.78 m` en el 3er golpe que provoca sobrepasar al objetivo) recalibrando las distancias de avance en `MeleeCombatConfig`, frenando el impulso hacia adelante cuando ya existe un objetivo dentro del rango cuerpo a cuerpo (`anti-overshoot`), y animando pasos reales de pies en `Durazno_Attack_1`, `Durazno_Attack_2` y `Durazno_Attack_3` en Blender para que el movimiento visual de las piernas acompañe el desplazamiento físico sin deslizarse.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Progresión Compacta de Pasos en `MeleeCombatConfig`)**:
  - **Golpe 1 (`STATE_ATTACK_1`)**: Avance compacto de `~0.25 m` (ej. `attack_1_step_frames = 6`, `attack_1_step_fx32 = 170`, `170 / 4096 * 6 ≈ 0.249 m`).
  - **Golpe 2 (`STATE_ATTACK_2`)**: Avance medio de `~0.45 m` (ej. `attack_2_step_frames = 8`, `attack_2_step_fx32 = 230`, `230 / 4096 * 8 ≈ 0.449 m`).
  - **Golpe 3 (`STATE_ATTACK_3`)**: Avance controlado de `~0.75 m` (ej. `attack_3_step_frames = 10`, `attack_3_step_fx32 = 307`, `307 / 4096 * 10 ≈ 0.750 m`), reemplazando los `~2.78 m` actuales (`12` frames × `950` fx32).
  - Todos los parámetros permanecen expuestos como `@export` en `MeleeCombatConfig` / `GodotPlayerController` para ajuste del diseñador.
- **RN-02 (Frenado Anti-Overshoot Ante Objetivo en Rango)**:
  - Durante los frames de impulso (`get_step_forward_velocity()`), si existe un objetivo combatiente vivo dentro del rango frontal de ataque cuerpo a cuerpo (cono frontal / distancia efectiva del golpe), el impulso hacia adelante se detiene o atenúa a `0.0` para evitar atravesar o sobrepasar al enemigo en el 2do o 3er golpe.
  - La lógica de evaluación de frenado debe residir en `MeleeCombatCore` (puro/determinista, sin acoplamiento a nodos 3D de Godot).
- **RN-03 (Pasos Dinámicos en Blender y Re-exportación FBX)**:
  - `Durazno_Attack_1`: Micro-paso de apoyo al frente con el pie izquierdo (`frames 1 – 10`) manteniendo postura equilibrada y pies plantados en el suelo (`Z ≈ 0.058 m`) al impactar.
  - `Durazno_Attack_2`: Paso cruzado hacia adelante con la pierna derecha trasera (`step-through`, `frames 1 – 10`) sincronizado con el revés horizontal y la ventana de impulso.
  - `Durazno_Attack_3`: Zancada frontal firme (`frames 5 – 14`) acompañando la descarga vertical descendente sin flotar ni patinar.
  - Re-exportar `game/assets/models/characters/durazno/durazno_animations.fbx` y validar que la estela horizontal (`_sword_ribbon_trail_mesh`), la espada y la caminata (`Durazno_Walking`) se mantengan intactas.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Distancias compactas del combo en `MeleeCombatConfig`
- **Dado** un `MeleeCombatConfig` por defecto
- **Cuando** se consultan los desplazamientos acumulados de `Attack 1`, `Attack 2` y `Attack 3`
- **Entonces** el avance total de cada golpe está cerca de `0.25 m`, `0.45 m` y `0.75 m` respectivamente (y nunca supera `1.0 m` en `Attack 3`).

### Escenario 2: Frenado automático ante enemigo en rango cuerpo a cuerpo
- **Dado** que el jugador ejecuta `Attack 2` o `Attack 3` con un enemigo frente a él dentro del rango de impacto
- **Cuando** `MeleeCombatCore` calcula `get_step_forward_velocity()`
- **Entonces** la velocidad de avance se frena (`Vector3.ZERO`) para mantener al jugador frente al objetivo sin sobrepasarlo.

### Escenario 3: Pasos dinámicos en `Durazno_Attack_1/2/3`
- **Dado** el rig de Durazno con `durazno_animations.fbx` re-exportado
- **Cuando** se evalúan `Durazno_Attack_1`, `Durazno_Attack_2` y `Durazno_Attack_3`
- **Entonces** los pies realizan zancadas progresivas hacia adelante sin flotar fuera del plano del suelo ni cruzar/invertir las rodillas, y todas las pruebas unitarias de Durazno pasan.

## 4. Casos Borde y Manejo de Errores
- Si no hay enemigos registrados o están fuera del cono frontal / detrás del jugador, `get_step_forward_velocity()` aplica el avance normal configurado (`~0.25 m`, `~0.45 m`, `~0.75 m`).
- En tests unitarios sin arena de combate (`CombatArenaAdapter` nulo), el frenado anti-overshoot no debe fallar y debe permitir el paso normal.

## 5. Fuera de Alcance (Out of Scope)
- Auto-rotación/auto-aim agresivo de cámara o personaje hacia enemigos lejanos.
- Activación de la mecánica de *sprint* (`Durazno_Run`).
