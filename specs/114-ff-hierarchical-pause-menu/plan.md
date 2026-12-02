# Plan Técnico: Menú de Pausa Jerárquico Estilo Final Fantasy

- **Spec Asociada**: `specs/114-ff-hierarchical-pause-menu/spec.md`
- **Fecha**: 2026-11-21

## 1. Arquitectura y Diseño de Solución
1. **Extensión de `StartMenuCore` (`game/src/core/ui/start_menu_core.gd`)**:
   - Añadir `enum Screen { ROOT, EQUIPMENT, INVENTORY, SKILLS, STATUS, OPTIONS }` y `ROOT_ITEMS = ["Equipo", "Bolsa", "Habilidades", "Estado", "Opciones", "Cerrar"]`.
   - Al abrir con `START`, `_current_screen = Screen.ROOT`.
   - En `step_menu()`:
     - En `ROOT`: `Up/Down` mueven `_root_cursor`; `Confirm` entra al submenú (o cierra en `Cerrar`); `Cancel` cierra el menú.
     - En submenús: `Cancel` ejecuta `back_to_root()`.
2. **Adaptador UI Universal (`GodotFfPauseMenuAdapter` en `game/src/adapters/ui/godot_ff_pause_menu_adapter.gd`)**:
   - Recibe `StartMenuCore`, `GodotClassicConfigMenuAdapter` (ya existente en cada escena), `PartyRosterCore` y `InventoryCore`.
   - Renderiza `ROOT` (lista vertical a la izquierda + tarjetas de `Durazno` y `El Cruzado` a la derecha) o el submenú activo (`Equipo`, `Bolsa`, `Habilidades`, `Estado`), delegando `Opciones` al `GodotClassicConfigMenuAdapter` existente.
3. **Integración Universal en Escenas**:
   - Montar `GodotFfPauseMenuAdapter` en `tutorial_level.gd`, `forest_level.gd`, `hub_level.gd`, `hub_town_prototype.gd` y `main.gd` usando `StartMenuCore` + `PlayerSessionCore.get_party_roster()`.

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/ui/start_menu_core.gd` | Modificar | Navegación jerárquica `Screen` (`ROOT` ↔ submenús) |
| `game/src/adapters/ui/godot_ff_pause_menu_adapter.gd` | Crear | Vista universal del menú raíz y submenús |
| `game/levels/tutorial/tutorial_level.gd` | Modificar | Conectar `GodotFfPauseMenuAdapter` en `START` |
| `game/levels/forest/forest_level.gd` | Modificar | Conectar `GodotFfPauseMenuAdapter` en `START` |
| `game/levels/hub/hub_level.gd` | Modificar | Conectar `GodotFfPauseMenuAdapter` en `START` |
| `game/levels/hub_town_prototype/hub_town_prototype.gd` | Modificar | Conectar `GodotFfPauseMenuAdapter` en `START` |
| `game/src/scenes/main.gd` | Modificar | Usar `GodotFfPauseMenuAdapter` en lugar de tabs |
| `game/tests/unit/test_ff_hierarchical_pause_menu.gd` | Crear | Pruebas unitarias de navegación jerárquica y paridad |

## 3. Estrategia de Pruebas
- `FakePlayerInput`, `PartyRosterCore`, `InventoryCore` para validar en `test_ff_hierarchical_pause_menu.gd`:
  - Apertura en `ROOT` con `START`.
  - Entrada a `Equipo`, `Bolsa`, `Habilidades`, `Estado`, `Opciones` y retorno con `Cancel` a `ROOT`.
  - Cierre con `Cancel` o `Cerrar` desde `ROOT`.
  - Instanciación y refresco de `GodotFfPauseMenuAdapter`.
