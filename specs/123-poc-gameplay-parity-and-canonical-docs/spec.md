# Especificación: Cierre de Brechas PoC (Specs 113–120) y Matriz Canónica

- **ID**: `123-poc-gameplay-parity-and-canonical-docs`
- **Estado**: Borrador
- **Fecha**: 2026-11-26

## 1. Objetivo y Resumen
Cerrar las brechas funcionales y de integración detectadas en la auditoría sobre las Specs 113–120 y la documentación viva del proyecto:
1. Corregir en `Core` el aislamiento multi-personaje en `StartMenuCore`, el cálculo real de daño ATK/MAG por nivel en `ClavatStatsCore`, y el bloqueo por *grid-snap* en `PushableBoxCore` / `LiftAndCarryCore`.
2. Conectar realmente `GodotPushableBox`, `EnemyBestiaryCatalog`, la misión `side_goblins` y la resolución de conflicto D-Pad en `poc_sandbox.gd`.
3. Des-hardcodear `GodotFfPauseMenuAdapter` y `GodotShopBlacksmithUI`, y corregir las rutas rotas y el diagrama Mermaid en `docs/contexto_proyecto.md`.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Equipo y Consumibles Multi-Personaje en `StartMenuCore`)**:
  - `TAB_EQUIPMENT` y `_use_consumable_at_cursor()` en `StartMenuCore` deben operar sobre `_get_inspected_stats()` (`PartyRosterCore`) en lugar del campo único `_stats`, garantizando que equipar o usar una poción mientras se inspecciona a *El Cruzado* aplique sobre *El Cruzado* y no sobre *Durazno*.
- **RN-02 (Crecimiento real de ATK/MAG en `ClavatStatsCore`)**:
  - `get_bonus_melee_damage()` y `get_bonus_magic_damage()` deben incluir la ganancia de nivel de `_progression` (por encima del nivel 1 base) en lugar de restar `_progression.get_base_atk()` / `get_base_mag()`, manteniendo la compatibilidad con el daño base de arma.
- **RN-03 (`PushableBoxCore` y `LiftAndCarryCore`)**:
  - `PushableBoxCore` acumula progreso continuo de empuje o evita que `snappedf` en un solo frame (`~0.031 m`) devuelva `candidate_pos` a `_position` cuando `_grid_snap_size > 0.0`.
  - `LiftAndCarryCore` pasa las cajas empujables registradas a `puzzle_core.evaluate_puzzles(...)`.
- **RN-04 (Integración real de Specs 115–119 en `poc_sandbox.gd`)**:
  - **Cajas Empujables**: Instanciar `GodotPushableBox` en `Zone2_Puzzles/PushBoxSpot` conectado al puzzle/interruptor de peso de Zona 2.
  - **Bestiario y Misión `side_goblins`**: Spawnear arquetipos de `EnemyBestiaryCatalog` en Zona 3 (`Combat`), conectar su derrota a `_quest_journal.record_enemy_killed("goblin", 1)` y añadir nodos/elecciones en `quest_giver` para aceptar y entregar `side_goblins`.
  - **Conflicto D-Pad**: Eliminar el mapeo `JOY_BUTTON_DPAD_LEFT`/`RIGHT` a `cycle_camera_preset` en `poc_sandbox.gd` cuando `GodotPartyOrchestrator` usa `D-Pad Left/Right` para cambiar de personaje (manteniendo `Z`/`C` o modificador/menú para cámara).
- **RN-05 (UIs dinámicas sin datos hardcodeados)**:
  - `GodotFfPauseMenuAdapter._render_inventory_screen()` lee dinámicamente los consumibles y materiales con stock > 0 desde `InventoryCore` y `LootDropConfig`.
  - `GodotShopBlacksmithUI` obtiene nombres de personaje desde `PartyRosterCore` / `PlayerSessionCore` y nombres de armas/niveles desde el catálogo en lugar de literales hardcodeados.
  - `GodotNpcInteractable` alinea su etiqueta de prompt (`[E / B]` o adaptativa) con el botón real de confirmación (`JOY_BUTTON_B` / `KEY_E`).
- **RN-06 (Matriz Canónica $O(1)$ y Diagrama Mermaid en `docs/contexto_proyecto.md`)**:
  - Corregir rutas inexistentes (`lift_carry/*` → `interaction/*`, `visual/character_visual_config.gd` → `character_visual_config.gd`, `stage/tutorial_stage_director_core.gd`, `test_stage_domain.gd` → `test_stage_definition.gd`).
  - Actualizar el diagrama Mermaid para reflejar el flujo real (`BootSelector` → `CentralHubLevel` / `TutorialLevel` / `ForestLevel` / `PocSandbox`, `GodotLevelGameplayBootstrap` y módulos de Specs 113–120).

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Equipar/Curar a El Cruzado en `StartMenuCore` y Daño por Nivel
- **Dado** un `PartyRosterCore` con *Durazno* y *El Cruzado* y *El Cruzado* seleccionado en `StartMenuCore`
- **Cuando** el jugador equipa un arma o usa una Poción en `StartMenuCore`, o *Durazno* sube a Nivel 3
- **Entonces** el cambio de equipo/HP aplica exclusivamente a *El Cruzado*, y `get_bonus_melee_damage()` / `get_bonus_magic_damage()` reflejan el aumento de ATK/MAG del nivel.

### Escenario 2: Flujo completo en `poc_sandbox` (Caja + Bestiario + `side_goblins`)
- **Dado** `poc_sandbox.tscn` instanciado
- **Cuando** se empuja la `GodotPushableBox` de Zona 2 o se derrotan los goblins del Bestiario en Zona 3 tras aceptar `side_goblins`
- **Entonces** `PushableBoxCore` avanza incluso con `grid_snap_size > 0`, `side_goblins` transiciona a `READY_TO_TURN_IN` y puede entregarse al `quest_giver`.

### Escenario 3: Documentación Canónica $O(1)$ Verificada
- **Dado** `docs/contexto_proyecto.md`
- **Cuando** se validan las rutas listadas en la Matriz Canónica
- **Entonces** todas las rutas de `Core`, `Adapters` y `Tests` corresponden a archivos reales en disco.

## 4. Casos Borde y Manejo de Errores
- Si `InventoryCore` no tiene consumibles, `GodotFfPauseMenuAdapter._render_inventory_screen()` muestra un mensaje vacío limpio (`"Bolsa vacía"`) sin errores.
- Si `Zone2_Puzzles/PushBoxSpot` no existe en una variante de escena, `poc_sandbox.gd` no falla al inicializar.

## 5. Fuera de Alcance (Out of Scope)
- División física en múltiples archivos de los God-Objects (`godot_character_visual_adapter.gd`, `forest_level.gd`, `godot_combat_arena_adapter.gd`).
- Implementación de *Spell Stacking* cooperativo completo por IA en `AllyAICore` (queda registrado como mejora futura de PoC).
