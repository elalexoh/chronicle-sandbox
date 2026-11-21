# Especificación: Pulido de Combate, Transiciones Suaves, Líneas Cinéticas y Ataque Aéreo en Picada

- **Spec ID**: `specs/47-combat-polish-and-aerial-slam`
- **Fecha**: 2026-11-13
- **Estado**: En progreso (SDD Fase 1)

---

## 1. Visión General y Objetivos
Perfeccionar la experiencia de combate cuerpo a cuerpo del Clavat resolviendo 5 aspectos clave de jugabilidad y estética:
1. **Segundo Golpe (ATTACK_2)**: Convertir la trayectoria en un revés horizontal limpio de izquierda a derecha a la altura del torso, eliminando cualquier sensación de inversión o rotación torpe.
2. **Transición a Reposo (IDLE Recovery)**: Implementar una amortiguación inercial (*ease-out recovery* de 5 frames) para que el brazo y la espada frenen con gravedad natural antes de entrar en IDLE, eliminando el corte abrupto de animación.
3. **Límite de Suelo en Golpe 3 (Finisher)**: Calibrar la cinemática del tajo vertical para que la espada frene a ras de césped ($Y \approx 0.04\text{m}$) sin penetrar la geometría, disparando chispas y una micro-onda expansiva de impacto.
4. **Ataque Aéreo en Picada (Plunging Slam)**: Rediseñar el ataque aéreo (`[B] -> [A]`) para que el personaje se lance en picada diagonal hacia adelante con espada apuntando al suelo, generando un impacto sísmico en área al aterrizar y una breve pose de recuperación.
5. **Líneas Cinéticas Direccionales (Speed Lines)**: Añadir líneas cinéticas nítidas y afiladas a lo largo del arco de corte que enfaticen la velocidad y el impacto del tajo junto a las estelas.

---

## 2. Requerimientos Funcionales (RN)

### RN-01: Revés Horizontal Limpio en Golpe 2
En `GodotCharacterVisualAdapter`:
- `ATTACK_2` debe partir con el brazo derecho recogido en el flanco izquierdo ($X \approx -0.45\text{m}$, rotación $Y \approx 1.0$) y realizar un barrido horizontal amplio hacia el flanco derecho ($X \approx 0.45\text{m}$, rotación $Y \approx -1.0$) a la altura del pecho.
- El torso acompaña el movimiento girando de $+0.45$ a $-0.45$ rad.
- La estela `SlashArcMesh` y las líneas cinéticas deben trazarse horizontalmente de izquierda a derecha.

### RN-02: Transición Suavizada de Vuelta a IDLE
En `CharacterVisualCore` y `GodotCharacterVisualAdapter`:
- Al concluir cualquier ataque sin encadenar un combo, el personaje no salta instantáneamente a la pose neutra en 1 frame.
- Se implementa un estado de recuperación inercial (`is_recovering_to_idle` durante 5 frames ~0.08s) que interpola suavemente la pose de combate hacia la pose neutral de IDLE.

### RN-03: Límite Físico de Suelo en Golpe 3 con Impacto
En `GodotCharacterVisualAdapter`:
- En `ATTACK_3`, la rotación máxima descendente del brazo derecho y de la espada se acota para que la punta de la espada *Executioner* nunca descienda por debajo de $Y = 0.02\text{m}$.
- En el instante de máximo contacto con el suelo ($t \approx 0.40$), se instancia un destello de chispas y un anillo expansivo de impacto contra el suelo.

### RN-04: Ataque Aéreo en Picada (Plunging Slam)
En `MeleeCombatCore` y `GodotPlayerController`:
- Al ejecutar `[A]` en el aire (`STATE_JUMP_ATTACK`), el personaje no queda flotando:
  - Adopta una pose con espada apuntando hacia abajo y brazos tensos.
  - Aplica un impulso frontal moderado ($+Z$ según facing) y una aceleración gravitatoria hacia abajo ($Y < 0$).
  - Al detectar `is_on_floor()`, se transiciona al impacto en tierra: micro-hitstop, onda de choque expansiva en el suelo y una ventana de recuperación de aterrizaje de 8 frames.

### RN-05: Líneas Cinéticas de Velocidad (Speed Lines)
En `GodotCharacterVisualAdapter`:
- Instanciar una malla procedural de líneas cinéticas afiladas aditivas (`SpeedLinesMesh`) alineada con el plano del tajo que aparece sincronizada en la fase activa del corte ($t \in [0.20, 0.60]$).

---

## 3. Criterios de Aceptación (Gherkin)

```gherkin
Escenario: Trayectoria limpia de revés en Golpe 2
  Dado que el personaje ejecuta ATTACK_1
  Cuando presiona [A] para encadenar ATTACK_2
  Entonces la espada barre horizontalmente de izquierda a derecha a la altura del pecho
  Y el torso rota de izquierda a derecha de forma fluida

Escenario: Transición inercial al finalizar el ataque
  Dado que el personaje termina un ataque sin pulsar botones
  Cuando transiciona de vuelta a reposo
  Entonces el brazo y la espada se amortiguan suavemente hacia IDLE durante 5 frames
  Y no ocurre teletransporte de 1 frame

Escenario: Límite de suelo en Golpe 3
  Dado que el personaje ejecuta el finisher ATTACK_3
  Cuando la espada desciende al máximo
  Entonces la punta de la espada no desciende por debajo de Y = 0.02m
  Y se produce un destello de impacto en el suelo

Escenario: Ataque aéreo en picada con aterrizaje contundente
  Dado que el personaje salta en el aire
  Cuando presiona [A]
  Entonces desciende velozmente en picada hacia adelante con la espada hacia el suelo
  Y al tocar tierra genera un impacto en área y una breve pose de aterrizaje
```
