# Especificación: Ajuste de Knockback de Combate en el Inspector (Editor-First)

- **ID**: `85-editor-friendly-knockback-tuning`
- **Estado**: Completado
- **Fecha**: 2026-11-16

## 1. Objetivo y Resumen
Permitir ajustar desde el **Inspector del Editor de Godot** cuánto retrocede un enemigo (*knockback*) y qué tan rápido frena cuando es golpeado, tanto de manera **individual por enemigo** en los marcadores del mapa (`CombatTargetMarker`) como de manera **global en el jugador** (`GodotPlayerController`).

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Ajuste Individual en `CombatTargetMarker` y `CombatTargetCore`)**:
  - Exponer en `CombatTargetMarker`:
    - `@export_range(0.0, 3.0, 0.05) var knockback_multiplier: float = 1.0`: Escala la fuerza de retroceso que recibe ese enemigo (`0.0` = inamovible, `0.5` = mitad de empuje, `1.0` = normal, `2.0` = doble empuje).
    - `@export_range(0.10, 0.98, 0.02) var knockback_damping: float = 0.80`: Factor de frenado por frame a 60 Hz (valores menores frenan en seco más rápido; valores cercanos a `0.95` deslizan más lejos).
  - Si `is_stationary == true` o `knockback_multiplier <= 0.0`, la velocidad de retroceso resultante es `0.0`.
- **RN-02 (Ajuste Global en `GodotPlayerController`)**:
  - Exponer bajo `@export_group("Combat & Knockback Tuning")` en `GodotPlayerController`:
    - `attack_1_knockback_fx32: int = 1228` (`@export_range(0, 8192, 32)`)
    - `attack_2_knockback_fx32: int = 1433` (`@export_range(0, 8192, 32)`)
    - `attack_3_knockback_fx32: int = 2457` (`@export_range(0, 8192, 32)`)
    - `charge_attack_knockback_fx32: int = 2867` (`@export_range(0, 8192, 32)`)
    - `jump_attack_knockback_fx32: int = 1800` (`@export_range(0, 8192, 32)`)
    - `knockback_damping_per_frame: float = 0.80` (`@export_range(0.10, 0.98, 0.02)`)
  - Sincronizar reactivamente estos valores con la instancia `_combat_config` (`MeleeCombatConfig`) del jugador y compartir esa misma configuración con `CombatResolverCore` en `TutorialLevel` y `Main`.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Multiplicador de Knockback por Enemigo
- **Dado** un enemigo con `knockback_multiplier = 0.25` en su `CombatTargetMarker`.
- **Cuando** recibe un impacto con `knockback_fx32 = 1228`.
- **Entonces** su velocidad inicial de retroceso es exactamente el 25% de la velocidad estándar.

### Escenario 2: Ajuste Global de Knockback en el Jugador
- **Dado** un `GodotPlayerController` donde el diseñador ajusta `attack_1_knockback_fx32 = 400` y `knockback_damping_per_frame = 0.50` en el Inspector.
- **Cuando** el jugador golpea a un enemigo con el primer golpe del combo.
- **Entonces** `MeleeCombatCore` y `CombatResolverCore` utilizan los nuevos valores exportados.

## 4. Casos Borde y Manejo de Errores
- Valores negativos en `knockback_multiplier` se clampean a `0.0`.
- `knockback_damping` se clampea al rango `[0.0, 0.99]` para evitar aceleraciones infinitas.
