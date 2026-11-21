# Especificación: Wyvern como Entidad Instanciable Universal y Base de Combate

- **ID**: `97-wyvern-instantiable-entity`
- **Estado**: Borrador
- **Fecha**: 2026-11-19

## 1. Objetivo y Resumen
Convertir al Wyvern (`wyvern_boss.tscn` + `GodotWyvernBoss`) en una entidad instanciable universal del juego, equivalente en flujo de trabajo a `player_character.tscn`: arrastrable directamente en el Editor de Godot sobre cualquier escena libre (`forest_level.tscn`, `hub_level.tscn`) o mapa modular del Tutorial (`StageMapRoot` como `stage_01_movement.tscn`), visible y funcional al iniciar el juego.

Además, dotarlo de una animación base `IDLE` (pose de pie en reposo cuando el `.glb` aún no incluya el clip `"Idle"`), integrarlo con el sistema de combate existente (`CombatResolverCore` / `CombatTargetCore`) para que pueda recibir daño y morir, y dejar sentadas las bases arquitectónicas en `src/core/` (`WyvernBossCore`) para su futura IA de jefe a 60 Hz.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Instanciación Universal Editor-First en Stages y Escenas Libres)**:
  - La buena práctica del proyecto es arrastrar directamente `res://src/scenes/bosses/wyvern_boss.tscn` en la escena (aprovechando su modo `@tool` para previsualización en vivo) sin requerir un nodo marcador separado.
  - `GodotStageMapReader` debe detectar y extraer automáticamente cualquier nodo `GodotWyvernBoss` presente en un `StageMapRoot` (conservando su posición, rotación, escala y propiedades `@export` configuradas en el editor), y `GodotStageLoader` / `tutorial_level.gd` deben instanciarlo y activarlo dentro del stage en tiempo de ejecución.
- **RN-02 (Estado y Pose `IDLE` por Defecto)**:
  - Se añade `IDLE` como primera opción del enum `WyvernAnimation` (`IDLE`, `WALK`, `RUN`, `DEATH`) y como valor por defecto tanto en `GodotWyvernBoss` como en `wyvern_boss.tscn`.
  - Si el modelo `.glb` asignado contiene una animación llamada `"Idle"` (o coincidente), se reproduce en bucle. Si no existe (estado actual del asset), el `AnimationPlayer` se detiene en la pose base de pie (`stop()` / reset a pose neutra), evitando reproducir `Death` o `Walk` por defecto.
- **RN-03 (Integración como Objetivo Atacable de Combate)**:
  - El Wyvern se registra como objetivo de combate compatible con `CombatResolverCore` / `CombatTargetCore` cuando el nivel cuenta con arena de combate (`GodotCombatArenaAdapter` o controlador equivalente).
  - Expone parámetros de combate editables en el Inspector (`max_hp`, `enable_combat`, etc.).
  - Al recibir daño cuerpo a cuerpo o mágico, descuenta HP, emite feedback visual de impacto (parpadeo/números de daño) y al llegar a `0 HP` transiciona a estado muerto reproduciendo la animación `Death`.
- **RN-04 (Base Core Pura para Futura IA de Jefe)**:
  - Se crea una entidad pura en `game/src/core/` (`WyvernBossCore`, heredando de `RefCounted`, cero dependencia de `SceneTree`) que encapsula:
    - Estado de máquina (`IDLE`, `DEAD`, extensible a `PATROL`, `CHASE`, `ATTACK`).
    - Gestión de HP, recepción de daño y consulta de `is_alive()`.
    - Método `tick(delta_fx: int)` a 60 Hz preparado para albergar la lógica de IA en futuras especificaciones.
- **RN-05 (Invariabilidad entre Escenas / Clean Architecture)**:
  - Toda lógica de estado y combate vive en `src/core/`; los scripts de nivel (`tutorial_level.gd`, `forest_level.gd`) no duplican lógica específica del Wyvern.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Wyvern colocado en `stage_01_movement.tscn` visible al iniciar el juego
- **Dado** que `wyvern_boss.tscn` está instanciado dentro de `stage_01_movement.tscn` con su posición y rotación configuradas en el editor.
- **Cuando** el jugador inicia la Mazmorra Tutorial y carga el Stage 1.
- **Entonces** el Wyvern aparece en el escenario en la posición y orientación exactas del editor, con su colisión y etiqueta configuradas.

### Escenario 2: Pose `IDLE` de pie sin animación `"Idle"` en el `.glb`
- **Dado** un `GodotWyvernBoss` con `active_animation = IDLE` cuyo `.glb` solo contiene `Walk`, `Run` y `Death`.
- **Cuando** se carga en el editor (`@tool`) o al iniciar la partida.
- **Entonces** el Wyvern permanece de pie en su pose base sin reproducir `Death`, `Walk` ni lanzar errores; si en el futuro se añade una animación `"Idle"` al `.glb`, la reproduce automáticamente.

### Escenario 3: Combate, recepción de daño y muerte
- **Dado** un Wyvern instanciado en un nivel con combate activo (`max_hp > 0`).
- **Cuando** el jugador lo golpea con ataques cuerpo a cuerpo o hechizos hasta reducir su HP a `0`.
- **Entonces** cada impacto reduce el HP en `WyvernBossCore`, muestra feedback de daño y, al llegar a `0 HP`, cambia su estado a muerto y reproduce la animación `Death`.

### Escenario 4: Múltiples instancias y escenas sin Wyvern
- **Dado** un stage con múltiples instancias de Wyvern o un stage sin ningún Wyvern.
- **Cuando** se lee y carga el stage mediante `GodotStageMapReader` y `GodotStageLoader`.
- **Entonces** cada Wyvern mantiene su propio estado de HP independiente; y los stages sin Wyvern continúan funcionando sin advertencias ni regresiones.

## 4. Casos Borde y Manejo de Errores
- **Asset `.glb` sin clip `"Idle"`**: No debe emitir `push_error`; debe detener el `AnimationPlayer` en pose neutra de pie.
- **Escena sin `GodotCombatArenaAdapter`**: El Wyvern debe seguir siendo instanciable y visible con su colisión y animación `IDLE` sin fallar por referencias nulas al sistema de combate.
- **Recarga / transición entre stages**: Al cambiar del Stage 1 al Stage 2, las instancias de Wyvern del Stage 1 deben limpiarse correctamente junto con el decorado/entidades del stage sin fugas de memoria (`0` leaks en `.\test.cmd`).

## 5. Fuera de Alcance (Out of Scope)
- Máquina de estados de IA activa del Wyvern (persecución, patrulla, ataques propios contra el jugador, vuelo o patrones de jefe).
- Creación o modificación de clips de animación dentro del archivo binario `wyvern.glb`.
- Barra de vida de jefe dedicada en el HUD superior/inferior.
