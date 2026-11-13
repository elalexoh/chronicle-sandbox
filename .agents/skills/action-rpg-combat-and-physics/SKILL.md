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

## 2. Arquitectura de Combate Cuerpo a Cuerpo (`[A]` y `[B]->[A]`)
1. **Máquina de Estados de Ataque en `src/core/`**:
   - `IDLE / LOCOMOTION` -> `ATTACK_1` -> `ATTACK_2` -> `ATTACK_3 (Finisher)` mediante ventanas de *input buffering* medidas en frames de `60 Hz`.
   - **Ataque Cargado**: Al mantener `[A]` más allá del umbral `charge_threshold_frames`, al soltar `[A]` se ejecuta `CHARGE_ATTACK`.
   - **Ataque Aéreo (`JUMP_ATTACK`)**: Si `not is_on_floor` y se presiona `[A]`, se ejecuta un corte descendente hasta tocar suelo.
2. **Hitbox / Hurtbox Desacoplados**:
   - El cálculo de impacto (`CombatResolverCore`) evalúa datos puros (`AttackData`, `DefenseStats`, posición/dirección) y devuelve un resultado inmutable (`HitResult`: daño final, vector de `knockback`, duración de `hitstop_frames`, flag de crítico).
   - Los nodos `Area3D` en `src/adapters/` solo detectan solapamiento espacial y delegan la resolución a `CombatResolverCore`.

## 3. Feedback de Impacto y Drops Físicos en el Suelo
1. **Feedback Retro**:
   - **Hitstop**: Congelamiento breve de la animación/movimiento del atacante y defensor durante `N` frames (`2` a `5` frames a 60 Hz) al conectar un golpe.
   - **Parpadeo y Números Flotantes**: Invulnerabilidad breve post-impacto con parpadeo de material y emisión de números de daño pixel-art con parábola ascendente corta.
2. **Drops Físicos (Loot Bounce)**:
   - Al derrotar un enemigo o romper/abrir un contenedor, `LootTableCore` genera ítems (`Magicite`, Pociones, Guiles, Materiales) que salen despedidos con un impulso parabólico determinista y rebotan en el suelo (`ground_y`) antes de quedar listos para recolección.
