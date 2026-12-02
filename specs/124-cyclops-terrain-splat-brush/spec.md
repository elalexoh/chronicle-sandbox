# Especificación: Pincel de Splatting y Follaje sobre Cyclops Level Builder

- **ID**: `124-cyclops-terrain-splat-brush`
- **Estado**: Completado
- **Fecha**: 2026-11-26

## 1. Objetivo y Resumen
Adaptar y expandir el plugin de editor `terrain_splat_brush` para permitir el pintado directo en el Viewport 3D sobre bloques construidos con **Cyclops Level Builder** (`CyclopsBlock`), soportando dos modos de trabajo unificados:
1. **Pintado de Texturas de Superficie (Splatting Triplanar)**: mezcla de múltiples texturas configurables (Base + 4 canales RGBA: ej. Tierra, Piedra, Pasto Seco, Arena) mediante proyección Triplanar en World-Space usando chunks XZ por región/nivel con filtro `Nearest` estilo Nintendo DS.
2. **Pintado de Follaje / Pasto (`MultiMeshInstance3D`)**: dispersión e instanciación orgánica (y borrado) de mallas de hierba agrupadas en chunks espaciales, alineadas a la normal de la superficie de `CyclopsBlock` y configurables por preset (soporte para *Cross-Quad* 3D y *Billboard*).

---

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Detección exclusiva de Cyclops)**: El raycasting de la brocha en `_forward_3d_gui_input` debe detectar los `StaticBody3D` hijos de `CyclopsBlock` (`collider.get_parent() is CyclopsBlock`), resolviendo posición de impacto, normal de superficie y nodo `CyclopsBlock` objetivo. Otros colliders (personajes, props, triggers) deben ser ignorados por la brocha.
- **RN-02 (Inmunidad a edición/extrusión en texturas)**: El `ShaderMaterial` maestro de superficie debe proyectar tanto las texturas (`Texture2DArray` / slots configurables) como el Splatmap en **World-Space Triplanar**, evitando deformaciones o pérdida de pintura cuando el usuario extruye, corta o modifica caras de un `CyclopsBlock`.
- **RN-03 (Splatmap por Chunks XZ con rango de altura opcional)**: El almacenamiento de máscaras RGBA8 se organiza en chunks espaciales XZ por región/nivel (`TerrainSplatManager`), permitiendo un rango de altura opcional (`min_y..max_y`) para evitar *bleeding* vertical entre pisos o puentes superpuestos.
- **RN-04 (Gestión no destructiva de materiales Cyclops)**: El plugin no debe modificar el código fuente de `addons/cyclops_level_builder`. La asignación del material maestro debe integrarse con `CyclopsBlock.materials` (o `material_override`) y suscribirse a `CyclopsBlock.mesh_changed` para mantenerse sincronizado tras reconstrucciones de malla.
- **RN-05 (Pintado y Borrado de Splatmap en tiempo real)**: El pintado debe actualizar la `Image`/`ImageTexture` en caliente durante el arrastre del mouse, respetar radio, fuerza/opacidad y dureza de `TerrainBrushCore`, incluir goma de borrar (restaurar canal Base `0,0,0,0`) y registrar cada trazo completo en `EditorUndoRedoManager`.
- **RN-06 (Pintado de Follaje por Chunks con `MultiMeshInstance3D`)**: En modo Follaje, la brocha genera posiciones distribuidas dentro del radio (según densidad), proyecta raycasts verticales contra `CyclopsBlock`, filtra por pendiente máxima (`normal.dot(Vector3.UP) >= min_up_dot`) y alinea la rotación de cada instancia a la normal de impacto.
- **RN-07 (Presets de Follaje y Shader NDS)**: Los presets de follaje deben permitir elegir malla *Cross-Quad* 3D o *Billboard*, exponiendo parámetros de viento global, color base/punta (`base_color`/`tip_color`), densidad, alineación a normal y culling por distancia (`visibility_range_end` + fade).
- **RN-08 (Re-proyección manual de follaje)**: Al editar o extruir un `CyclopsBlock` ya pintado con pasto, el Dock debe ofrecer una acción explícita **"Re-proyectar Follaje"** que recalcula las alturas `Y` y normales de las instancias afectadas sobre los bloques actuales.
- **RN-09 (Arquitectura Core Puro + Editor-First)**: Toda lógica matemática pura de brocha, chunks, distribución espacial y filtrado vive en `game/src/core/terrain/` (`RefCounted` sin `SceneTree`) con pruebas unitarias headless en `.\test.cmd`. Los adaptadores `@tool` exponen sus parámetros organizados con `@export_group` en el Inspector.

---

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Pintado de texturas sobre múltiples `CyclopsBlock`
- **Dado** una escena con bloques `CyclopsBlock` usando el material maestro Triplanar y un `TerrainSplatManager` activo,
- **Cuando** el usuario activa el Modo Pincel en **Textura**, selecciona una capa (ej. Arena) y arrastra el clic izquierdo sobre la superficie de un bloque (incluyendo rampas o uniones entre dos bloques),
- **Entonces** el gizmo de anillo se orienta a la normal del bloque bajo el cursor, el splatmap del chunk correspondiente se actualiza en tiempo real mezclando la textura seleccionada sin costuras entre bloques, y al soltar se registra una acción atómica en `EditorUndoRedoManager` (`Ctrl+Z` revierte el trazo).

### Escenario 2: Edición posterior de geometría Cyclops sin deformar texturas
- **Dado** un `CyclopsBlock` con caminos de piedra y arena ya pintados,
- **Cuando** el usuario extruye o mueve una cara del bloque con las herramientas de Cyclops (`mesh_changed`),
- **Entonces** el bloque reconstruye su malla manteniendo el `ShaderMaterial` maestro y las texturas ya pintadas conservan su posición y escala en World-Space sin estirarse ni borrarse.

### Escenario 3: Pintado y borrado de follaje alineado a la normal
- **Dado** el Modo Pincel en **Follaje** con un preset seleccionado (Cross-Quad o Billboard),
- **Cuando** el usuario pinta sobre un `CyclopsBlock` plano o inclinado (dentro de la pendiente permitida),
- **Entonces** se crean o actualizan instancias en el `MultiMeshInstance3D` del chunk espacial correspondiente alineadas a la normal de impacto; y al usar la goma de borrar (o `Shift + Clic`), se eliminan únicamente las instancias dentro del radio de brocha con soporte de `Undo/Redo`.

### Escenario 4: Re-proyección de follaje tras modificar altura de un bloque
- **Dado** instancias de follaje pintadas sobre un `CyclopsBlock` cuya altura es posteriormente modificada en el editor,
- **Cuando** el usuario presiona **"Re-proyectar Follaje"** en el Dock del plugin,
- **Entonces** los chunks actualizan la coordenada `Y` y normal de cada instancia mediante raycast contra los `CyclopsBlock` vigentes.

---

## 4. Casos Borde y Manejo de Errores
- **Rayo impacta un nodo que no es `CyclopsBlock`**: Ignorar el collider (no pintar ni mostrar el gizmo como válido sobre props o personajes).
- **Superficie demasiado vertical en modo Follaje**: Si `hit_normal.dot(Vector3.UP) < min_up_dot`, no instanciar pasto en paredes verticales o techos invertidos.
- **Trazo fuera de límites o sin cambios reales**: Si el trazo no modifica píxeles (8-bit diff) ni agrega/elimina instancias, no ensuciar el historial de `EditorUndoRedoManager`.
- **Escena sin `TerrainSplatManager` o `TerrainFoliageManager`**: Mostrar estado claro en el Dock (y ofrecer creación rápida o resolución automática en la raíz de escena) sin lanzar errores nulos en consola.
- **Límite de instancias por chunk**: Definir un tope máximo seguro por `MultiMeshInstance3D` para evitar picos de memoria en el editor.

---

## 5. Fuera de Alcance (Out of Scope)
- Modificación del código fuente interno del addon `addons/cyclops_level_builder`.
- Pintado en tiempo de ejecución (runtime gameplay); la herramienta es exclusivamente **Editor-Only**.
- Deformación de vértices/esculpido de altura de malla (Cyclops ya gestiona la geometría).
- Pintado automático de vegetación por reglas biome/procedurales globales sin intervención de brocha.
