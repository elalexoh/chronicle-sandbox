# Especificación: Zona Oculta con Muro Falso Fracturado y Cofre

- **ID**: `209-hidden-zone-fractured-wall`
- **Estado**: Completado
- **Fecha**: 2026-12-13

## 1. Objetivo y Resumen
Implementar un prefab reutilizable de **muro falso fracturado destructible** bajo arquitectura Clean Core (`RefCounted`) y Editor-First (`@tool` / `@export`), diseñado para ocultar zonas secretas en mazmorras (en particular `poc_dungeon/stages/stage_05.tscn`, donde el diseñador lo colocará manualmente). El muro resiste **2 golpes melee**, entrega feedback táctil (micro-shake + hitstop) y al colapsar desaparece liberando el paso hacia una zona oculta que contiene un **cofre reutilizable con una poción**.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Integridad por Golpes):** El muro fracturado inicia con `max_hits = 2` (configurable en Core y expuesto con `@export` en el prefab). Cada golpe melee válido reduce la integridad en `1`.
- **RN-02 (Deduplicación por `swing_id`):** Un mismo ataque (`swing_id`) solo puede dañar al muro una vez, evitando que el primer tajo consuma ambos golpes en frames consecutivos.
- **RN-03 (Feedback en Golpe Intermedio):** Cuando el muro recibe daño y sigue en pie (`current_hits > 0`), ejecuta feedback de impacto: micro-shake, hitstop breve, flash/vibración local del muro y notificación de impacto (para SFX/VFX).
- **RN-04 (Colapso al Llegar a 0):** Al recibir el golpe final (`current_hits == 0`), el muro entra en estado destruido, dispara micro-shake + hitstop de ruptura, desactiva su colisión y desaparece de la escena dejando el camino libre hacia la zona oculta.
- **RN-05 (Ocultamiento por Geometría):** Antes de colapsar, el muro bloquea física y visualmente el acceso a la zona trasera mediante su propia geometría y colisionador sólido, sin requerir techos ni nieblas dinámicas adicionales.
- **RN-06 (Prefab Editor-First Reutilizable):** El muro se entrega como escena prefab `.tscn` con propiedades `@export` organizadas (`@export_group`) para ajustar golpes, dimensiones/visual, intensidad de micro-shake y duración de hitstop desde el Inspector.
- **RN-07 (Cofre Reutilizable con Poción):** Se reutiliza el sistema/prefab de cofre existente del proyecto configurado para entregar una **poción** al jugador al abrirlo detrás del muro oculto.
- **RN-08 (Aislamiento Clean Core):** Toda la máquina de estados, conteo de golpes y validaciones viven en `game/src/core/` (`RefCounted`), sin dependencias de `SceneTree` o nodos 3D, con pruebas unitarias en `game/tests/unit/`.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Primer golpe melee al muro fracturado
- **Dado** un muro fracturado intacto (`max_hits = 2`, `current_hits = 2`) bloqueando un pasadizo
- **Cuando** el jugador lo golpea con un ataque melee (`swing_id = 1`)
- **Entonces** la integridad baja a `1`, el muro permanece sólido bloqueando el paso y se dispara micro-shake + hitstop de impacto sin destruir el muro.

### Escenario 2: Segundo golpe melee colapsa el muro
- **Dado** un muro fracturado con `1` golpe restante (`current_hits = 1`)
- **Cuando** el jugador lo golpea con un nuevo ataque melee (`swing_id = 2`)
- **Entonces** la integridad llega a `0`, se dispara micro-shake + hitstop de colapso, la colisión se desactiva y el muro desaparece revelando el acceso a la zona oculta.

### Escenario 3: Mismo swing no cuenta doble
- **Dado** un muro fracturado intacto (`current_hits = 2`)
- **Cuando** el hitbox del jugador vuelve a intersectar al muro dentro del mismo `swing_id = 1`
- **Entonces** el segundo evento es ignorado y la integridad se mantiene en `1`.

### Escenario 4: Cofre oculto otorga poción
- **Dado** que el jugador atravesó la zona oculta tras romper el muro
- **Cuando** interactúa con el cofre reutilizado colocado detrás
- **Entonces** el cofre se abre usando el flujo estándar y añade una poción al inventario del jugador.

## 4. Casos Borde y Manejo de Errores
- **Golpes después de colapsar:** Si un ataque o proyectil alcanza el área tras destruirse el muro, no debe re-disparar colapso ni errores de referencia nula.
- **`max_hits <= 0` configurado en editor:** El Core debe clamped/normalizar a mínimo `1` golpe para evitar muros pre-rotos o invencibles por error de configuración.
- **Inventario lleno al abrir cofre:** Se respeta el comportamiento estándar del cofre existente en el proyecto.

## 5. Fuera de Alcance (Out of Scope)
- Persistencia de muros rotos o cofres abiertos entre cargas/cambios de escena (se abordará en la futura spec de sistema de guardado).
- Simulación física de fragmentos/escombros 3D al romperse (el muro desaparece al colapsar; se deja hook de señal para futura mejora).
- Sistemas de techo oculto, máscara de niebla o shader de oscurecimiento sobre la sala trasera.
- Modificación directa de `stage_05.tscn` (el usuario instanciará el prefab manualmente).
