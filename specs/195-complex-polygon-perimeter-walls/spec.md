# Especificación: Muros Perimetrales Automáticos para Polígonos Complejos (Editor-First)

- **ID**: `195-complex-polygon-perimeter-walls`
- **Estado**: Completado
- **Fecha**: 2026-12-08

## 1. Objetivo y Resumen
Reemplazar los 4 muros rectangulares generados únicamente en runtime por un sistema **Editor-First (`@tool`)** basado en un núcleo puro (`PerimeterWallCore`) que calcula el perímetro exterior exacto de la unión de múltiples bloques de suelo (`CyclopsBlock` / `FloorAreaMarker`) formando polígonos complejos sin cortes internos y abriendo huecos en la posición real de cada `GateMarker` (`NorthGate`, `SouthGate`).

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Unión de Rectángulos de Suelo sin Cortes Internos)**:
  - `PerimeterWallCore.compute_perimeter_segments(floor_rects, gates, wall_thickness)` recibe rectángulos XZ de suelo y devuelve los segmentos exteriores fusionados (colineales contiguos), omitiendo cualquier arista compartida entre dos bloques de suelo adyacentes.
- **RN-02 (Apertura Exacta en Puertas)**:
  - Cada puerta (`{ "position": Vector3, "gap_width": float }`) recorta el segmento de muro correspondiente en su coordenada real `(x, z)` sin asumir `x = 0`.
- **RN-03 (Visibilidad y Edición en Editor 3D `@tool`)**:
  - `StageMapRoot` expone en `@export_group("Muros Perimetrales")`: `auto_perimeter_walls: bool = true`, `wall_height: float = 1.6`, `wall_thickness: float = 0.6`, `wall_color: Color`, y `refresh_perimeter_walls: bool` (botón/trigger reactivo).
  - Genera los muros bajo `Decor/PerimeterWalls` (`MeshInstance3D` + `StaticBody3D`) visibles en el editor 3D y reutilizados directamente en runtime (evitando que `PocDungeonLevel` genere muros rectangulares duplicados).
- **RN-04 (Detección de Bloques de Suelo y Soporte Multi-Bloque en Stage 5)**:
  - Se consideran bloques de suelo todos los `CyclopsBlock` cuya cara superior esté a nivel de suelo (`max_y` en `[-0.25, 0.25]` y `min_y < -0.1`) o, si no hay ninguno, los `FloorAreaMarker`.
  - Los `CyclopsBlock` colocados en la raíz de un `StageMapRoot` también se preservan hacia runtime en `GodotStageMapReader` y el AABB de límites (`ArenaLayoutConfig`) cubre la unión total de los suelos.
  - `CarryableMarker` calcula su posición relativa a `StageMapRoot` aunque esté anidado dentro de `Decor`.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Polígono en L / Complejo sin muros internos
- **Dado** dos o más bloques de suelo adyacentes formando una L o polígono irregular
- **Cuando** `PerimeterWallCore.compute_perimeter_segments` calcula el perímetro
- **Entonces** no genera muros en la arista interna compartida y delimita todo el contorno exterior sin huecos.

### Escenario 2: Puerta desplazada fuera del centro
- **Dado** un `SouthGate` en `x = -5.32, z = 4.9` con `gap_width = 1.8`
- **Cuando** se generan los muros perimetrales
- **Entonces** el muro Sur se parte exactamente alrededor de `x = -5.32` dejando el paso libre de `1.8m`.

### Escenario 3: Stage 5 visible en Editor 3D
- **Dado** `stage_05.tscn` abierto en el editor de Godot
- **Cuando** se carga `StageMapRoot`
- **Entonces** `Decor/PerimeterWalls` muestra todos los muros alrededor del polígono completo de Stage 5 con hueco en `SouthGate`.

## 4. Casos Borde y Manejo de Errores
- Lista vacía de rectángulos: devuelve `[]` sin errores.
- Bloques solapados parcialmente: la grilla de compresión de coordenadas resuelve la unión booleana sin duplicar aristas.

## 5. Fuera de Alcance (Out of Scope)
- Muros diagonales no ortogonales (los bloques `CyclopsBlock` de suelo son ortogonales XZ).
