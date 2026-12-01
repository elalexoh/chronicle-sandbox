# Especificación: Eliminar Feedback Visual de Círculo Amarillo en Lift Missed (`100-remove-lift-missed-ring`)

## 1. Contexto y Problema
Al presionar el botón de levantar objetos (`[X]` de Nintendo DS, mapeado al botón `Y` / `JOY_BUTTON_Y` en mando Xbox) sin tener ningún objeto cercano, `LiftAndCarryCore` invoca `on_lift_missed` -> `GodotCombatArenaAdapter.handle_lift_missed(...)`.

Actualmente `handle_lift_missed`:
1. Instancia un `CylinderMesh` plano de color amarillo (`LiftReachPulse`) en el suelo y lo registra en `_spell_bursts`.
2. Instancia un texto flotante `"[Levantar: Manos vacías]..."`.
3. Como `_spell_bursts` solo se actualiza dentro de `_update_magic_visuals(delta)`, en escenas sin magia activa del arena ese círculo amarillo nunca se limpia y queda dibujado en el suelo de forma permanente.

Además, por diseño de gameplay, la acción de agarrar/levantar objetos no debe mostrar feedback visual de anillo ni texto en el suelo cuando se falla (solo levantar el objeto cuando hay uno al alcance).

## 2. Requerimientos Funcionales
- **RF-01**: `GodotCombatArenaAdapter.handle_lift_missed(world_position, facing_rad)` no debe instanciar `LiftReachPulse` ni ningún mesh/anillo en el suelo.
- **RF-02**: `GodotCombatArenaAdapter.handle_lift_missed(...)` no debe instanciar texto flotante (`Label3D`) en el escenario.
- **RF-03**: El contrato `InteractionFeedbackPort.on_lift_missed` y la emisión desde `LiftAndCarryCore` se mantienen intactos para preservar compatibilidad de Core y tests existentes.

## 3. Criterios de Aceptación
- Al llamar a `GodotCombatArenaAdapter.handle_lift_missed(...)`, no se agregan nodos hijos nuevos (`LiftReachPulse`, `Label3D`, etc.) bajo `_arena_root`.
- Toda la suite de pruebas (`.\test.cmd`) pasa al 100% sin regresiones.
