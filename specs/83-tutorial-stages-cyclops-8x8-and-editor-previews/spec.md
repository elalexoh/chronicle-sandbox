# Especificación: Tutorial Stages 3, 4 y 5 Cyclops 8x8 y Marcadores Editor-Friendly

- **ID**: `83-tutorial-stages-cyclops-8x8-and-editor-previews`
- **Estado**: Completado
- **Fecha**: 2026-11-16

## 1. Objetivo y Resumen
1. Aplicar a los **Stages 3, 4 y 5** del tutorial el mismo tratamiento arquitectónico que a los Stages 1 y 2:
   - Arenas de combate/puzzle de **8x8 metros** planos.
   - Geometría 100% pura de **Cyclops Level Builder** (`Block_Floor_Main`, `Block_South_Bridge`, pilares y dintel norte).
   - Eliminación de todas las mallas primitivas de Godot (`MeshInstance3D` con `BoxMesh`) en `NorthDoorFrame`.
   - Eliminación de muros perimetrales envolventes y bordillos extras.
   - Cotas estandarizadas de puertas ($\pm 3.9$) y spawns ($\pm 3.2$).
2. Resolver el problema de accesibilidad de diseño (**Editor-Friendly**) reportado por el usuario:
   - Dotar a los marcadores (`CombatTargetMarker`, `CarryableMarker`, `WeightSwitchMarker`, `CrystalPedestalMarker`, `MagicAltarMarker`, `GateMarker`) de previsualización 3D responsiva en el editor (`@tool`), de modo que en tiempo de diseño en Godot se vean los modelos 3D / representaciones visuales correspondientes (Orcos, Dummy, Cofre, Barril, Llave, Pedestal, Baldosa, Altar y Puertas) en lugar de ser nodos invisibles.
   - Garantizar que estos previews de editor no se filtren en runtime ni rompan la verificación de pureza geométrica del terreno.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Estandarización 8x8m en Stages 3, 4 y 5)**:
  - Cada escenario tendrá su suelo principal `Block_Floor_Main` de $8.0 \times 8.0\text{ m}$ y $1.0\text{ m}$ de espesor, transform `(-4.0, -1.0, -4.0)`, UVs proporcionales y `stage_floor_main` (`FloorAreaMarker`) en `size_xz = Vector2(8, 8)`.
  - Sin muros perimetrales ni bordillos residuales.
- **RN-02 (Marcos y Puertas Cyclops)**:
  - Marco norte compuesto por `Block_Door_Pillar_Left`, `Block_Door_Pillar_Right` y `Block_Door_Beam_Top` en $Z = -4.05$.
  - Puente sur `Block_South_Bridge` en `(-1.0, -1.4, 3.9)`.
  - `NorthGate` en `(0, 0, -3.9)` y `SouthGate` en `(0, 0, 3.9)`.
  - Spawns: `PlayerSpawn_Entry` en `(0, 0, 3.2)` y `PlayerSpawn_Return` en `(0, 0, -3.2)`.
- **RN-03 (Preservación de Mecánicas y Puzzles)**:
  - **Stage 3 (Cofre y Botín)**: Cofre del tesoro (`treasure_chest_center`) centrado en `(0, 0, 0.0)`.
  - **Stage 4 (Puzzles y Lift & Carry)**: Baldosa de peso en `(2.0, 0, -1.0)`, Pedestal de cristal en `(-2.0, 0, -1.0)`, Barriles en `(2.0, 0, 1.2)` y `(3.0, 0, 1.2)`, Llave de cristal en `(-2.0, 0, 1.2)`.
  - **Stage 5 (Altar de Magia y Spell Stacking)**: Altar de magia centrado en `(0, 0, 0.0)`, dianas/enemigos en `(-2.0, 0, -1.0)` y `(2.0, 0, -1.0)`.
- **RN-04 (Previsualización 3D en Editor para Marcadores)**:
  - Los marcadores operan en modo `@tool`.
  - Al abrir o editar la escena en el editor de Godot, cada marcador genera un nodo hijo de previsualización 3D (`__EditorPreview`) que muestra la malla/modelo correspondiente (Cofre, Orco, Dummy, Barril, Llave, Interruptor, Pedestal, Altar, Puertas).
  - En runtime (`if not Engine.is_editor_hint():`), cualquier preview de editor se destruye inmediatamente en `_ready()` para asegurar que la escena real use los adaptadores desacoplados de gameplay.
- **RN-05 (Compatibilidad de Tests y Paridad Canónica)**:
  - `StageDefinitionBuilder.tutorial_stage(idx)` para `idx = 2, 3, 4` debe reflejar las nuevas cotas 8x8m.
  - La suite automatizada completa debe pasar al 100% en verde con `.\test.cmd`.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Geometría Cyclops Pura en Stages 3, 4 y 5
- **Dado** los archivos `stage_03_loot.tscn`, `stage_04_puzzles.tscn` y `stage_05_magic.tscn`.
- **Cuando** se inspecciona el nodo `Decor/CyclopsBlocks`.
- **Entonces** cada escena contiene `Block_Floor_Main` de 8x8m, `Block_South_Bridge` y el marco norte Cyclops.
- **Y** no contienen ningún `MeshInstance3D` nativo en `Decor`.
- **Y** no contienen muros perimetrales envolventes.

### Escenario 2: Marcadores con Previsualización 3D en Editor
- **Dado** un diseñador de niveles abriendo cualquier stage del tutorial en el editor de Godot.
- **Cuando** se examina el viewport 3D.
- **Entonces** los marcadores de objetivos de combate, cofres, barriles, llaves, switches y pedestales muestran sus formas visuales 3D claras con materiales identificativos.
- **Y** al ejecutar el juego en runtime, dichos helpers no interfieren con la simulación ni duplican mallas.

### Escenario 3: Progresión de Mazmorra sin Regresiones
- **Dado** la ejecución de la mazmorra tutorial completa desde Stage 1 hasta Stage 5.
- **Cuando** se atraviesan las puertas de avance y retorno.
- **Entonces** las transiciones ocurren con las coordenadas normalizadas de entrada y salida ($\pm 3.2$) y las 364+ pruebas pasan en verde.
