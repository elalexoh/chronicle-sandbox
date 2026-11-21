# Especificación: Reconstrucción Minimalista de Stage 1 del Tutorial (Arena 4x4 y Reto de Movimiento y Salto)

- **ID**: `78-stage-01-minimal-rebuild`
- **Estado**: Completado
- **Fecha**: 2026-11-16

## 1. Objetivo y Resumen
El objetivo es simplificar y reiniciar el **Stage 1 (Movimiento y Salto)** de la Mazmorra Tutorial ([stage_01_movement.tscn](file:///e:/www/Deeply/clone-ffcc/game/levels/tutorial/stage_01_movement.tscn)) para convertirlo en una arena minimalista, limpia y enfocada de **4x4 metros**.
Se eliminan todos los escalones de elevación anteriores (0.5m, 1.0m, 1.5m), dejando únicamente la superficie plana del suelo, el personaje, el portal de retorno al Hub en el extremo sur y la puerta de avance al Stage 2 en el norte, la cual se abre dinámicamente al moverse y ejecutar un salto.

## 2. Reglas de Negocio / Requerimientos Técnicos
- **RN-01 (Dimensiones de Arena 4x4)**: El suelo principal del Stage 1 tendrá una dimensión exacta de 4x4 metros (`size_xz = Vector2(4, 4)` en `stage_floor_main`), con rango coordinado en $X \in [-2.0, 2.0]$ y $Z \in [-2.0, 2.0]$.
- **RN-02 (Eliminación Completa de Escalones)**: Se suprimen de la jerarquía de la escena los nodos marcadores de elevación (`stage_step_low`, `stage_step_mid`, `stage_step_high`), los bloques Cyclops asociados (`Block_Step_Low_05m`, `Block_Step_Mid_10m`, `Block_Step_High_15m`) y la baliza norte de altura en el reto.
- **RN-03 (Geometría Cyclops Editor-Friendly)**: Toda la geometría física y visual de la arena de 4x4 reside en el contenedor `Decor/CyclopsBlocks`:
  - `Block_Floor_Main`: Plataforma de suelo de 4x1x4 m centrada en $(-2.0, -1.0, -2.0)$.
  - `Block_South_Bridge`: Puente sur de acceso y portal de retorno de 2.0x1.4x1.5 m.
  - `Block_Wall_West` y `Block_Wall_East`: Muros laterales de contención en $X = -2.0$ y $X = 1.95$.
  - `Block_Wall_North_Left` y `Block_Wall_North_Right`: Muros norte de 1.2m de ancho a cada lado, dejando un vano central de 1.6m para la Puerta Norte hacia el Stage 2.
  - `Block_Curb_South_Left` y `Block_Curb_South_Right`: Bordillos sur de contención dejando el paso al puente sur.
- **RN-04 (Reto Simplificado de Movimiento y Salto)**:
  - El director de stages evalúa el reto: el jugador debe registrar movimiento y presionar el botón de Salto [B] (`has_jumped = true`).
  - Al completar el salto, la Puerta Norte se desbloquea (`is_north_gate_open = true`) emitiendo la apertura visual y permitiendo avanzar al Stage 2 al cruzar el umbral norte ($Z \le -1.8$).
- **RN-05 (Posición de Spawns, Puertas y Portal al Hub)**:
  - `PlayerSpawn_Entry`: Posición de inicio en $(0.0, 0.0, 1.2)$.
  - `PlayerSpawn_Return`: Posición al volver del Stage 2 en $(0.0, 0.0, -1.2)$.
  - `NorthGate`: En $Z = -1.9$ con marco `NorthDoorFrame` centrado.
  - `SouthGate` / Return Crystal Portal: En $Z = 1.9$ hacia el puente sur.
- **RN-06 (Verificación Automatizada y Cero Regresiones)**:
  - Actualización de las suites de pruebas unitarias (`test_tutorial_stages.gd`, `test_cyclops_geometry_editor_friendly.gd`, `test_all_tutorial_stages_cyclops.gd`).
  - Ejecución limpia de `.\test.cmd` con el 100% de tests en verde.

## 3. Escenarios y Criterios de Aceptación (BDD)

### Escenario 1: Estructura Minimalista y Ausencia de Escalones en Stage 1
- **Dado** que se carga e instancia `stage_01_movement.tscn`.
- **Cuando** se inspecciona la jerarquía del nodo `Decor/CyclopsBlocks`.
- **Entonces** contiene `Block_Floor_Main` de 4x4 m.
- **Y** NO existen los nodos `Block_Step_Low_05m`, `Block_Step_Mid_10m` ni `Block_Step_High_15m`.

### Escenario 2: Desbloqueo de Puerta Norte con Salto
- **Dado** que el jugador inicia en el Stage 1 con la Puerta Norte bloqueada.
- **Cuando** el jugador se desplaza y ejecuta la acción de Salto [B].
- **Entonces** `TutorialStageDirectorCore` valida el reto como completado.
- **Y** la Puerta Norte se abre, permitiendo el cruce al Stage 2.

### Escenario 3: Retorno al Hub Preservado
- **Dado** que el jugador se encuentra en el Stage 1.
- **Cuando** camina hacia el sur hacia el puente de entrada.
- **Entonces** el Return Crystal Portal permanece accesible para regresar al Hub Central.

## 4. Casos Borde y Manejo de Errores
- Caídas fuera de la arena: Los muros perimetrales y bordillos de Cyclops impiden que el Clavat resbale o se desplace fuera de los 4x4 m.
- Intento de cruzar al norte antes de saltar: La colisión de la Puerta Norte bloqueada retiene al jugador en $Z > -1.7$ hasta que salte.

## 5. Fuera de Alcance (Out of Scope)
- Modificaciones en los Stages 02 a 05 (mantienen su diseño actual).
- Cambios en el sistema de combate melee o magia.
