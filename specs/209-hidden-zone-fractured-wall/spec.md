# Especificación: Zona Oculta con Muro Falso Fracturado y Cofre

- **ID**: `209-hidden-zone-fractured-wall`
- **Estado**: Completado
- **Fecha**: 2026-12-18

## 1. Objetivo y Resumen
Implementar un prefab reutilizable de **muro con fracción rompible y textura de grieta** bajo arquitectura Clean Core (`RefCounted`) y Editor-First (`@tool` / `@export`), diseñado para ocultar zonas secretas en mazmorras (en particular `poc_dungeon/stages/stage_05.tscn`). El muro se compone de **dos tramos laterales fijos** y una **sección central rompible** (todos ajustables desde el Inspector). La sección rompible muestra una **textura pixel-art retro NDS con transparencia** (`filter_nearest`) en **2 estados** (grieta sutil intacta e intensa tras el primer golpe) para que el jugador identifique claramente dónde golpear. Resiste **2 golpes melee**, entrega feedback táctil (micro-shake + hitstop) y al colapsar solo desaparece la fracción rompible dejando un pasadizo abierto hacia la zona oculta con el **cofre reutilizable con una poción**.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Integridad por Golpes):** La fracción rompible inicia con `max_hits = 2` (configurable en Core y expuesto con `@export`). Cada golpe melee válido reduce la integridad en `1`.
- **RN-02 (Deduplicación por `swing_id`):** Un mismo ataque (`swing_id`) solo puede dañar al muro una vez, evitando que el primer tajo consuma ambos golpes en frames consecutivos.
- **RN-03 (Feedback en Golpe Intermedio):** Cuando la fracción rompible recibe daño y sigue en pie (`current_hits > 0`), ejecuta feedback de impacto: micro-shake, hitstop breve, flash/vibración local solo en la fracción rompible y cambio a la textura de grieta intensa (`fractured_wall_crack_stage2.png`).
- **RN-04 (Colapso Parcial al Llegar a 0):** Al recibir el golpe final (`current_hits == 0`), solo la **fracción rompible** desactiva su colisión y desaparece, manteniendo los dos tramos laterales fijos en pie para formar el pasadizo hacia la zona oculta.
- **RN-05 (Geometría Paramétrica de 3 Secciones):** El muro se calcula de forma determinista con `wall_size` (ancho, alto, profundidad), `breakable_width` y `breakable_offset_x`, manteniendo la fracción rompible siempre dentro del ancho total del muro.
- **RN-06 (Señalización Visual con Textura Retro NDS):** La fracción rompible superpone una textura PNG pixel-art transparente con `filter_nearest` en ambas caras (frontal y trasera) en 2 estados: grieta sutil (`INTACT`) e intensa (`CRACKED`).
- **RN-07 (Cofre Reutilizable con Poción):** Se reutiliza el prefab de cofre configurado para entregar una **poción** al jugador al abrirlo detrás del muro oculto.
- **RN-08 (Aislamiento Clean Core):** La máquina de estados, conteo de golpes, evaluación AABB y cálculo geométrico de secciones viven en `game/src/core/` (`RefCounted`), sin dependencias de `SceneTree` o nodos 3D.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Layout de 3 secciones
- **Dado** un muro con `wall_size.x = 6.0`, `breakable_width = 2.0` y `breakable_offset_x = 0.0`
- **Cuando** se calcula el layout de secciones
- **Entonces** el tramo izquierdo mide `2.0` (centrado en `-2.0`), la fracción rompible mide `2.0` (centrada en `0.0`) y el tramo derecho mide `2.0` (centrado en `+2.0`).

### Escenario 2: Primer golpe melee a la fracción rompible
- **Dado** un muro intacto (`max_hits = 2`, `current_hits = 2`)
- **Cuando** el jugador golpea la fracción rompible (`swing_id = 1`)
- **Entonces** la integridad baja a `1`, la textura de grieta cambia al estado intenso (`stage2`), solo la fracción rompible vibra/flashea y permanece sólida.

### Escenario 3: Segundo golpe melee colapsa solo la fracción rompible
- **Dado** una fracción rompible con `1` golpe restante
- **Cuando** el jugador golpea con un nuevo ataque melee (`swing_id = 2`)
- **Entonces** la integridad llega a `0`, se desactiva la colisión y visibilidad únicamente de la fracción rompible y los tramos laterales fijos permanecen sólidos.

### Escenario 4: Mismo swing no cuenta doble
- **Dado** una fracción rompible intacta
- **Cuando** el hitbox intersecta dos veces con el mismo `swing_id`
- **Entonces** el segundo evento se ignora y la integridad queda en `1`.

### Escenario 5: Cofre oculto otorga poción
- **Dado** que el jugador atraviesa el pasadizo abierto
- **Cuando** interactúa con el cofre reutilizado colocado detrás
- **Entonces** se abre y añade una poción al inventario del jugador.
