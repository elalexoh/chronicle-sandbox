# Hito 2: Aldea / Hub Jugable

- **Milestone**: `Hito 2: Aldea / Hub Jugable`
- **Objetivo**: Consolidar la Aldea / Hub Central con NPCs interactivos, tienda de objetos/Magicite, sistema de forja/equipamiento visual 3D y portales de salida hacia mazmorras.

## [H2-F00] Base Ya Implementada (Hub Central, Menús, Equipo 3D y Trigger NPC)
- **Labels**: `sdd:feature`, `area:scenes`
- **Descripción**: Capacidades base del Hub, equipamiento visual, menú START/Config y prototipo Cyclops ya implementados y verificados.
  - [x] `[H2-F00-T01]` `hub_level.tscn` + `hub_town_prototype.tscn` (Hub Central 3D, pedestal de modelos y prototipado Cyclops) | `area:scenes` | Archivo: `game/levels/hub/hub_level.tscn` | Verificar: `test_central_hub_level.gd`, `test_hub_town_prototype.gd`
  - [x] `[H2-F00-T02]` `ClavatStatsCore`, `ClavatEquipmentCatalog`, `StartMenuCore` (4 pestañas) y `GodotClassicConfigMenuAdapter` | `area:core` | Archivo: `game/src/core/rpg/clavat_equipment_catalog.gd` | Verificar: `test_clavat_equipment.gd`, `test_start_menu_and_equipment.gd`, `test_classic_config_menu_adapter.gd`
  - [x] `[H2-F00-T03]` `GodotNpcInteractable` base y assets de edificios (`house_a.glb`, puertas/ventanas) | `area:adapters` | Archivo: `game/src/adapters/npc/godot_npc_interactable.gd` | Verificar: `test_contextual_camera.gd`

## [H2-F01] NPCs Interactivos y Diálogos en Aldea
- **Labels**: `sdd:feature`, `area:adapters`
- **Descripción**: Definir contratos de interacción con NPCs (cámara contextual, cuadro de diálogo clásico FFCC y triggers de servicio).
  - [ ] `[H2-F01-T01]` Diseñar `NpcDialogueCore` en `src/core/` para flujo de mensajes y opciones de servicio (Hablar / Tienda / Forja) | `area:core` | Archivo: `game/src/core/npc/npc_dialogue_core.gd` | Verificar: Nuevo test unitario en `.\test.cmd`
  - [ ] `[H2-F01-T02]` Conectar `GodotNpcInteractable` con `NpcDialogueCore` y cámara contextual en `hub_level.tscn` | `area:adapters` | Archivo: `game/src/adapters/npc/godot_npc_interactable.gd` | Verificar: `test_contextual_camera.gd` y `test_central_hub_level.gd`

## [H2-F02] Tienda de Ítems y Magicite (Economía con Guiles)
- **Labels**: `sdd:feature`, `area:core`
- **Descripción**: Implementar compra/venta de pociones, Magicite y materiales usando `InventoryCore` y saldo de Guiles.
  - [ ] `[H2-F02-T01]` Implementar `ShopCore` (catálogo, validación de saldo, compra/venta) con pruebas unitarias y fake de inventario | `area:core` | Archivo: `game/src/core/rpg/shop_core.gd` | Verificar: Nuevo `test_shop_core.gd` en `.\test.cmd`
  - [ ] `[H2-F02-T02]` Crear adaptador UI de Tienda compatible con mando/teclado y resolución responsive | `area:adapters` | Archivo: `game/src/adapters/ui/godot_shop_menu_adapter.gd` | Verificar: Test de UI en `.\test.cmd`

## [H2-F03] Forja, Equipamiento Visual 3D y Salidas del Hub
- **Labels**: `sdd:feature`, `area:scenes`
- **Descripción**: Integrar herrería/forja de armas (`ClavatEquipmentCatalog`) con actualización visual en tiempo real y portales de acceso a Tutorial/Mazmorra.
  - [ ] `[H2-F03-T01]` Implementar `CraftingForgeCore` para recetas con materiales de drops y desbloqueo en `ClavatEquipmentCatalog` | `area:core` | Archivo: `game/src/core/rpg/crafting_forge_core.gd` | Verificar: `test_clavat_equipment.gd` + nuevo `test_crafting_forge.gd`
  - [ ] `[H2-F03-T02]` Configurar portales de salida en `hub_level.tscn` hacia Mazmorra Tutorial y Mazmorra de Cristal | `area:scenes` | Archivo: `game/levels/hub/hub_level.tscn` | Verificar: `test_central_hub_level.gd` y `test_return_crystal_portal.gd`
