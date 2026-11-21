# Plan Técnico: Reconstrucción Minimalista de Stage 1 del Tutorial (Arena 4x4 y Reto de Movimiento y Salto)

- **Spec Asociada**: `specs/78-stage-01-minimal-rebuild/spec.md`
- **Fecha**: 2026-11-16

## 1. Arquitectura y Diseño de Solución
El Stage 1 del Tutorial se simplifica a una arena minimalista y contenida de 4x4 metros ($X \in [-2, 2]$, $Z \in [-2, 2]$).
- **Separación Limpia**:
  - **Escena (.tscn)**: `game/levels/tutorial/stage_01_movement.tscn` contendrá los marcadores de sala (`FloorAreaMarker` de 4x4, `WallMarker` para límites perimetrales y vano norte, `GateMarker` norte y sur, `PlayerSpawnMarker`) y nodos nativos de `CyclopsBlocks` serializados (`Block_Floor_Main` de 4x4, puente sur, muros perimetrales y bordillos).
  - **Lógica Core**: `StageDefinitionBuilder.tutorial_stage(0)` se actualiza para coincidir con la geometría limpia de 4x4 m y reto de movimiento + salto sin escalones.
  - **Pruebas**: Se actualizan las aserciones de `test_cyclops_geometry_editor_friendly.gd` y `test_tutorial_stages.gd` para reflejar la eliminación de los escalones y las nuevas cotas de 4x4 m.

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/levels/tutorial/stage_01_movement.tscn` | Modificar | Reestructuración de markers y geometría Cyclops a 4x4 m sin escalones |
| `game/tests/fakes/stage_definition_builder.gd` | Modificar | Actualización de preset fake del Stage 0 (4x4 m, sin escalones, reto salto) |
| `game/tests/unit/test_tutorial_stages.gd` | Modificar | Actualización de coordenadas de prueba de colisión y paso norte para 4x4 m |
| `game/tests/unit/test_cyclops_geometry_editor_friendly.gd` | Modificar | Sustitución de verificación de escalones por validación de la arena minimalista 4x4 |
| `docs/contexto_proyecto.md` | Modificar | Registro de la Spec 78 en la base de conocimiento viva |

## 3. Contratos, Modelos e Interfaces
- **Geometría Cyclops en Stage 1**:
  - `Block_Floor_Main`: Malla rectangular de 4.0 x 1.0 x 4.0 m con origen en $(-2.0, -1.0, -2.0)$.
  - `Block_South_Bridge`: Malla de puente sur de 2.0 x 1.4 x 1.5 m con origen en $(-1.0, -1.4, 1.9)$.
  - `Block_Wall_West`: Malla de 0.5 x 2.4 x 4.0 m en $(-2.25, 0.0, -2.0)$.
  - `Block_Wall_East`: Malla de 0.5 x 2.4 x 4.0 m en $(1.75, 0.0, -2.0)$.
  - `Block_Wall_North_Left`: Malla de 1.2 x 2.4 x 0.5 m en $(-2.0, 0.0, -2.25)$.
  - `Block_Wall_North_Right`: Malla de 1.2 x 2.4 x 0.5 m en $(0.8, 0.0, -2.25)$ dejando vano central de 1.6 m ($X \in [-0.8, 0.8]$).
  - `Block_Curb_South_Left` y `Block_Curb_South_Right`: Bordillos en $Z = 1.75$.
- **Spawns y Puertas**:
  - `PlayerSpawn_Entry`: $(0.0, 0.0, 1.2)$.
  - `PlayerSpawn_Return`: $(0.0, 0.0, -1.2)$.
  - `NorthGate`: $(0.0, 0.0, -1.9)$.
  - `SouthGate`: $(0.0, 0.0, 1.9)$.

## 4. Estrategia de Pruebas y Mocks (Obligatorio)
- **Mocks / Fakes**: `StageDefinitionBuilder.tutorial_stage(0)` adaptado a 4x4 m.
- **Pruebas Automatizadas**:
  - `test_cyclops_geometry_editor_friendly.gd`: Verifica que `stage_01_movement.tscn` tiene `CyclopsBlocks`, `Block_Floor_Main`, `Block_South_Bridge`, muros y ningún escalón.
  - `test_all_tutorial_stages_cyclops.gd`: Sigue validando que los 5 stages tienen CyclopsBlocks y no tienen BoxMesh residuales.
  - `test_tutorial_stages.gd`: Verifica el reto de salto para abrir la puerta norte y la transición al cruzar el umbral norte ajustado.
- **Comando de Verificación**: `.\test.cmd` (Clean CLI).

## 5. Riesgos y Consideraciones Técnicas
- **Retorno al Hub**: Al reducir a 4x4 m, la distancia entre el spawn inicial $(0, 0, 1.2)$ y el portal sur $(0, 0, 1.9)$ es más corta; se calibran los márgenes de trigger (`trigger_margin = 0.35`) para evitar activaciones indeseadas al aparecer.
