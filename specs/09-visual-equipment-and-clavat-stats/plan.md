# Plan Técnico: Menú Principal `START`, Equipamiento Visual 3D, Estadísticas Clavat y HUD Limpio (`09-visual-equipment-and-clavat-stats`)

- **Spec Asociada**: `specs/09-visual-equipment-and-clavat-stats/spec.md`
- **Fecha**: 2026-11-07

## 1. Arquitectura y Diseño de Solución
Siguiendo la Arquitectura Limpia (`RefCounted` en `game/src/core/` vs Adaptadores en `game/src/adapters/`):

1. **Extensión de `PlayerInputPort` (`is_button_start_just_pressed`, `is_dpad_up_just_pressed`, `is_dpad_down_just_pressed`)**:
   - Añadiremos soporte de flanco de subida (`just_pressed`) para el botón **`START`** (`JOY_BUTTON_START`, `KEY_ESCAPE`, `KEY_P`, `KEY_ENTER` secundario) y para la navegación vertical por menús (`dpad_up_just_pressed` / `dpad_down_just_pressed` con cruceta, `W`/`S`, flechas o stick izquierdo) en `PlayerInputPort`, `GodotPlayerInputAdapter` y `FakePlayerInput`.
2. **Núcleo RPG y Equipamiento (`ClavatEquipmentCatalog` y `ClavatStatsCore`)**:
   - `ClavatEquipmentCatalog` (`RefCounted`): Define las piezas de equipo desbloqueadas en el Vertical Slice (`bronze_sword`, `iron_gladius`, `crimson_brand`, `wooden_buckler`, `mythril_shield`, `traveler_tunic`, `knight_helm`), sus bonificadores (`atk`, `def`, `mag`, `hp`) y sus propiedades visuales 3D (`blade_color`, `blade_scale`, `shield_color`, `shield_scale`, `show_helm`).
   - `ClavatStatsCore` (`RefCounted`): Gestiona `level`, `current_hp`, `current_sp`, las 3 ranuras equipadas (`weapon_id`, `shield_id`, `armor_id`), calcula `get_total_atk()`, `get_total_def()`, `get_total_mag()`, `get_max_hp()`, `get_bonus_melee_damage()`, `get_bonus_magic_damage()` y permite aplicar daño o curación (`heal_hp`, `take_damage`).
3. **Núcleo del Menú `START` (`StartMenuCore`)**:
   - `StartMenuCore` (`RefCounted`): Máquina de estados pura para el menú de pausa estilo *Ring of Fates*.
   - Controla `is_open()`, la pestaña activa (`TAB_EQUIPMENT = 0`, `TAB_INVENTORY = 1`, `TAB_STATUS = 2`, `TAB_OPTIONS = 3`), el índice del cursor vertical en cada pestaña, las banderas de configuración/debug (`show_debug_telemetry = false`, `show_world_labels = false`, `show_debug_hitbox = false`, `stepped_15fps = true`) y ejecuta las acciones al presionar `[A]` (equipar arma/escudo/armadura, consumir `Potion` / `Hi-Potion` desde `InventoryCore` curando a `ClavatStatsCore`, o alternar opciones de debug).
4. **Adaptador Visual 3D de Equipamiento (`CharacterVisualPort` y `GodotCharacterVisualAdapter`)**:
   - Añadimos `apply_equipment_visuals(visual_profile: Dictionary)` en `CharacterVisualPort`, `FakeCharacterVisual` y `GodotCharacterVisualAdapter`.
   - En `GodotCharacterVisualAdapter`, actualizamos dinámicamente el material y escala de `SwordBladeMesh` / `SwordGuardMesh`, de `ClavatShieldMesh`, y un nuevo nodo 3D `ClavatHelmCrestMesh` sobre la cabeza del personaje cuando lleva equipado el `knight_helm`.
5. **Integración en `main.gd` (HUD Limpio RoF + Menú Modal `START` con Pausa)**:
   - Eliminamos el panel de checkboxes que antes quedaba fijo en la esquina superior derecha.
   - Creamos en `main.gd` el **HUD Limpio de *Ring of Fates*** arriba a la izquierda (Panel compacto con barra de `HP`, `SP`, `Magicite` activa, `Gil` y recordatorio discreto `[START / Esc: Menú]`), manteniendo el texto de telemetría y los letreros 3D apagados por defecto (`false`).
   - Creamos la ventana central **Menú `START` de *Ring of Fates*** que sólo es visible cuando `_start_menu_core.is_open() == true`, deteniendo la simulación del mundo mientras el jugador navega con el mando (`D-Pad`, `A`, `B`, `LB`, `RB`, `START`) o con teclado/ratón.

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/ports/player_input_port.gd` | Modificar | Añadir `is_button_start_just_pressed()`, `is_menu_up_just_pressed()`, `is_menu_down_just_pressed()`. |
| `game/src/adapters/godot_player_input_adapter.gd` | Modificar | Mapear `JOY_BUTTON_START` / `KEY_ESCAPE` / `KEY_P` y pulsaciones discretas de D-Pad Arriba/Abajo. |
| `game/tests/fakes/fake_player_input.gd` | Modificar | Soportar las señales de `START` y navegación de menú en tests unitarios. |
| `game/src/core/character/character_visual_port.gd` | Modificar | Añadir `apply_equipment_visuals(visual_profile: Dictionary)`. |
| `game/tests/fakes/fake_character_visual.gd` | Modificar | Capturar llamadas a `apply_equipment_visuals`. |
| `game/src/core/rpg/clavat_equipment_catalog.gd` | Crear | Catálogo de armas, escudos y armaduras con stats y perfiles visuales 3D. |
| `game/src/core/rpg/clavat_stats_core.gd` | Crear | Estadísticas RPG del Clavat, equipamiento activo, bonos de daño y curación. |
| `game/src/core/ui/start_menu_core.gd` | Crear | Máquina de estados del Menú `START` (4 pestañas, navegación por mando/teclado y opciones de debug). |
| `game/src/core/loot/inventory_core.gd` | Modificar | Añadir `consume_consumable(item_id, amount)` y provisión inicial de prueba (`1 Potion`, `1 Hi-Potion`). |
| `game/src/core/combat/combat_resolver_core.gd` | Modificar | Aceptar `bonus_attack_damage: int = 0` procedente de `ClavatStatsCore`. |
| `game/src/core/magic/magic_caster_core.gd` | Modificar | Aplicar curación de `Cure/Cura/Holy` sobre `ClavatStatsCore` y bonificador `MAG`. |
| `game/src/adapters/godot_character_visual_adapter.gd` | Modificar | Actualizar en tiempo real el color/escala de la espada, el escudo y el casco/diadema 3D. |
| `game/src/scenes/main.gd` | Modificar | Reemplazar el debug permanente por el HUD limpio de *Ring of Fates* y el Menú `START` con pausa. |
| `game/tests/unit/test_start_menu_and_equipment.gd` | Crear | Suite de pruebas unitarias para `ClavatStatsCore`, `StartMenuCore` y cambio visual de equipo. |

## 3. Estrategia de Pruebas y Mocks (Obligatorio)
- **Fakes utilizados**: `FakePlayerInput`, `FakeCharacterVisual`.
- **Pruebas unitarias (`test_start_menu_and_equipment.gd`)**:
  1. `test_start_button_opens_and_closes_menu_and_cycles_four_rof_tabs_with_l_and_r`
  2. `test_equipping_weapon_shield_and_armor_updates_clavat_stats_and_3d_visual_profile`
  3. `test_using_potion_from_inventory_tab_consumes_item_and_restores_clavat_hp`
  4. `test_debug_options_default_to_clean_hud_and_toggle_via_options_tab`
  5. `test_character_visual_adapter_applies_equipment_meshes_safely_in_headless`
