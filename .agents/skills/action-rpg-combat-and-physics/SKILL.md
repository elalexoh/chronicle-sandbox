---
name: action-rpg-combat-and-physics
description: >-
  Patrones de diseño para mecánicas Action-RPG estilo FFCC DS: aritmética punto fijo FX32 a 60 Hz,
  cruceta de 8 direcciones, máquina de estados de combate cuerpo a cuerpo (combos, carga, salto),
  Hitbox/Hurtbox desacoplados, hitstop, knockback, números de daño y drops físicos en el suelo.
---

# Skill: Mecánicas Action-RPG, Combate y Física NDS (`action-rpg-combat-and-physics`)

Esta skill guía el diseño e implementación de los sistemas de juego de *FFCC: Ring of Fates / Echoes of Time* manteniendo determinismo matemático y separación estricta en `src/core/`.

## 1. Convenciones Matemáticas NDS (`FX32` y `60 Hz`)
1. **Escala Punto Fijo (`FX32`)**:
   - `FX_ONE = 0x1000 = 4096` equivale a `1.0` unidad por frame a `60 Hz`.
   - Conversión a unidades por segundo: `valor_por_segundo = (valor_fx32 / 4096.0) * 60.0`.
2. **Cruceta de 8 Direcciones (`45°`)**:
   - El movimiento y orientación del personaje en combate o locomoción se cuantiza a 8 ángulos cardinales/diagonales (`0°, 45°, 90°, 135°, 180°, -135°, -90°, -45°`).

## 2. Arquitectura de Combate Cuerpo a Cuerpo y Game Feel (`[A]` y `[B]->[A]`)
1. **Responsividad de Input (`60 Hz`) en `src/core/`**:
   - **Input Buffering (`6-10` frames)**: Almacenar pulsaciones de ataque (`[A]`) o salto (`[B]`) previas a la disponibilidad del estado para encadenar combos y saltos sin clics perdidos.
   - **Coyote Time (`4-6` frames) y Jump Cut**: Permitir salto breve tras dejar el suelo y recortar velocidad vertical ascendente al soltar `[B]` pronto.
2. **Máquina de Estados de Ataque en `src/core/`**:
   - `IDLE / LOCOMOTION` -> `ATTACK_1` -> `ATTACK_2` -> `ATTACK_3 (Finisher)` subdivididos en fases deterministas (`WINDUP` -> `ACTIVE` -> `RECOVERY`) medidas en frames de `60 Hz`.
   - **Cancel Windows**: Permitir cancelar `RECOVERY` con el siguiente combo o esquive tras superar `ACTIVE` (o al confirmar impacto `hit_confirmed`).
   - **Ataque Cargado**: Al mantener `[A]` más allá del umbral `charge_threshold_frames`, al soltar `[A]` se ejecuta `CHARGE_ATTACK`.
   - **Ataque Aéreo (`JUMP_ATTACK`)**: Si `not is_on_floor` y se presiona `[A]`, se ejecuta un corte descendente hasta tocar suelo.
3. **Hitbox / Hurtbox Desacoplados**:
   - El cálculo de impacto (`CombatResolverCore`) evalúa datos puros (`AttackData`, `DefenseStats`, posición/dirección) y devuelve un resultado inmutable (`HitResult`: daño final, vector de `knockback`, duración de `hitstop_frames`, flag de crítico).
   - Los nodos `Area3D` en `src/adapters/` solo detectan solapamiento espacial y delegan la resolución a `CombatResolverCore`.

## 3. Feedback de Impacto (Juice) y Drops Físicos en el Suelo
1. **Feedback Retro y Contundencia**:
   - **Hitstop + Micro-Shake**: Congelar animación/movimiento del atacante y defensor durante `2` a `6` frames a 60 Hz (`6-8` en críticos/finishers), manteniendo micro-vibración lateral en el `VisualPivot` golpeado.
   - **Hit Flash, Trauma y Números Flotantes**: Invulnerabilidad breve post-impacto con `hit_flash` por shader (`2-4` frames), pulso de trauma en cámara y números de daño pixel-art con pop de escala (`1.4x -> 1.0x`) y parábola ascendente corta.
2. **Drops Físicos (Loot Bounce)**:
   - Al derrotar un enemigo o romper/abrir un contenedor, `LootTableCore` genera ítems (`Magicite`, Pociones, Guiles, Materiales) que salen despedidos con un impulso parabólico determinista y rebotan en el suelo (`ground_y`) antes de quedar listos para recolección.
