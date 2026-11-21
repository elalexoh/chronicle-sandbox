# Plan Técnico: Corrección de MinimapCore en Transición a Stage 2

- **Spec Asociada**: `specs/81-fix-minimap-bounds-stage-transition/spec.md`
- **Fecha**: 2026-11-16

## 1. Arquitectura y Diseño de Solución

1. **Ampliación de API en `MinimapCore` (`game/src/core/ui/minimap_core.gd`)**:
   - Añadir método alias `set_bounds(bounds: Rect2) -> void` que delegue directamente en `set_world_bounds(bounds)`.
   - Mantener `set_world_bounds(bounds: Rect2)` como implementación base.

2. **Actualización de Llamada en `TutorialLevel` (`game/levels/tutorial/tutorial_level.gd`)**:
   - Cambiar la línea 525 de `tutorial_level.gd` para utilizar `_minimap_core.set_world_bounds(_layout_config.get_bounds_rect())`.

3. **Pruebas Automatizadas**:
   - En `game/tests/unit/test_minimap_core.gd`:
     Verificar que `set_bounds()` y `set_world_bounds()` configuran `world_bounds` idénticamente.
   - En `game/tests/unit/test_tutorial_level.gd`:
     Añadir test que invoque la transición de etapa en `TutorialLevel` y certifique que `do_stage_swap` ejecuta sin errores.

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/ui/minimap_core.gd` | Modificar | Agregar alias `set_bounds(bounds: Rect2)`. |
| `game/levels/tutorial/tutorial_level.gd` | Modificar | Usar `set_world_bounds()` en `do_stage_swap`. |
| `game/tests/unit/test_minimap_core.gd` | Modificar | Validar `set_bounds()` y `set_world_bounds()`. |
| `game/tests/unit/test_tutorial_level.gd` | Modificar | Validar transición de sala en `TutorialLevel`. |
| `docs/contexto_proyecto.md` | Modificar | Actualizar registro de la spec 81. |

## 3. Contratos, Modelos e Interfaces
```gdscript
func set_world_bounds(bounds: Rect2) -> void:
	world_bounds = bounds

func set_bounds(bounds: Rect2) -> void:
	set_world_bounds(bounds)
```

## 4. Estrategia de Pruebas y Mocks
- **Unit Tests**:
  - `test_minimap_set_bounds_alias()` en `test_minimap_core.gd`.
  - `test_tutorial_level_stage_transition_executes_without_crash()` en `test_tutorial_level.gd`.
- **Ejecución Clean CLI**: `.\test.cmd`

## 5. Riesgos y Consideraciones Técnicas
- Ninguno: cambio de API compatible 100% y sin efectos colaterales.
