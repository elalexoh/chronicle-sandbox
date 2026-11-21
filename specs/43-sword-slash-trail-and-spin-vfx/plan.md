# Plan Técnico: Estela de Espada (Slash Trail), Torbellino 360° y Latigazo Elástico

- **Spec Asociada**: `specs/43-sword-slash-trail-and-spin-vfx/spec.md`
- **Fecha**: 2026-11-13

## 1. Arquitectura y Diseño de Solución

Para dotar al combate cuerpo a cuerpo del "cubito" (y cualquier otro modelo sin clips de ataque horneados) de una respuesta visual ágil estilo Zelda Wind Waker / Kirby / anime:
1. **Lógica Pura de Curvas (`src/core/combat_motion_curves.gd`)**:
   - `calculate_whip_curve(progress: float) -> float`: Transforma el tiempo normalizado $t \in [0.0, 1.0]$ en una trayectoria con 3 fases:
     - $t \in [0.0, 0.20]$: Anticipación hacia atrás (tensión/carga breve, $-0.25$).
     - $t \in [0.20, 0.55]$: Tajo explosivo (*snap slash*) acelerado hasta cruzar el frente y rebasar levemente el límite ($1.10$).
     - $t \in [0.55, 1.00]$: Amortiguación elástica con inercia hacia la posición final ($1.00$).
   - `calculate_slash_alpha(progress: float) -> float`: Controla la curva de opacidad de la estela para aparecer instantáneamente al iniciar el tajo explosivo ($t \ge 0.15$) y disiparse suavemente al final del movimiento.
2. **Generación Procedural de Malla de Estela (`GodotCharacterVisualAdapter`)**:
   - **`SlashArcMesh` (ArrayMesh)**: Genera un arco de cinta cilíndrico curvo de radio interior $0.4\text{m}$ y exterior $1.25\text{m}$ que barre $120^\circ$. El material usa `BLEND_MODE_ADD`, `SHADING_MODE_UNSHADED`, `CULL_DISABLED` y `TRANSPARENCY_ALPHA`.
   - **`SpinAttackDiscMesh` (ArrayMesh / CylinderMesh)**: Disco torbellino de $1.8\text{m}$ de radio exterior con gradiente concéntrico para el ataque cargado 360°.
3. **Orientación de Estelas según Ataque**:
   - `ATTACK_1`: Tajo horizontal derecho $\to$ izquierdo a la altura de la cintura/pecho.
   - `ATTACK_2`: Tajo diagonal invertido ascendente.
   - `ATTACK_3` / `JUMP_ATTACK`: Tajo vertical descendente sobre el eje longitudinal.
   - `CHARGE_ATTACK`: Activación del disco 360° en el plano horizontal a $0.5\text{m}$ del suelo, rotando en torno al eje Y.

## 2. Archivos a Crear / Modificar

| Archivo | Acción (Crear/Modificar) | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/combat_motion_curves.gd` | Crear | Curvas matemáticas puras (`RefCounted`): cálculo de latigazo elástico y fade de estela. |
| `game/src/core/character_visual_config.gd` | Modificar | Parámetros de estela (`slash_trail_enabled`, `slash_trail_color`, `spin_disc_radius`, `spin_disc_color`). |
| `game/src/adapters/godot_character_visual_adapter.gd` | Modificar | Construcción de mallas procedurales `_slash_arc_mesh` y `_spin_disc_mesh`, integración con curvas en `_apply_combat_weapon_and_slash_pose`. |
| `game/tests/unit/test_sword_slash_trail.gd` | Crear | Pruebas unitarias de las curvas matemáticas, visibilidad, orientación y tiempos de vida de las estelas. |
| `docs/contexto_proyecto.md` | Modificar | Actualización de la Matriz Canónica y registro de la especificación 43 completada. |

## 3. Contratos, Modelos e Interfaces

```gdscript
class_name CombatMotionCurves
extends RefCounted

## Curva de latigazo elástico (Anticipación -> Snap explosivo -> Deceleración con rebote inercial)
static func calculate_whip_curve(progress: float) -> float

## Curva de alfa de la estela (Aparece en fase de snap, se desvanece en fase inercial)
static func calculate_slash_alpha(progress: float) -> float
```

En `GodotCharacterVisualAdapter`:
- `_slash_arc_mesh: MeshInstance3D`
- `_spin_disc_mesh: MeshInstance3D`
- `_slash_arc_material: StandardMaterial3D`
- `_spin_disc_material: StandardMaterial3D`

## 4. Estrategia de Pruebas y Mocks (Obligatorio)

- **Mocks / Fakes**: `CombatMotionCurves` es lógica pura en `src/core/` sin dependencias de nodos ni GPU, testeable directamente de forma determinista.
- **Pruebas Unitarias (`test_sword_slash_trail.gd`)**:
  - Test 1: Verificar que `CombatMotionCurves.calculate_whip_curve` produce anticipación negativa en $t < 0.20$, aceleración pronunciada en $t \in [0.20, 0.55]$, y convergencia a $1.0$ al final.
  - Test 2: Verificar que `CombatMotionCurves.calculate_slash_alpha` inicia en 0.0, alcanza su pico durante el corte activo y decae hacia 0.0 al finalizar.
  - Test 3: Verificar que `GodotCharacterVisualAdapter` crea los nodos `SlashArcMesh` y `SpinAttackDiscMesh` con materiales aditivos no iluminados.
  - Test 4: Verificar que durante `ATTACK_1`, `ATTACK_2` y `ATTACK_3`, la estela de arco se vuelve visible y se orienta según el tipo de tajo.
  - Test 5: Verificar que durante `CHARGE_ATTACK`, el disco de giro 360° se activa y rota.
  - Test 6: Verificar que al volver a `IDLE` o interrumpirse la animación, las estelas se ocultan inmediatamente.
- **Ejecución**: Ejecutar `.\test.cmd` para garantizar que todos los tests existentes y nuevos pasen con 0 fallos.

## 5. Riesgos y Consideraciones Técnicas

- **Rendimiento / Memory Leaks**: Las mallas procedurales se generan una sola vez al instanciar el adaptador o mediante mallas estáticas generadas por código; no se instancian ni liberan nodos por cada frame.
- **Pixelation / Retro Aesthetic**: Los materiales no iluminados (`SHADING_MODE_UNSHADED`) garantizan contraste visual nítido y consistente incluso a través del shader retro pixelado de Nintendo DS.
