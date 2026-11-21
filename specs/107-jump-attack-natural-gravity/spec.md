# Especificación: Jump Attack sin Resistencia Aérea (Gravedad Natural y Tuning en Inspector)

- **ID**: `107-jump-attack-natural-gravity`
- **Estado**: Completado
- **Fecha**: 2026-11-20

## 1. Objetivo y Resumen
Eliminar la sensación de flotación/resistencia en el aire al iniciar `STATE_JUMP_ATTACK`: por defecto el personaje no se suspende (*hangtime = 0*) ni frena su arco de salto, sino que continúa cayendo con la gravedad natural del salto y conserva su inercia horizontal. Además, se exponen los parámetros de *hangtime* y caída en el Inspector de `GodotPlayerController` (`Editor-First`) para ajustarlos en vivo sin editar código.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Cero Hangtime por Defecto)**: `MeleeCombatConfig.jump_attack_hangtime_frames` pasa de `5` a `0` por defecto, eliminando la fase de suspensión aérea que frenaba la caída al pulsar ataque en el aire.
- **RN-02 (Caída con Gravedad Natural)**: Cuando `jump_attack_use_natural_gravity = true` (valor por defecto), `GodotPlayerController` no sobreescribe `velocity.y` ni frena `velocity.x/z` durante el `Jump Attack` en el aire; el cuerpo sigue la parábola y gravedad normales de `PlayerLocomotionCore`. Si el diseñador desactiva `jump_attack_use_natural_gravity`, se aplica el *plunge* configurable.
- **RN-03 (Controles Editor-First en Inspector)**: Exponer en `GodotPlayerController` (bajo `@export_group("Combat & Hitstop")`) las propiedades `jump_attack_hangtime_frames`, `jump_attack_use_natural_gravity` y `jump_attack_plunge_speed_mps` sincronizadas con `MeleeCombatConfig`.
- **RN-04 (Compatibilidad con Aterrizaje Spec 106)**: Al tocar el suelo, se mantiene intacta la recuperación firme y cancelable (`is_jump_attack_landing()`), la transición a `Durazno_Land`, el *squash* y los efectos de impacto.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Ataque aéreo sin resistencia ni flotación
- **Dado** un personaje en el aire con velocidad vertical negativa o ascendente
- **Cuando** inicia `STATE_JUMP_ATTACK` con la configuración por defecto (`hangtime = 0`, `use_natural_gravity = true`)
- **Entonces** `is_jump_attack_hangtime()` es `false` desde el frame 1 y la velocidad vertical y horizontal continúan gobernadas por la gravedad natural del salto sin frenarse.

### Escenario 2: Ajuste fino desde el Inspector
- **Dado** un `GodotPlayerController` en editor o runtime
- **Cuando** el diseñador cambia `jump_attack_hangtime_frames` o desactiva `jump_attack_use_natural_gravity`
- **Entonces** `MeleeCombatConfig` refleja los nuevos valores de inmediato para probar *hangtime* o *plunge* sin recompilar.

## 4. Casos Borde y Manejo de Errores
- Si `jump_attack_hangtime_frames` se ajusta a `0` o negativo, se clampéa a `>= 0` para evitar estados inválidos.
- En el cálculo visual de `GodotCharacterVisualAdapter` (`STATE_JUMP_ATTACK`), `hangtime_ratio` debe respetar `0.0` cuando no hay *hangtime*, evitando ocultar `_slash_arc_mesh` en los primeros frames si el ataque empieza de inmediato.

## 5. Fuera de Alcance (Out of Scope)
- Cambios en las animaciones FBX de Blender (`Durazno_Jump_Attack`) o en combos terrestres (`ATTACK_1/2/3`).
