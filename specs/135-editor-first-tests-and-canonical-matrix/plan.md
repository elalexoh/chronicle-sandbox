# Plan Técnico: Editor-First (@tool/@export), Tests Faltantes y Matriz Canónica

- **Spec Asociada**: `specs/135-editor-first-tests-and-canonical-matrix/spec.md`
- **Fecha**: 2026-12-01

## 1. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/adapters/godot_player_controller.gd` | Modificar | Exponer `@export_group("Shader Painterly (Durazno)")` y propagar a `_visual_adapter`. |
| `game/src/adapters/magic/godot_magic_system_orchestrator.gd` | Modificar | Añadir `@tool` y `@export_group("Magic System")`. |
| `game/src/adapters/vfx/retro_vfx_sprite_3d.gd` | Modificar | Añadir `@tool` (con guarda en `_process`) y `@export_group("Retro VFX")`. |
| `game/src/adapters/party/godot_party_orchestrator.gd` | Modificar | Añadir `@tool` y `@export_group("Party")`. |
| `game/src/adapters/boss/godot_wyvern_projectile.gd` | Modificar | Añadir `@tool` y `@export_group("Projectile")` (`projectile_color`, `hit_radius`, `lifetime_sec`). |
| `game/tests/unit/test_adapter_coverage_and_editor_exports.gd` | Crear | Pruebas unitarias para los 5 módulos faltantes + exports Painterly. |
| `docs/contexto_proyecto.md` | Modificar | Completar Matriz Canónica (16 archivos de `core/` + corrección de rutas). |

## 2. Estrategia de Pruebas
- Ejecutar `.\test.cmd` completo y validar que los nuevos tests y los 555 previos pasan en verde.
