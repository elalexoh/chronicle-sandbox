---
name: game-feel-and-juice
description: >-
  Patrones de Game Feel, "Juice" y Animación 3D en Godot 4.x bajo arquitectura Clean Core:
  input buffering, coyote time, hitstop con micro-shake, hit flash por shader, squash & stretch
  procedural, cámara con trauma, arcos de tajo, variación de pitch en audio y barras de vida con
  ghost damage. Úsese al diseñar, implementar o pulir animaciones, combate, movimiento, cámara o UI.
---

# Skill: Game Feel, Juice y Animación 3D (`game-feel-and-juice`)

Esta skill guía cómo hacer que el juego se sienta **responsivo, contundente y vivo** (*juicy*) en Godot 4.x, respetando la arquitectura Clean Core (`src/core/` vs `src/adapters/`) y la accesibilidad `@export` en el Inspector.

## 1. Regla de Oro Arquitectónica (Core Determinista vs Juice Adapter)

1. **`game/src/core/` decide el *qué* y *cuándo* (60 Hz)**:
   - Calcula contadores de frames deterministas (`coyote_frames`, `jump_buffer_frames`, `attack_buffer_frames`, `hitstop_frames`, `invuln_frames`).
   - Emite eventos/comandos puros mediante puertos (`*FeedbackPort`, `CharacterVisualPort`) con semántica de juego (`HIT_CONNECTED`, `LANDED`, `CHARGED_READY`, `CRIT_HIT`), nunca nodos ni tweens.
2. **`game/src/adapters/` ejecuta el *cómo* se siente**:
   - Traduce eventos a `Tween`, shader uniforms (`hit_flash`), `GPUParticles3D`, `AudioStreamPlayer`, `VisualPivot.scale` y trauma de cámara.
   - **Tuning en Inspector**: Exponer intensidades, duraciones y curvas con `@export_group("Game Feel")` y `@export_range(...)` para ajuste sin tocar código.
   - **Seguridad Headless**: Todo `create_tween()` o acceso a árbol debe protegerse con `if is_inside_tree():` para que `.\test.cmd` nunca falle en pruebas unitarias sin escena.

---

## 2. Los 5 Pilares del Game Feel & Juice

### Pilar A: Responsividad de Controles (*Input Feel*)
- **Input Buffering (`6` a `10` frames a 60 Hz)**: Si el jugador pulsa `[A]` (ataque) o `[B]` (salto) justo antes de que termine el ataque o toque el suelo, guardar el input en buffer y ejecutarlo en el frame exacto de disponibilidad.
- **Coyote Time (`4` a `6` frames)**: Permitir saltar brevemente tras salir de una plataforma o cornisa.
- **Variable Jump Height (*Jump Cut*)**: Al soltar `[B]` mientras `velocity.y > 0`, multiplicar la velocidad vertical por un factor de corte (`0.45 - 0.55`) para saltos cortos precisos.
- **Cancel Windows**: Permitir cancelar la fase `RECOVERY` de un ataque con el siguiente golpe del combo o con salto/esquive solo si el ataque ya pasó sus frames `ACTIVE` (o tras confirmar impacto).

### Pilar B: Animación Expresiva y Movimiento Secundario
- **Estructura en 3 Fases (`WINDUP` -> `ACTIVE` -> `RECOVERY`)**:
  - *Wind-up (Anticipación)*: Pose comprimida/retraída breve (`3-6` frames) para telegrafiar el golpe.
  - *Active (Impacto)*: Snap instantáneo (`blend = 0.0` en `AnimationPlayer`) a la pose extendida + emisión de *Slash Arc*.
  - *Recovery (Seguimiento)*: Retorno suave (`blend = 0.08 - 0.12s`) hacia `IDLE` o `LOCOMOTION`.
- **Squash & Stretch Procedural en `VisualPivot`** (manteniendo colisión física intacta):
  - *Salto*: Estirar `(0.85, 1.22, 0.85)` y volver a `Vector3.ONE` con `Tween` (`TRANS_BACK`, `EASE_OUT`).
  - *Aterrizaje*: Aplastar `(1.22, 0.78, 1.22)` proporcional a la velocidad de caída.
  - *Golpe recibido*: Recoil rápido + vibración lateral.
- **Inclinación Dinámica (*Lean/Tilt*)**: Inclinar `VisualPivot` ligeramente hacia la dirección de movimiento (`3° - 6°`) o giro para dar sensación de peso.

### Pilar C: Contundencia de Impacto (*Combat Juice*)
- **Hitstop Asimétrico + Micro-Shake**: Congelar animación/física `2-5` frames (`6-8` en críticos/finishers) mientras el modelo golpeado vibra `±0.03` unidades en X/Z durante el freeze.
- **Hit Flash por Shader Uniform**: Activar `set_shader_parameter("hit_flash", 1.0)` durante `2-4` frames y bajar a `0.0` (nunca reemplazar `material_override` en runtime).
- **Knockback + Partículas Orientadas**: Empuje con fricción exponencial + chispas/estrellas orientadas hacia la normal del impacto + polvo en pies al arrancar, frenar o aterrizar.
- **Números de Daño Flotantes**: Pop de escala inicial (`1.4x -> 1.0x`), parábola corta y color diferenciado (blanco normal, dorado/grande crítico, verde curación).

### Pilar D: Cámara con Peso y Trauma
- **Trauma-Based Screen Shake**: Acumular `trauma` en `[0.0, 1.0]` con decaimiento lineal; aplicar desplazamiento proporcional a `trauma * trauma` para que los golpes leves vibren poco y los finishers sacudan con fuerza.
- **Camera Kick Direccional**: Desplazar brevemente la cámara `0.05 - 0.12` unidades en la dirección del impacto antes de volver por damping.
- **Damping Desacoplado por Eje**: Suavizado más lento en el eje `Y` durante saltos cortos para evitar mareo vertical; `look_ahead` sutil hacia donde mira el personaje.

### Pilar E: Audio-Visual Sync y UI Juice
- **Variación de Pitch**: Variar `pitch_scale` entre `0.92` y `1.08` en pasos, tajos y golpes repetidos para evitar fatiga auditiva.
- **Capas de Sonido**: Combinar *Whoosh* (al iniciar swing) + *Impact Crunch* (al conectar) + *Chime* (si es crítico o drop raro).
- **UI & Loot Juice**:
  - *Ghost Health Bar*: Barra principal baja al instante; barra secundaria blanca/amarilla drena con `0.25s` de retardo tras `0.15s` de pausa.
  - *Loot Bounce & Magnet*: Ítems rebotan con squash al tocar el suelo y aceleran hacia el jugador con escala pop al recogerse.

---

## 3. Recetas Listas para Copiar
Para implementaciones concretas en GDScript 2.0 y `.gdshader`, consultar:
- [Recetas Godot 4 de Juice y Animación](./references/godot4-juice-recipes.md)

## 4. Checklist Rápido de "Juice Audit"
Antes de dar por pulida una mecánica de gameplay:
- [ ] ¿Hay **anticipación** (visual o sonora) antes de la acción principal?
- [ ] ¿El **impacto/confirmación** combina al menos 2 canales (visual + audio + háptica/cámara)?
- [ ] ¿Los tweens matan cualquier tween previo activo (`if _tween: _tween.kill()`) para no pelearse en spam de clics?
- [ ] ¿Los parámetros de intensidad están expuestos con `@export` para el diseñador?
- [ ] ¿Todo el código de `src/core/` sigue libre de `Tween`, `Node` y `AudioStreamPlayer`?
