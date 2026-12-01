# Tareas: Party Dual (Durazno + El Cruzado), Cambio de Líder y Aliado IA

- **Spec**: `specs/115-dual-party-and-ally-ai/spec.md`
- **Plan**: `specs/115-dual-party-and-ally-ai/plan.md`

## Lista de Tareas
- [x] **T-01**: Crear `AllyAICore` (`game/src/core/party/ally_ai_core.gd`) con estados `FOLLOW`, `ENGAGE`, `ATTACK`, `KO`.
- [x] **T-02**: Crear `PartyControllerCore` (`game/src/core/party/party_controller_core.gd`) con cambio de líder, bloqueo por KO y auto-swap al caer el líder.
- [x] **T-03**: Añadir `is_switch_party_just_pressed()` en `PlayerInputPort` y mapear `D-Pad Izq/Der` + `Tab` en `GodotPlayerInputAdapter` (resolviendo `C-01` de atajos D-Pad de cámara).
- [x] **T-04**: Añadir soporte `set_ai_controlled()` / `apply_ai_drive()` en `GodotPlayerController` y crear `GodotPartyOrchestrator` (`game/src/adapters/party/godot_party_orchestrator.gd`).
- [x] **T-05**: Integrar `GodotPartyOrchestrator` en `main.gd`, `tutorial_level.gd`, `forest_level.gd`, `hub_level.gd` y `hub_town_prototype.gd`.
- [x] **T-06**: Crear `game/tests/unit/test_dual_party_and_ally_ai.gd`, actualizar `docs/contexto_proyecto.md` y validar `.\test.cmd` al 100% en verde.
