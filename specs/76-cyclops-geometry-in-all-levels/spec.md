# Especificación: Sustitución de Mallas Nativas por Geometría Cyclops Editor-Friendly en Tutorial, Showroom y Hub

- **ID**: `76-cyclops-geometry-in-all-levels`
- **Estado**: Completado
- **Fecha**: 2026-11-16

## 1. Objetivo y Resumen
El usuario reporta que en el editor de Godot y en runtime aún se observan mallas procedurales nativas de Godot (`BoxMesh`, `PlaneMesh` y `CylinderMesh`) en lugar de geometría serializada nativa de Cyclops Level Builder.
El objetivo es reemplazar de forma 100% Editor-Friendly (en los archivos `.tscn`, sin generadores procedurales de mallas en código) las mallas de suelo y paredes por bloques `CyclopsBlocks` y `CyclopsBlock`.
Prioridad establecida por el usuario:
1. **Tutorial**: Migración exhaustiva de Stage 01 (`stage_01_movement.tscn`), convirtiendo suelo, escalones (0.5m, 1.0m, 1.5m) y muros en bloques `CyclopsBlock` dentro de `CyclopsBlocks`, garantizando que `GodotArenaBuilderAdapter` no genere mallas primitivas duplicadas.
2. **Showroom**: Eliminación definitiva de la generación procedural en GDScript de `ShowroomPlatform` (`CylinderMesh`), reestructurando `Block_0` bajo un contenedor nativo `CyclopsBlocks` en `animation_showroom_level.tscn` con materiales y colisión de Cyclops.
3. **Hub Central**: Reemplazo del nodo `Ground` con `PlaneMesh` en `hub_level.tscn` por un contenedor `CyclopsBlocks` y bloques `CyclopsBlock` con textura y colisión física nativa.

## 2. Reglas de Negocio / Requerimientos Técnicos
- **RN-01 (Editor-Friendly Incondicional)**: Ninguna malla de suelo, escalón o muro visible debe ser generada mediante `MeshInstance3D.new()` con primitivas en GDScript (`PlaneMesh`, `BoxMesh`, `CylinderMesh`). Toda la geometría estática debe existir como nodos declarativos de Cyclops (`CyclopsBlocks` y `CyclopsBlock`) serializados en el archivo de escena `.tscn`.
- **RN-02 (Showroom Cero-Procedural)**: En `animation_showroom_level.gd`, remover la lógica de creación dinámica de `ShowroomPlatform`, delegando toda la apariencia y soporte físico a los bloques `CyclopsBlock` de la escena.
- **RN-03 (Paridad de Colisión y Navegación en Tutorial)**: En `stage_01_movement.tscn`, los escalones (`step_low_05m`, `step_mid_10m`, `step_high_15m`) y muros perimetrales deben estar modelados con bloques Cyclops. Los marcadores (`ElevationBlockMarker`, `WallMarker`, `FloorAreaMarker`) conservan su rol semántico para la lógica de objetivos y detección del Core, pero `GodotArenaBuilderAdapter` debe suprimir la creación de mallas `BoxMesh` visibles cuando la escena posee geometría Cyclops activa.
- **RN-04 (Hub Central con Cyclops)**: En `hub_level.tscn`, el suelo de 32x32 m debe ser un `CyclopsBlock` serializado con `mesh_vector_data` dentro de `CyclopsBlocks`, con colisión estática y material visible en el editor.
- **RN-05 (100% Green Tests)**: Las 355+ pruebas unitarias automatizadas del proyecto deben mantenerse pasando en verde sin regresiones con `.\test.cmd`.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Showroom 100% Editor-Friendly sin Malla Procedural
- **Dado** que se abre la escena `animation_showroom_level.tscn` en el editor de Godot o en runtime.
- **Cuando** se inspecciona el árbol de nodos de Showroom.
- **Entonces** existe un nodo `CyclopsBlocks` con el bloque `Block_0` con colisión y material Cyclops asignado, y NO se crea dinámicamente un nodo `ShowroomPlatform` con `CylinderMesh`.

### Escenario 2: Tutorial Stage 01 con Suelo, Escalones y Muros Cyclops
- **Dado** que se abre `stage_01_movement.tscn` o se ejecuta `tutorial_level.tscn`.
- **Cuando** se carga la sala de movimiento.
- **Entonces** el suelo, los escalones de elevación (0.5m, 1.0m, 1.5m) y los muros perimetrales están representados por nodos `CyclopsBlock`, y `GodotArenaBuilderAdapter` no instancia `MeshInstance3D` procedurales duplicados.

### Escenario 3: Hub Central con Suelo Cyclops
- **Dado** que se abre `hub_level.tscn` en el editor o en runtime.
- **Cuando** se visualiza el nivel Hub Central.
- **Entonces** el nodo `Ground` con `PlaneMesh` ha sido sustituido por un nodo `CyclopsBlocks` con su respectivo `CyclopsBlock` de suelo.

## 4. Casos Borde y Manejo de Errores
- Escenas de tutorial posteriores (Stage 02-05) que aún dependan de marcadores continuarán funcionando gracias al chequeo `_is_cyclops_active()`, generando mallas nativas únicamente si no existe geometría Cyclops en su definición.
- Pruebas unitarias que verifiquen `_is_cyclops_active()` o la presencia de colisionadores deben encontrar los colisionadores de Cyclops o de marcadores sin colisiones superpuestas que causen jitter de física al jugador.

## 5. Fuera de Alcance (Out of Scope)
- Edición geométrica de escenarios externos como `forest_level.tscn` (que ya cuenta con su propio pipeline).
- Alteración de los sistemas de menú modal o asignación de teclas ya completados en las specs 73 a 75.
