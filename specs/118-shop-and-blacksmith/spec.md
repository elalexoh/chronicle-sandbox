# Spec 118: Tienda de Consumibles y Forja del Herrero (`ShopCore` / `BlacksmithCore` + UI)

- **Estado**: En progreso
- **Fase SDD**: `sdd-specify`
- **Dependencias**: `InventoryCore`, `LootDropConfig`, `ClavatEquipmentCatalog`, `ClavatStatsCore`, `PartyRosterCore`, `DialogueCore`, `HudViewportHostHelper`

---

## 1. Resumen y Objetivo
Implementar el sistema de economía de aldea del Vertical Slice (PoC):
1. **Tienda de Consumibles (`ShopCore`)**: Permite al jugador comprar pociones, ítems consumibles y materiales usando Guiles almacenados en `InventoryCore`, validando fondos suficientes, stock disponible y capacidad de bolsa (`max_item_stack`).
2. **Forja del Herrero (`BlacksmithCore`)**: Permite forjar y equipar armas, escudos y armaduras definidas en `ClavatEquipmentCatalog` usando Guiles y materiales de forja (`mat_bronze_shard`, `mat_crystal_ore`) de `InventoryCore`, con soporte independiente para **Durazno** y **El Cruzado** (`PartyRosterCore`).
3. **Hooks con `DialogueCore` y UI Limpia (`GodotShopBlacksmithUI`)**: Conectar las acciones `open_shop` y `open_forge` emitidas por `DialogueCore` para abrir una interfaz 2D nítida e independiente de escala de pixelado mediante `HudViewportHostHelper`.

---

## 2. Requerimientos Funcionales
- **RF-01 (Catálogo y Compra en Tienda)**:
  - `ShopCore` expone un catálogo configurable de ítems (`id`, `category`, `display_name`, `description`, `price_gil`, `stock`).
  - El catálogo por defecto incluye `item_potion` (30 Gil), `item_hi_potion` (100 Gil), `mat_bronze_shard` (60 Gil) y `mat_crystal_ore` (150 Gil).
  - Comprar `quantity` unidades valida: `quantity > 0`, existencia en catálogo, stock suficiente (si `stock >= 0`), Guiles suficientes en `InventoryCore`, y espacio disponible en `InventoryCore.can_add_item(...)`.
  - Si falla, no se deducen Guiles ni stock y se retorna `{ "ok": false, "reason": ... }`.
- **RF-02 (Forja y Mejora de Equipo Multi-Personaje)**:
  - `BlacksmithCore` expone recetas vinculadas a IDs de `ClavatEquipmentCatalog` (`iron_gladius`, `crimson_brand`, `mythril_shield`, `knight_helm`) con costo en Guiles y materiales (`Dictionary` de `item_id -> cantidad`).
  - Soporta seleccionar como destinatario a **Durazno** (`durazno`) o **El Cruzado** (`cruzado`) vía `PartyRosterCore`.
  - Cada personaje mantiene su propio registro de equipo forjado/poseído (iniciando con `bronze_sword`, `wooden_buckler`, `traveler_tunic`).
  - Al forjar con éxito, descuenta Guiles y materiales atómicamente, registra la propiedad para el personaje objetivo y equipa el ítem en su `ClavatStatsCore` (notificando al `CharacterVisualPort`).
  - Si el personaje ya posee el equipo, permite re-equiparlo sin costo adicional (`equip_owned`).
- **RF-03 (Integración con `DialogueCore`)**:
  - Las acciones `open_shop` y `open_forge` emitidas por `DialogueCore.action_triggered` abren `GodotShopBlacksmithUI` en el modo correspondiente (`MODE_SHOP` o `MODE_BLACKSMITH`).
- **RF-04 (Adaptador UI Nítido)**:
  - `GodotShopBlacksmithUI` utiliza `HudViewportHostHelper.attach_hud_layer` / `detach_hud_layer` para renderizar fuera de cualquier `SubViewport` de pixelado.
  - Soporta navegación por teclado (`W/S`, `Up/Down`, `A/D` o `Q/E` para cambiar personaje, `Enter/J/E` para confirmar, `Esc` para cerrar) y gamepad (`D-Pad`, `L/R`, `B` confirmar, `A` cerrar).
  - No se crean nuevos modelos 3D.

---

## 3. Criterios de Aceptación
1. `ShopCore` y `BlacksmithCore` son clases `RefCounted` puras con tipado estático estricto y cero dependencia de `SceneTree`.
2. Todas las validaciones (fondos insuficientes, materiales insuficientes, bolsa llena, sin stock, ya poseído) están cubiertas por pruebas unitarias headless con dobles de prueba en `game/tests/unit/test_shop_and_blacksmith.gd`.
3. `.\test.cmd` ejecuta toda la suite y pasa al 100% sin regresiones.
