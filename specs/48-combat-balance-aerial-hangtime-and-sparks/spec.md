# Especificación: Rebalanceo de Impulso de Combate, Ataque Aéreo con Hangtime, Chispas Retro y Retiro de SpeedLines

- **Spec ID**: `specs/48-combat-balance-aerial-hangtime-and-sparks`
- **Fecha**: 2026-11-13
- **Estado**: En progreso (SDD Fase 1)

---

## 1. Visión General y Objetivos
Ajustar y pulir el combate cuerpo a cuerpo del Clavat con base en las observaciones de feedback:
1. **Rebalanceo de Impulso Frontal de Combo**: Reducir el excesivo impulso del tercer golpe (de 1800 a 950 fx32) y ajustar el golpe 2 (450 fx32), manteniendo una progresión fluida y controlada (Golpe 1: 0, Golpe 2: 450, Golpe 3: 950).
2. **Ataque Aéreo Mejorado con Hangtime**: Sustituir la caída en picada instantánea por una breve suspensión en el aire (*Hangtime* de 5 frames con espada alzada) seguida de un descenso en parábola suave hacia adelante con espada hacia abajo y aterrizaje contundente.
3. **Retiro de SpeedLines**: Eliminar completamente la malla `SpeedLinesMesh` y sus referencias.
4. **Impacto con Chispas Retro (Sparks Burst)**: Instanciar un emisor de partículas / chispas afiladas luminosas retro en la punta/plano de corte que saltan en la dirección del tajo.
5. **Micro-Sacudida de Impacto (Screen Shake)**: Sacudida sutil de cámara (1-2 frames, amplitud moderada $\le 0.05\text{m}$) exclusivamente al impactar el Finisher (Golpe 3) y el aterrizaje del ataque aéreo.

---

## 2. Requerimientos Funcionales (RN)

### RN-01: Progresión Armónica de Impulso Frontal
En `MeleeCombatConfig`:
- `attack_1_step_fx32: int = 0` (0 frames de avance).
- `attack_2_step_fx32: int = 450` (10 frames de micro-avance suave).
- `attack_3_step_fx32: int = 950` (12 frames de avance firme y controlado, reduciendo a la mitad el impulso desmedido de 1800).

### RN-02: Ataque Aéreo con Anticipación y Suspensión (Hangtime)
En `MeleeCombatCore` y `GodotCharacterVisualAdapter`:
- `jump_attack_hangtime_frames: int = 5`.
- Durante los primeros 5 frames en el aire, el Clavat congela la velocidad vertical (`velocity.y = 0`) elevando la espada sobre el hombro en pose de preparación.
- Pasado el hangtime, desciende con velocidad vertical moderada ($\approx -4.8\text{ m/s}$, `jump_attack_plunge_speed_fx32 = 330`) y avance frontal parabólico ($\approx +2.5\text{ m/s}$, `jump_attack_forward_step_fx32 = 170`).
- Al tocar tierra, se mantiene la pose de impacto de aterrizaje durante 8 frames con onda sísmica.

### RN-03: Eliminación de SpeedLinesMesh
En `GodotCharacterVisualAdapter`:
- Remover la generación, instanciación y renderizado de `_speed_lines_mesh`.
- Desacoplarlo limpiamente sin dejar fugas ni llamadas huérfanas.

### RN-04: Sistema de Chispas Retro Direccionales (Sparks Burst)
En `GodotCharacterVisualAdapter`:
- Crear `_sparks_particles` (`CPUParticles3D` estilizadas) o ráfaga de esquirlas luminosas con material `StandardMaterial3D` aditivo (`BLEND_MODE_ADD`, `SHADING_MODE_UNSHADED`).
- Se emiten en ráfagas cortas de 8-12 partículas proyectadas en la dirección del tajo en la fase activa del corte.

### RN-05: Micro-Sacudida de Cámara de Impacto (Screen Shake)
En `FollowCameraCore` / `GodotPlayerController`:
- Soporte para micro-sacudida de impacto activada en el frame de choque del Golpe 3 (Finisher) y aterrizaje del ataque aéreo.
- Amplitud contenida ($\approx 0.04\text{m}$), decaimiento rápido en 2 frames.

---

## 3. Criterios de Aceptación (Gherkin)

```gherkin
Escenario: Progresión equilibrada de impulso en el combo
  Dado que el Clavat ejecuta el combo de 3 golpes
  Cuando se miden los impulsos de avance
  Entonces el Golpe 1 no desplaza al personaje
  Y el Golpe 2 avanza con un paso corto (450 fx32)
  Y el Golpe 3 avanza con paso firme (950 fx32) sin teleportarse ni volar desproporcionadamente

Escenario: Ataque aéreo con suspensión antes del descenso
  Dado que el personaje salta en el aire
  Cuando presiona [A] para el ataque aéreo
  Entonces se sostiene en el aire durante el hangtime (5 frames) con pose de preparación
  Y luego desciende en trayectoria suave hacia adelante hasta tocar suelo

Escenario: Remoción limpia de SpeedLines
  Dado que el adaptador visual se inicializa
  Entonces no existe el nodo SpeedLinesMesh en la jerarquía

Escenario: Emisión de chispas retro e impacto
  Dado que el personaje asesta un corte
  Cuando el tajo entra en su fase activa
  Entonces se emiten chispas direccionales en el plano del corte
  Y en el Golpe 3 se produce una micro-sacudida de impacto
```