# Especificación: Migración Integral de Stages de Mazmorra Tutorial a Geometría Cyclops y Enlace Canónico de Secuencia

- **ID**: `77-cyclops-geometry-tutorial-stages`
- **Estado**: Completado
- **Fecha**: 2026-11-16

## 1. Objetivo y Resumen
El usuario reporta que en los stages de la Mazmorra Tutorial continúan viéndose bloques nativos de Godot (`BoxMesh`) en lugar de bloques de Cyclops Level Builder.
La auditoría técnica reveló dos causas raíz:
1. `res://levels/tutorial/tutorial_dungeon.tres` contenía `PackedScene` internas embebidas con mallas primitivas obsoletas (`BoxMesh_ohkbr`, `BoxMesh_bkllw`, etc.) en lugar de referenciar los archivos de escena `.tscn` reales del disco (`stage_01_movement.tscn` a `stage_05_magic.tscn`). Por ello, al ejecutar `tutorial_level.tscn` se instanciaban siempre las salas primitivas antiguas.
2. Los archivos `stage_02_combat.tscn`, `stage_03_loot.tscn`, `stage_04_puzzles.tscn` y `stage_05_magic.tscn` contenían nodos decorativos con mallas `BoxMesh` (`CliffSkirtMesh`, `SouthBridgeMesh`, etc.) y carecían de geometría de bloques Cyclops.

El objetivo de esta especificación es:
- Enlazar canónicamente `tutorial_dungeon.tres` a los 5 archivos `.tscn` del disco como `ExtResource`.
- Migrar los stages 02, 03, 04 y 05 a geometría `CyclopsBlocks` y `CyclopsBlock` con `MeshVectorData` (suelo principal, muros perimetrales, bordillos y puente sur), eliminando todas las mallas `BoxMesh` primitivas.
- Garantizar que al abrir cualquier stage en el editor de Godot o al jugar la mazmorra tutorial completa (stages 1 al 5), toda la geometría visual sea 100% de Cyclops Level Builder y Editor-Friendly.

## 2. Reglas de Negocio / Requerimientos Técnicos
- **RN-01 (Enlace Canónico de Secuencia)**: `tutorial_dungeon.tres` no debe contener `PackedScene` embebidas como subrecursos. La propiedad `stages` debe ser un arreglo de `ExtResource` que apunten directamente a:
  - `res://levels/tutorial/stage_01_movement.tscn`
  - `res://levels/tutorial/stage_02_combat.tscn`
  - `res://levels/tutorial/stage_03_loot.tscn`
  - `res://levels/tutorial/stage_04_puzzles.tscn`
  - `res://levels/tutorial/stage_05_magic.tscn`
- **RN-02 (Eliminación de Mallas Primitivas en Stages 02-05)**: Erradicar los nodos `CliffSkirtMesh` y `SouthBridgeMesh` basados en `BoxMesh` de `Decor` en los stages 02, 03, 04 y 05.
- **RN-03 (Geometría Cyclops en Todos los Stages)**: Cada uno de los stages 02 a 05 debe contener en su jerarquía un nodo `CyclopsBlocks` con bloques `CyclopsBlock` serializados mediante `MeshVectorData` para:
  - Suelo principal (`Block_Floor_Main`) de 13x11 m.
  - Puente sur (`Block_South_Bridge`).
  - Muros perimetrales (`Block_Wall_West`, `Block_Wall_East`, `Block_Wall_North_Left`, `Block_Wall_North_Right`).
  - Bordillos sur (`Block_Curb_South_Left`, `Block_Curb_South_Right`).
- **RN-04 (Editor-Friendly & Preservación de Entidades)**: Las entidades de gameplay (enemigos Orcos, dummies, cofre del tesoro, barriles, llave de cristal, switches de peso, pedestal, altar de magia y balizas) deben conservarse intactas en sus posiciones funcionales.
- **RN-05 (100% Green Tests)**: Las 358+ pruebas unitarias automatizadas deben pasar en verde sin regresiones con `.\test.cmd`.

## 3. Escenarios y Criterios de Aceptación (BDD)
### Escenario 1: Recurso tutorial_dungeon.tres Enlazado Canónicamente
- **Dado** que se inspecciona el recurso `tutorial_dungeon.tres`.
- **Cuando** se lee el listado de `stages`.
- **Entonces** contiene 5 referencias `ExtResource` a los archivos de escena `.tscn` del sistema de archivos, y ninguna `PackedScene` embebida obsoleta.

### Escenario 2: Todos los Stages de Tutorial con Geometría Cyclops
- **Dado** que se inspecciona cualquiera de las 5 escenas de tutorial (`stage_01` a `stage_05`).
- **Cuando** se examina su árbol de nodos en el editor 3D de Godot.
- **Entonces** contiene un nodo `CyclopsBlocks` con bloques `CyclopsBlock` de suelo y muros, y NO existen mallas primitivas `BoxMesh` de suelo o acantilado.

### Escenario 3: Ejecución de la Mazmorra Tutorial en Runtime
- **Dado** que se inicia `tutorial_level.tscn` o se avanza del Stage 1 al Stage 5.
- **Cuando** el jugador progresa a través de las puertas Norte.
- **Entonces** cada sala sucesiva se visualiza con los bloques Cyclops correspondientes y `has_cyclops_geometry` es verdadero en todos los niveles.

## 4. Casos Borde y Manejo de Errores
- Si `tutorial_dungeon.tres` no encuentra un archivo `.tscn`, `GodotStageMapReader` emite error descriptivo sin colapsar el motor.
- Los marcadores de entidades (`CombatTargetMarker`, `CarryableMarker`, etc.) deben mantener su correspondencia con los límites del suelo Cyclops.

## 5. Fuera de Alcance
- Modificación de la IA de combate o de la física del jugador ya estabilizada.
- Geometría de mapas fuera del flujo del Tutorial (Bosque, Aldea o Showroom).
