# Especificación: Condicionamiento del Anillo de Carga a Debug Hitbox

- **Spec ID**: `specs/55-charge-indicator-hitbox-guard`
- **Fecha**: 2026-11-13
- **Estado**: Aprobado / En Progreso
- **Fase**: SDD Fase 1 (Specify)

---

## 1. Contexto y Problema

Al mantener presionado el botón de ataque para ejecutar el ataque cargado (Spin Slash), el personaje entra en el estado `STATE_CHARGING`. Durante este estado, se desplegaba de forma incondicional un cilindro morado/violeta (`_slash_effect_mesh` con `Color(0.55, 0.38, 1.0, 0.36)`) en el suelo.

A diferencia del resto de los estados de ataque (`ATTACK_1`, `ATTACK_2`, `ATTACK_3`, `CHARGE_ATTACK`), donde `_slash_effect_mesh` está estrictamente condicionado a la bandera de depuración `show_hitbox` (`_config.show_debug_hitbox`), en `STATE_CHARGING` se mostraba permanentemente en gameplay normal, percibiéndose como un artefacto/bug visual.

---

## 2. Requerimientos Funcionales

- **RF-01 (Protección de Debug Hitbox en Carga)**: En `GodotCharacterVisualAdapter`, el renderizado de `_slash_effect_mesh` dentro de `STATE_CHARGING` debe estar protegido por la condición `show_hitbox` (`_config != null and _config.show_debug_hitbox`), igual que en el resto de los estados de ataque.
- **RF-02 (Cero Artefactos en Gameplay Normal)**: Cuando `show_debug_hitbox == false` (valor por defecto en producción y niveles de juego), el cilindro morado debe permanecer invisible (`visible = false`) durante la carga.
- **RF-03 (Paridad con Debug Mode)**: Si el desarrollador o diseñador activa explícitamente `show_debug_hitbox = true`, el indicador cilíndrico morado debe desplegarse y pulsar normalmente para verificar el área de carga.

---

## 3. Criterios de Aceptación

1. En gameplay normal (`show_debug_hitbox = false`), al mantener `[A]` y transicionar a `STATE_CHARGING`, `_slash_effect_mesh.visible` debe ser `false`.
2. Al activar `show_debug_hitbox = true`, `_slash_effect_mesh.visible` debe ser `true` en `STATE_CHARGING`.
3. Todos los tests existentes y nuevos deben ejecutarse limpiamente sin fallos (`261/261` pasando).
