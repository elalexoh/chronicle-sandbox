# Especificación: Stage 2 Pure Cyclops 8x8 Arena

- **ID**: `82-stage-02-pure-cyclops-8x8-arena`
- **Estado**: Completado
- **Fecha**: 2026-11-16

## 1. Objetivo y Resumen
Aplicar al Stage 2 (`stage_02_combat.tscn`) el mismo tratamiento arquitectónico y visual que al Stage 1:
1. Reconstruir la arena de combate con un tamaño de **8x8 metros** planos.
2. Utilizar exclusivamente geometría nativa de **Cyclops Level Builder** (`CyclopsBlock`).
3. Eliminar todas las mallas primitivas nativas de Godot (`BoxMesh`, `MeshInstance3D`) del marco de la puerta norte (`NorthDoorFrame`), sustituyéndolas por pilares y dintel de `CyclopsBlock`.
4. Eliminar los muros perimetrales envolventes y bordillos extras para dejar una arena abierta, limpia y minimalista.
5. Preservar la mecánica y reto de combate (`DEFEAT_ENEMIES` con 2 orcos y el dummy inmortal) y los portales Norte y Sur.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Dimensiones de Arena 8x8m)**: El suelo principal debe ser de 8.0 x 8.0 metros (`Block_Floor_Main`), centrado en `(0, 0)`, abarcando desde X: -4.0 a 4.0 y Z: -4.0 a 4.0.
- **RN-02 (Pureza Geométrica Cyclops)**: Cero nodos `MeshInstance3D` con mallas primitivas de Godot (`BoxMesh`) en la escena. La totalidad de la geometría visual debe residir dentro de `Decor/CyclopsBlocks`.
- **RN-03 (Marco de Puerta Norte en Cyclops)**: Los pilares laterales y el dintel superior del vano norte deben modelarse con bloques `CyclopsBlock` (`Block_Door_Pillar_Left`, `Block_Door_Pillar_Right`, `Block_Door_Beam_Top`) en el límite norte de la arena (`Z = -4.0`).
- **RN-04 (Posicionamiento Coherente de Spawns y Reto)**:
  - `PlayerSpawn_Entry`: `(0, 0, 3.2)`
  - `PlayerSpawn_Return`: `(0, 0, -3.2)`
  - `NorthGate`: posición `(0, 0, -3.9)`, `gap_width = 1.6`, `trigger_margin = 0.35`
  - `SouthGate`: posición `(0, 0, 3.9)`, `gap_width = 1.6`, `trigger_margin = 0.35`
  - Objetivos de combate distribuidos armónicamente en el espacio 8x8: Dummy en `(0, 0, 1.0)`, Orc Raider A en `(-2.0, 0, -1.0)`, Orc Warrior B en `(2.0, 0, -1.0)`.
- **RN-05 (Reto de Combate Funcional)**: Derrotar a los 2 orcos desbloquea de forma reactiva y permanente la Puerta Norte, permitiendo cruzar al Stage 3.
- **RN-06 (Integridad de Tests Headless)**: Toda la suite de 363+ tests debe pasar en verde con `.\test.cmd`.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Suelo y marco de puerta 100% Cyclops en Stage 2
- **Dado** la escena `game/levels/tutorial/stage_02_combat.tscn`.
- **Cuando** se inspecciona el nodo `Decor/CyclopsBlocks`.
- **Entonces** debe contener `Block_Floor_Main` con dimensiones 8x8m, `Block_South_Bridge` y los bloques del marco norte (`Block_Door_Pillar_Left`, `Block_Door_Pillar_Right`, `Block_Door_Beam_Top`).
- **Y** no debe existir ningún `MeshInstance3D` nativo fuera de los bloques de Cyclops.

### Escenario 2: Ausencia de muros perimetrales envolventes
- **Dado** `stage_02_combat.tscn`.
- **Cuando** se consulta la jerarquía.
- **Entonces** no deben existir `Block_Wall_West`, `Block_Wall_East`, `Block_Wall_North_Left`, etc., dejando la arena abierta de 8x8m.

### Escenario 3: Reto de combate y avance a Stage 3
- **Dado** el jugador en Stage 2 con los dos orcos derrotados.
- **Cuando** el jugador cruza hacia el norte (`z <= -3.55`).
- **Entonces** el director tutorial avanza hacia el Stage 3 (Cofre y Botín) sin colisiones bloqueantes.

## 4. Casos Borde y Manejo de Errores
- Al regresar desde el Stage 3 por la puerta sur, el jugador aparece en `PlayerSpawn_Return` (`Z = -3.2`) con la puerta norte ya desbloqueada.

## 5. Fuera de Alcance (Out of Scope)
- Modificaciones a los Stages 3, 4 y 5.
