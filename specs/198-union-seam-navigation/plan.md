# Plan Técnico: Navegación Continua en Costuras de Unión de Suelos

- **Spec Asociada**: `specs/198-union-seam-navigation/spec.md`
- **Fecha**: 2026-12-09

## 1. Arquitectura y Diseño de Solución
- **`StageGeometryMath.is_inside_union(boxes, p, margin)`**:
  - Construir la subdivisión 2D del cuadrado `[p.x - m, p.x + m] × [p.z - m, p.z + m]` usando los bordes X/Z de las cajas que intersectan el cuadrado.
  - Verificar que el centro de cada subcelda pertenezca al menos a una caja de `boxes` (`margin = 0`).
- **`StageGeometryMath.clamp_to_union(boxes, p, margin)`**:
  - Si `is_inside_union(boxes, p, margin)` es `true`, devolver `(p.x, maxf(0.0, p.y), p.z)`.
  - Si no, evaluar el punto más cercano entre:
    1. Cada `box.closest_point_xz(p, margin)`.
    2. Los rectángulos puente de costura entre pares de cajas que se tocan o solapan en X o Z (cubriendo la banda `[seam - margin, seam + margin]` en el eje de cruce y `[overlap_min + margin, overlap_max - margin]` en el eje perpendicular).
- **`ArenaLayoutConfig.is_within_bounds(point, margin)`**:
  - Reemplazar el bucle por caja individual con `StageGeometryMath.is_inside_union(_floors, point, margin)`.

## 2. Archivos a Modificar
- `game/src/core/stage/stage_geometry_math.gd`
- `game/src/core/arena/arena_layout_config.gd`
- `game/levels/poc_dungeon/stages/stage_05.tscn` (ya incluye `stage_floor_link` y `stage_floor_room2`)
- `game/tests/unit/test_stage_definition.gd`
