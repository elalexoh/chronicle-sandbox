# Especificación: Cadencia de Combate Estilo Zelda / FFCC y Arma PSX Executioner

- **Spec ID**: `specs/46-combat-cadence-and-psx-weapon`
- **Fecha**: 2026-11-13
- **Estado**: En progreso (SDD Fase 1)

---

## 1. Visión General y Objetivos
Calibrar la cadencia y el ritmo del combate cuerpo a cuerpo del Clavat para alcanzar el estándar de peso, inercia y legibilidad de los Action-RPGs clásicos (*Zelda: Wind Waker / Twilight Princess* y *FFCC: Ring of Fates*), e integrar el nuevo modelo de arma 3D retro de PlayStation 1 (*Executioner* de Vagrant Story en `res://assets/models/weapon/Executioner/1C.WEP.gltf`), sustituyendo la espada genérica actual por la nueva arma PSX con su textura original pixel art y retirando el escudo para un estilo de combate con espada libre.

---

## 2. Requerimientos Funcionales (RN)

### RN-01: Calibración de Cadencia y Tiempos de Ataque a 60 Hz
En `MeleeCombatConfig`:
- **Golpe 1 (`ATTACK_1`)**:
  - `total_frames`: 26 frames (~0.43s).
  - `active_start`: 6 frames (~0.10s de anticipación/windup).
  - `active_end`: 16 frames (~0.27s).
  - `combo_cancel_frame`: 16 frames (la ventana de encadenar el siguiente golpe solo se abre tras el corte activo, impidiendo machaque descontrolado).
- **Golpe 2 (`ATTACK_2`)**:
  - `total_frames`: 28 frames (~0.46s).
  - `active_start`: 6 frames (~0.10s).
  - `active_end`: 17 frames (~0.28s).
  - `combo_cancel_frame`: 17 frames.
  - `step_frames`: 10 frames con impulso moderado.
- **Golpe 3 (`ATTACK_3` - Finisher)**:
  - `total_frames`: 38 frames (~0.63s).
  - `active_start`: 8 frames (~0.13s de elevación y anticipación pesada).
  - `active_end`: 22 frames (~0.36s).
  - `step_frames`: 14 frames de lunge hacia adelante.
  - Mayor inercia de recuperación (16 frames de freno).
- **Ataque Cargado 360° (`CHARGE_ATTACK`)**:
  - `total_frames`: 36 frames (~0.60s).
  - `active_start`: 4 frames.
  - `active_end`: 26 frames.

### RN-02: Sincronización de Animaciones Visuales y Curva de Latigazo
En `GodotCharacterVisualAdapter`:
- Actualizar los factores de tiempo en `_apply_combat_weapon_and_slash_pose` para que la curva `CombatMotionCurves.calculate_whip_curve` y `calculate_slash_alpha` se sincronicen exactamente con la duración extendida de cada golpe (en lugar del `stepped_time * 5.0` acelerado anterior):
  - `dur1 = 26.0 / 60.0` (~0.433s).
  - `dur2 = 28.0 / 60.0` (~0.466s).
  - `dur3 = 38.0 / 60.0` (~0.633s).
  - `dur_spin = 36.0 / 60.0` (~0.600s).
- La estela de corte (`SlashArcMesh` y `SpinAttackDiscMesh`) debe aparecer en la fase de corte activo y desvanecerse durante la recuperación.

### RN-03: Sustitución de Espada por Modelo PSX (*Executioner*)
En `GodotCharacterVisualAdapter`:
- Instanciar el modelo de arma `res://assets/models/weapon/Executioner/1C.WEP.gltf` en `_sword_pivot`.
- Calibrar su escala, rotación y posición en `RightHandSocket` para que la empuñadura descanse de forma natural en la mano del personaje y la hoja apunte hacia adelante/arriba con el tamaño heroico adecuado (~$0.8\text{m} - 1.0\text{m}$ de largo visual).
- Eliminar las cajas procedurales previas (`SwordHiltMesh`, `SwordGuardMesh`, `SwordBladeMesh`).

### RN-04: Textura Original PSX y Eliminación del Escudo
- Conservar la textura original pixel art de PSX (`1C.WEP_posed_0.png` / mapa embebido) con filtrado `filter_nearest` y `unshaded` o `vertex_lighting` compatible con la estética retro.
- Retirar/ocultar el escudo (`_shield_mesh.visible = false` o no instanciarlo), dejando la mano izquierda libre para un estilo de espadachín de acción.

---

## 3. Escenarios de Aceptación (Gherkin)

```gherkin
Escenario: Cadencia y tiempos de combo estilo Zelda / FFCC
  Dado que el personaje inicia un ataque Melee
  Cuando ejecuta el Golpe 1 (ATTACK_1)
  Entonces la duración total del estado es de 26 frames (0.43s)
  Y no se puede encadenar el Golpe 2 antes del frame 16 (combo cancel window)
  Y la animación visual de corte y el latigazo elástico duran los 26 frames completos

Escenario: Remate contundente con inercia en Golpe 3
  Dado que el personaje encadena el Golpe 3 (Finisher)
  Cuando se ejecuta la animación
  Entonces el ataque dura 38 frames (0.63s) con una elevación de 8 frames y remate descendente pesado

Escenario: Integración del arma PSX Executioner sin escudo
  Dado que el Clavat se instancia en el mundo o en el Showroom
  Cuando se construyen los sockets de equipamiento
  Entonces el arma instanciada es el modelo Executioner (1C.WEP)
  Y el escudo no es visible en la mano izquierda
  Y la textura del arma preserva el estilo pixel art original de PSX
```
