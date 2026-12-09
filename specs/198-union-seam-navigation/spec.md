# Especificación: Navegación Continua en Costuras de Unión de Suelos (`StageGeometryMath`)

- **ID**: `198-union-seam-navigation`
- **Estado**: Aprobado
- **Fecha**: 2026-12-09

## 1. Objetivo y Resumen
Permitir que entidades y jugador crucen libremente por las costuras compartidas entre `FloorAreaMarker` / `StageBox` adyacentes (ej. `Room_1` → `Link` → `Room2` en `stage_05.tscn`) sin quedar atrapados por la franja muerta de `2 * margin` generada al encoger cada caja por separado.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Cobertura Exacta de Unión)**: `StageGeometryMath.is_inside_union(boxes, p, margin)` debe retornar `true` si y solo si el cuadrado de seguridad `[p.x - margin, p.x + margin] × [p.z - margin, p.z + margin]` está completamente cubierto por la unión de `boxes` (sin importar si cruza costuras internas entre rectángulos adyacentes).
- **RN-02 (`clamp_to_union` sin Muros Invisibles en Costuras)**: Cuando `is_inside_union` sea `false` (por ejemplo, al rozar una pared lateral del pasillo cerca de la costura), `clamp_to_union()` debe proyectar al punto válido más cercano dentro de la unión erosionada (incluyendo puentes de costura entre rectángulos adyacentes) y nunca empujar hacia atrás a través de una costura abierta.
- **RN-03 (Consistencia en `ArenaLayoutConfig`)**: `ArenaLayoutConfig.is_within_bounds()` debe delegar en `StageGeometryMath.is_inside_union(_floors, point, margin)` en lugar de verificar cada `StageBox` por separado.

## 3. Escenarios y Criterios de Aceptación
- **Escenario 1**: Con `Room_1` (`[-8..8] × [-5..5]`) y `Link` (`[8..16] × [-1..1]`), un punto en `X = 7.8, Z = 0.0` con `margin = 0.42` debe dar `is_inside_union == true` y `clamp_to_union` no debe modificar `X`.
- **Escenario 2**: Un punto en `X = 8.0, Z = 0.7` (rozando la pared Sur del pasillo justo sobre la costura `X = 8`) debe proyectarse a `(8.0, 0.0, 0.58)` y no a `(7.58, 0.0, 0.7)`.
- **Escenario 3**: `PocStage05` con `stage_floor_main`, `stage_floor_link` y `stage_floor_room2` permite transitar de `X = 0` hasta `X = 24` por `Z = 0` sin bloqueo.
