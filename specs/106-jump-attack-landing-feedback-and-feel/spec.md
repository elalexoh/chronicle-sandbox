# Spec 106: Mejora de Feedback, Aterrizaje y Ritmo del Jump Attack

## Contexto
El `Jump Attack` actual dispara los efectos de impacto en suelo (`_ground_impact_mesh`, *camera shake*, hierba) usando un porcentaje fijo de tiempo (`tj >= 0.70`) en vez de sincronizarse con el contacto real con el suelo, no aprovecha la transición a `Durazno_Land` ni el *squash* vertical de aterrizaje, corta la animación aérea si el salto es alto, y no permite cancelar la recuperación en suelo tras unos pocos frames.

## Requerimientos Funcionales
1. **Permanencia aérea hasta tocar el suelo (`MeleeCombatCore`)**:
   - Durante `STATE_JUMP_ATTACK` en el aire (`not _is_landing_recovery`), el personaje mantiene el estado de descenso hasta detectar `is_on_floor == true` (con un tope de seguridad `jump_attack_max_air_frames = 120`), evitando volver a `IDLE` en mitad del aire desde plataformas altas.
2. **Recuperación firme y cancelable (`MeleeCombatCore` + `GodotPlayerController`)**:
   - Al aterrizar (`_is_landing_recovery = true`), amortiguar el deslizamiento horizontal (`0.35x`) para clavar el golpe en el suelo.
   - A partir de `jump_attack_landing_cancel_frame` (frame `4`), permitir cancelar la recuperación inmediatamente si el jugador pulsa atacar (`STATE_ATTACK_1`) o moverse (`STATE_IDLE`).
   - Suavizar la aceleración vertical del *plunge* hacia `-get_jump_attack_plunge_speed()`.
3. **Feedback de impacto y aterrizaje sincronizado con el suelo (`GodotCharacterVisualAdapter`)**:
   - Sincronizar `_is_jump_attack_landing` desde `GodotPlayerController` al adaptador visual.
   - En el frame exacto de impacto en el suelo (`_is_jump_attack_landing` recién activado): disparar `trigger_landing_squash(-12.0)`, `trigger_impact_shake(0.055, 0.08)`, onda expansiva en el suelo (`_ground_impact_mesh`) y partículas de césped/viento si está sobre césped.
   - Durante `_is_jump_attack_landing`, ocultar `_slash_arc_mesh` y reproducir `Durazno_Land` con `landing_blend_time`.
   - Mientras sigue en el aire, sostener la pose de descenso de `Durazno_Jump_Attack` (`clampf(..., 0.0, 0.92)`).

## Criterios de Aceptación
- Desde alturas mayores a 2m, `STATE_JUMP_ATTACK` no vuelve a `IDLE` antes de tocar el suelo.
- Al tocar el suelo, `is_jump_attack_landing()` dispara la onda de impacto, *squash* y transición a `Durazno_Land` en el frame exacto de aterrizaje (y no antes en el aire).
- Tras `jump_attack_landing_cancel_frame` frames en suelo, moverse o pulsar ataque cancela la recuperación inmediatamente.
- `.\test.cmd` pasa al 100% con 0 fallos.
