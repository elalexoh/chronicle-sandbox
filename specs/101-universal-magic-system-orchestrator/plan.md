# Plan Técnico: Orquestador Universal de Magia y VFX Prototipo Configurable

- **Spec Asociada**: `specs/101-universal-magic-system-orchestrator/spec.md`
- **Fecha**: 2026-11-21

## 1. Arquitectura y Diseño de Solución
Se crea `GodotMagicSystemOrchestrator` (`Node3D` en `game/src/adapters/magic/godot_magic_system_orchestrator.gd`) siguiendo el mismo patrón que `GodotPartyOrchestrator`:
- Centraliza `MagicCasterCore`, `GodotMagicVisualAdapter`, `MagicSpellConfig`, el enlace con `PlayerInputPort`, `Camera3D`, `CombatArenaAdapter` (opcional) y `PlayerSessionCore` (modo de visibilidad del glifo).
- Expone `@export var magic_enabled: bool = true` y `@export var explosion_style: GodotMagicVisualAdapter.MagicExplosionStyle = GodotMagicVisualAdapter.MagicExplosionStyle.PROTOTYPE_WHITE_AURA` (configurable en el Inspector de cualquier escena).
- En `GodotMagicVisualAdapter` se añade el enum `MagicExplosionStyle { PROTOTYPE_WHITE_AURA, VOLUMETRIC_BURST }` y un método limpio `_spawn_prototype_white_aura_ring(...)` que genera un anillo/aura circular blanca animada en el suelo (shader/material aditivo blanco limpio con expansión suave y fade-out, sin depender de texturas complejas).

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/adapters/magic/godot_magic_system_orchestrator.gd` | Crear | Orquestador universal agnóstico a la escena para magia, input `[Y]`, VFX y hook opcional de shader de pasto. |
| `game/src/adapters/godot_magic_visual_adapter.gd` | Modificar | Añadir `MagicExplosionStyle` (`PROTOTYPE_WHITE_AURA` / `VOLUMETRIC_BURST`) manteniendo intacto el efecto original. |
| `game/levels/forest/forest_level.gd` | Modificar | Delegar creación/sync de magia en `GodotMagicSystemOrchestrator` conservando hook de pasto e impact frame. |
| `game/levels/tutorial/tutorial_level.gd` | Modificar | Reemplazar cableado parcial por `GodotMagicSystemOrchestrator` (`sync_visuals` + `set_camera`). |
| `game/levels/hub_town_prototype/hub_town_prototype.gd` | Modificar | Integrar `GodotMagicSystemOrchestrator` (`magic_enabled = true`). |
| `game/src/scenes/showroom/animation_showroom_level.gd` | Modificar | Integrar `GodotMagicSystemOrchestrator` (`magic_enabled = true`). |
| `game/levels/hub/hub_level.gd` | Modificar | Integrar `GodotMagicSystemOrchestrator` con `magic_enabled = false` (o asegurar paridad deshabilitada). |
| `game/tests/unit/test_universal_magic_orchestrator.gd` | Crear | Pruebas unitarias y de integración con `FakePlayerInput` para `magic_enabled`, `PROTOTYPE_WHITE_AURA` vs `VOLUMETRIC_BURST` y paridad entre mapas. |
| `docs/contexto_proyecto.md` | Modificar | Actualizar Matriz Canónica. |

## 3. Contratos, Modelos e Interfaces
- `GodotMagicVisualAdapter.MagicExplosionStyle`: `PROTOTYPE_WHITE_AURA`, `VOLUMETRIC_BURST`.
- `GodotMagicSystemOrchestrator.setup(world_root, player_input, camera, combat_arena = null, magic_enabled = true, explosion_style = PROTOTYPE_WHITE_AURA)`.
- `GodotMagicSystemOrchestrator.tick(delta: float)` / `_physics_process` o invocación explícita determinista.
- `GodotMagicSystemOrchestrator.get_magic_rings_shader_data() -> Dictionary`.

## 4. Estrategia de Pruebas y Mocks (Obligatorio)
- **Fakes**: `FakePlayerInput` para simular mantener/soltar `[Y]` en tests headless.
- **Casos de prueba**:
  1. `magic_enabled = false` (caso Hub) no crea ni muestra anillo ni detonación.
  2. `magic_enabled = true` muestra el *Target Ring* al mantener `[Y]` y detona al soltar, incluso sin `CombatArenaAdapter`.
  3. Selección de `PROTOTYPE_WHITE_AURA` genera el aura circular blanca en el piso, y `VOLUMETRIC_BURST` conserva el efecto volumétrico original.
  4. Paridad de `tutorial_level`, `forest_level`, `hub_town_prototype` y `animation_showroom_level`.
- **Verificación**: `.\test.cmd` completo en verde.

## 5. Riesgos y Consideraciones Técnicas
- Mantener la firma pública de `get_magic_caster_core()` y `get_magic_visual_adapter()` en `forest_level.gd` y `tutorial_level.gd` para no romper tests existentes (`test_magic_grass_interaction.gd`, `test_editable_stage_maps.gd`, etc.).
