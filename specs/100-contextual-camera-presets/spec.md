# Especificación: Cámara Contextual Automática (Boss Panorámica, NPC Acción, Default)

- **ID**: `100-contextual-camera-presets`
- **Estado**: Completado
- **Fecha**: 2026-11-19

## 1. Objetivo y Resumen
Dotar a la cámara seguidora (`FollowCameraCore` + `GodotFollowCameraAdapter`) de un **selector contextual automático y agnóstico a la escena** (`ContextualCameraCore`) que cambie suavemente el preset de cámara según la situación del jugador:
- **Pelea con Bosses (aggro activo)** → `FollowCameraConfig.Preset.PANORAMIC`
- **Interacción / Diálogo con NPCs** → `FollowCameraConfig.Preset.ACTION`
- **Sin interacción ni combate con boss** → `FollowCameraConfig.Preset.DEFAULT`

El sistema opera de forma universal en cualquier nivel o escena (`TutorialLevel`, `ForestLevel`, `HubLevel`, etc.) sin cableado ad-hoc por mapa.

---

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Núcleo Puro `ContextualCameraCore` en `src/core/camera/`)**:
  - Clase `RefCounted` pura sin dependencias de `SceneTree`.
  - Recibe las señales/estados booleanos de contexto (`in_boss_combat: bool`, `in_npc_interaction: bool`) y devuelve el `FollowCameraConfig.Preset` resuelto:
    - Prioridad 1 (`in_npc_interaction = true`): `FollowCameraConfig.Preset.ACTION`.
    - Prioridad 2 (`in_boss_combat = true`): `FollowCameraConfig.Preset.PANORAMIC`.
    - Defecto (`ambos false`): `FollowCameraConfig.Preset.DEFAULT`.
  - Solo emite cambio cuando el preset resuelto difiere del anterior (evitando re-aplicar transiciones en cada frame).
- **RN-02 (Activación de `PANORAMIC` en Pelea con Bosses)**:
  - Un boss (`GodotWyvernBoss` o futuro boss en grupo `"wyvern_boss"` / `"boss_combat_entity"`) se considera en combate activo cuando está vivo (`is_alive()`) y su estado de IA es distinto de `IDLE`, `RETURNING` y `DEAD` (es decir, `CHASE`, `WINDUP`, `ATTACK`, `RECOVER`, `STAGGERED`).
  - Al morir el boss (`DEAD`), al ejecutar `reset_boss()` o al salir del rango de aggro/leash (`IDLE`/`RETURNING`), `in_boss_combat` pasa a `false` y la cámara vuelve suavemente a `DEFAULT`.
- **RN-03 (Activación de `ACTION` en Interacción con NPCs)**:
  - Se define un contrato/nodo universal de interacción con NPC (`GodotNpcInteractable` / grupo `"npc_interactable"`) con radio de proximidad, botón de interacción (`[E]` / `[Enter]` / `[A]` / `[B]`) y diálogo/estado activo (`is_interacting()`).
  - Al iniciar interacción con un NPC, `in_npc_interaction` pasa a `true` y la cámara transiciona suavemente a `ACTION`.
  - Al cerrar el diálogo o alejarse fuera del radio de interacción (`> exit_radius`), la interacción finaliza automáticamente y la cámara regresa a `DEFAULT` (o a `PANORAMIC` si hubiera un boss en aggro).
- **RN-04 (Transición Suave y Toggle `@export auto_contextual_camera`)**:
  - `GodotFollowCameraAdapter` expone `@export var auto_contextual_camera: bool = true`.
  - Cuando `auto_contextual_camera = true`, evalúa el contexto en `step_follow(delta)` consultando los grupos `"wyvern_boss"` y `"npc_interactable"`, aplicando `set_preset(resolved_preset, false)` (transición elástica suave).
  - Cuando `auto_contextual_camera = false`, la cámara respeta exclusivamente el preset manual seleccionado en el Inspector o por atajos.
- **RN-05 (Agnosticismo de Escena)**:
  - Toda la detección contextual reside en `GodotFollowCameraAdapter` + `ContextualCameraCore` (y `GodotNpcInteractable` reutilizable), sin duplicar lógica en `tutorial_level.gd`, `forest_level.gd` ni `hub_level.gd`.
- **RN-06 (NPC Cubito en `hub_level` con Texto 3D Superior)**:
  - Se instancia un `GodotNpcInteractable` en `hub_level` usando el modelo de Cubito (`res://assets/models/characters/kenney_character.glb`).
  - El nombre, prompt de interacción y texto de diálogo del NPC se muestran en un `Label3D` *billboard* encima del modelo 3D (al estilo de `BossLabel` del Wyvern y los portales).

---

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Entrada en pelea con Boss cambia a `PANORAMIC`
- **Dado** un jugador con cámara en `DEFAULT` y `auto_contextual_camera = true`
- **Cuando** un `GodotWyvernBoss` entra en aggro (`CHASE` / `WINDUP` / `ATTACK`)
- **Entonces** la cámara cambia suavemente al preset `FollowCameraConfig.Preset.PANORAMIC`.

### Escenario 2: Fin de pelea o Reset Boss vuelve a `DEFAULT`
- **Dado** la cámara en `PANORAMIC` durante una pelea con el Wyvern
- **Cuando** el Wyvern muere (`DEAD`), se presiona `Reset Boss`, o el jugador se aleja (`IDLE`/`RETURNING`)
- **Entonces** la cámara regresa suavemente al preset `FollowCameraConfig.Preset.DEFAULT`.

### Escenario 3: Interacción con NPC cambia a `ACTION` y al cerrar vuelve a `DEFAULT`
- **Dado** un `GodotNpcInteractable` en cualquier mapa y la cámara en `DEFAULT`
- **Cuando** el jugador inicia la interacción con el NPC
- **Entonces** la cámara transiciona suavemente a `FollowCameraConfig.Preset.ACTION`, y al terminar la interacción o alejarse regresa a `FollowCameraConfig.Preset.DEFAULT`.

### Escenario 4: Desactivación mediante `@export auto_contextual_camera = false`
- **Dado** `auto_contextual_camera = false` en `GodotFollowCameraAdapter`
- **Cuando** un boss entra en aggro o se interactúa con un NPC
- **Entonces** la cámara conserva su preset actual sin cambiar automáticamente.

---

## 4. Casos Borde y Manejo de Errores
- **Múltiples bosses en escena**: Si al menos un boss vivo está en aggro, se mantiene `PANORAMIC`; solo vuelve a `DEFAULT` cuando ninguno está en aggro.
- **Escenas sin bosses ni NPCs**: `in_boss_combat = false` y `in_npc_interaction = false`, manteniendo `DEFAULT` sin errores.
- **Editor (`@tool`)**: `Engine.is_editor_hint()` omite la evaluación contextual automática para no interferir con la vista previa del diseñador.

---

## 5. Fuera de Alcance (Out of Scope)
- Sistema completo de árboles de diálogo ramificados, misiones o tiendas de la Aldea (solo se implementa la entidad/contrato universal de interacción con NPC para activar/desactivar la vista `ACTION`).
- Cinemáticas con rieles de cámara pre-grabados.
