# Especificación: Stage 1 Pure Cyclops Minimal Arena

- **ID**: `79-stage-01-pure-cyclops-minimal-arena`
- **Estado**: Completado
- **Fecha**: 2026-11-16

## 1. Objetivo y Resumen
Eliminar de forma absoluta todos los bloques, mallas y primitivas nativas de Godot (`BoxMesh`, `MeshInstance3D`) del Stage 1 (`stage_01_movement.tscn`), así como las cajas de gizmos/previsualización (`__EditorGizmoHelper`) instanciadas por los marcadores en el editor, dejando una arena 100% minimalista compuesta exclusivamente por:
1. El personaje jugador universal.
2. El piso de 4x4m (`CyclopsBlock`).
3. El vano/marco de la puerta norte modelado con bloques puros Cyclops (`CyclopsBlock`), sin mallas nativas `BoxMesh`.
4. El portal de retorno al Hub en el sur y la puerta norte desbloqueable con el reto de salto/movimiento.
5. Cero mallas o bloques no-Cyclops instanciados, ni en runtime ni en el editor de Godot.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Pure Cyclops Geometry)**: Todos los elementos geométricos visuales de `stage_01_movement.tscn` deben ser exclusivamente nodos `CyclopsBlock` dentro de un nodo `CyclopsBlocks`. Queda terminantemente prohibido instanciar nodos `MeshInstance3D` con mallas primitivas de Godot (`BoxMesh`, `CylinderMesh`, etc.) en `Decor` o en la escena.
- **RN-02 (Zero Gizmo Mesh Instantiation)**: La clase base de marcadores `StageMarkerBase` no debe instanciar nodos `MeshInstance3D` o cajas translúcidas (`__EditorGizmoHelper`) cuando se utiliza geometría Cyclops o por solicitud explícita, evitando que el editor de Godot muestre cajas o bloques nativos no deseados superpuestos.
- **RN-03 (Arena Minimalista 4x4m Abierta)**: El Stage 1 no debe tener muros perimetrales envolventes ni curbs sobrantes; solo el suelo de 4x4m, el portal sur y el marco de puerta norte en Cyclops.
- **RN-04 (Reto y Puerta Norte Funcionales)**: Mantener intacta la lógica de gameplay: el jugador inicia en el spawn sur, el reto de saltar activa la apertura de la puerta norte, y cruzar la zona norte permite avanzar al Stage 2.
- **RN-05 (Compatibilidad Headless y Tests Verdes)**: Toda la suite de 360+ tests debe mantenerse en verde ejecutándose mediante `.\test.cmd`.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Cero mallas primitivas de Godot en Stage 1
- **Dado** la escena `game/levels/tutorial/stage_01_movement.tscn`.
- **Cuando** se inspeccionan todos los nodos descendientes de la escena.
- **Entonces** no debe existir ningún nodo `MeshInstance3D` hijo con primitivas `BoxMesh` (se eliminan `NorthDoorFrame/LeftPillar`, `RightPillar`, `TopBeam` nativos).
- **Y** el marco de la puerta debe estar modelado con nodos `CyclopsBlock` o compuesto dentro de `CyclopsBlocks`.

### Escenario 2: Supresión de gizmos BoxMesh en StageMarkerBase
- **Dado** cualquier marcador en `stage_01_movement.tscn` que herede de `StageMarkerBase`.
- **Cuando** se carga la escena en el editor de Godot (`Engine.is_editor_hint()`).
- **Entonces** no debe instanciarse ningún nodo `__EditorGizmoHelper` o `MeshInstance3D` translúcido.

### Escenario 3: Arena minimalista y funcional en gameplay
- **Dado** la mazmorra tutorial ejecutándose en Stage 1.
- **Cuando** el jugador se mueve y realiza un salto.
- **Entonces** el `TutorialStageDirectorCore` detecta el reto cumplido y desbloquea el avance hacia la puerta norte sin interferencias ni errores.

## 4. Casos Borde y Manejo de Errores
- **CB-01**: Si un test verifica la presencia de muros perimetrales en `StageDefinition`, verificar que el `GodotStageMapReader` y el validador manejen correctamente la ausencia de muros perimetrales sin lanzar warnings o errores fatales.
- **CB-02**: Los marcadores de lógica (`PlayerSpawnMarker`, `GoalZoneMarker`, `GateMarker`, `FloorAreaMarker`) deben conservar sus datos de posición y dimensiones para la lectura del Core sin requerir mallas visibles.

## 5. Fuera de Alcance (Out of Scope)
- Modificaciones a los Stages 2 a 5 del tutorial (ya convertidos previamente).
- Alteraciones al sistema de combate melee o magia fuera del ámbito del Stage 1.
