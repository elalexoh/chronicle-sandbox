# Especificación: Corrección de UVs Triplanares 1:1 y Bloques en Unidades Enteras de Cyclops (Stages 1 a 5)

- **ID**: `89-cyclops-unit-grid-uv-and-block-fix`
- **Estado**: Completado
- **Fecha**: 2026-11-16

## 1. Objetivo y Resumen
Corregir la generación de bloques `CyclopsBlock` en los **Stages 1 al 5** (`stage_01_movement.tscn` a `stage_05_magic.tscn`) para eliminar las texturas estiradas y las dimensiones fraccionarias forzadas:
1. **UV0 Triplanar `1:1` por Bloque**: Cada `MeshVectorData` de dimensiones `(sx, sy, sz)` tendrá su propio `DataVectorFloat` de `uv0` calculado exactamente con la proyección nativa de `ConvexVolume.build_face_vertices()` (`1 unidad = 1 celda del grid de textura` en las 6 caras), erradicando la reutilización del UV de `4×1×4` en bloques de distinto tamaño.
2. **Alineación Estricta a Unidades Enteras (`1u`)**: Todos los bloques de los Stages 1 a 5 (suelos, puentes, pilares y dinteles de puerta, escalones de `1u/2u/3u` y casa de 2 pisos) usarán exclusivamente **dimensiones enteras (`1u, 2u, 3u, 4u...`)** y **posiciones enteras en la grilla de Cyclops**, sin medidas decimales (`0.3`, `0.5`, `1.4`, `2.4`, `-2.05`).

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Densidad Texel 1:1 en las 6 Caras)**:
  - Para todo bloque ortogonal de tamaño `(sx, sy, sz)`:
    - Caras `±X` (caras 0 y 1): $\Delta u = sz$, $\Delta v = sy$.
    - Caras `±Y` (caras 2 y 4): $\Delta u = sx$, $\Delta v = sz$.
    - Caras `±Z` (caras 3 y 5): $\Delta u = sx$, $\Delta v = sy$.
- **RN-02 (Dimensiones y Posiciones Enteras en Grilla Cyclops)**:
  - Todos los vértices de cada `CyclopsBlock` y todas las coordenadas `position` de los nodos `CyclopsBlock` en los Stages 1 al 5 deben ser números enteros exactos (`is_equal_approx(val, roundf(val))`).

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Cero estiramiento de textura UV en Stages 1 a 5
- **Dado** cualquier `CyclopsBlock` en `stage_01_movement.tscn` a `stage_05_magic.tscn`.
- **Cuando** se compara la distancia 3D entre vértices de una arista con la distancia 2D en `uv0`.
- **Entonces** la proporción es exactamente `1.0` (`1 unidad 3D = 1 unidad UV`) en todas las caras del bloque.

### Escenario 2: Todos los bloques miden y se posicionan en unidades enteras
- **Dado** cualquier `CyclopsBlock` en `stage_01_movement.tscn` a `stage_05_magic.tscn`.
- **Cuando** se inspeccionan su `position` y las posiciones de sus 8 vértices en `mesh_vector_data`.
- **Entonces** todas las coordenadas `X, Y, Z` son múltiplos enteros exactos de `1.0` unidad.
