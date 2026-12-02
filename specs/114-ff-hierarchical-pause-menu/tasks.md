# Tareas: Menú de Pausa Jerárquico Estilo Final Fantasy

- **Spec**: `specs/114-ff-hierarchical-pause-menu/spec.md`
- **Plan**: `specs/114-ff-hierarchical-pause-menu/plan.md`

## Lista de Tareas
- [x] **T-01**: Extender `StartMenuCore` con `Screen` (`ROOT`, `EQUIPMENT`, `INVENTORY`, `SKILLS`, `STATUS`, `OPTIONS`), `_root_cursor` y retorno jerárquico con `Cancel`.
- [x] **T-02**: Crear `GodotFfPauseMenuAdapter` (`game/src/adapters/ui/godot_ff_pause_menu_adapter.gd`) con pantalla `ROOT` (lista + tarjetas de Durazno y El Cruzado) y submenús (`Equipo`, `Bolsa`, `Habilidades`, `Estado`, `Opciones`).
- [x] **T-03**: Integrar `GodotFfPauseMenuAdapter` en `tutorial_level.gd`, `forest_level.gd`, `hub_level.gd`, `hub_town_prototype.gd` y `main.gd`.
- [x] **T-04**: Crear `game/tests/unit/test_ff_hierarchical_pause_menu.gd`, actualizar `docs/contexto_proyecto.md` y validar `.\test.cmd` al 100% en verde.
