# Especificación: Estandarización Métrica de Salto (1 Unidad Cyclops) y Colisión Dinámica In-Place

- **ID**: `87-metric-jump-and-dynamic-collider-sync`
- **Estado**: Completado
- **Fecha**: 2026-11-16

## 1. Objetivo y Resumen
Unificar y estandarizar el sistema de salto y colisión para todos los personajes jugables (`Durazno`, `Kenney Cubito`, `Annia`, `Orco Guerrero`) bajo el estándar métrico de **Cyclops Level Builder (`1 unidad = 1 metro`)**:
1. **Erradicación del desfase visual-colisión en salto (*In-Place Hips Anchor*)**: Eliminar la traslación vertical extra del hueso `Hips` en `Jumping.fbx` para que el modelo de Durazno y Annia permanezca siempre dentro de la cápsula de colisión igual que Cubito.
2. **Salto Métrico Parametrizado por Unidades de Bloque (`target_jump_height` y `jump_time_to_apex`)**: Establecer por defecto una altura de salto de **`1.20 m`** (1 unidad de bloque de Cyclops + `0.20 m` de holgura) con tiempo al ápice de **`0.30 s`**, derivando automáticamente `jump_velocity` (`8.0 m/s`) y `gravity` (`26.67 m/s²`).
3. **Colisión Dinámica en Salto (*Dynamic Jump Leg-Tuck*)**: Contraer dinámicamente la base inferior de la cápsula de colisión mientras el personaje está en el aire (`jump_collider_tuck = 0.22 m`), acompañando la flexión de piernas del modelo y evitando enganches con bordes de bloques de `1.0 m`.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Anclaje In-Place del Hueso Hips en Saltos FBX)**:
  - En `GodotCharacterVisualAdapter._trim_animation()`, toda pista `TYPE_POSITION_3D` correspondiente a `Hips` debe anclar sus coordenadas `(X, Y, Z)` al valor base del despegue (`start_t`), preservando intactas todas las pistas de rotación esquelética (`TYPE_ROTATION_3D`).
- **RN-02 (Física de Salto Basada en Unidades de Grid Cyclops)**:
  - En `PlayerLocomotionConfig` y `GodotPlayerController`:
    - `use_metric_jump: bool = true` (activo por defecto).
    - `target_jump_height: float = 1.20` (en metros / unidades Cyclops; permite saltar bloques de `1.0` unidad limpiamente).
    - `jump_time_to_apex: float = 0.30` (segundos hasta alcanzar el punto más alto).
    - Fórmulas cinemáticas automáticas cuando `use_metric_jump == true`:
      $$g = \frac{2 \cdot H_{\text{target}}}{T_{\text{apex}}^2}, \qquad v_0 = \frac{2 \cdot H_{\text{target}}}{T_{\text{apex}}}$$
    - Con $H_{\text{target}} = 1.20\text{ m}$ y $T_{\text{apex}} = 0.30\text{ s}$: $v_0 = 8.0\text{ m/s}$ y $g \approx 26.67\text{ m/s}^2$, produciendo exactamente `get_max_jump_height() == 1.20 m`.
- **RN-03 (Cápsula de Colisión Dinámica en el Aire — Jump Tuck)**:
  - En `GodotPlayerController`:
    - `@export var dynamic_jump_collider: bool = true`
    - `@export_range(0.0, 0.50, 0.02) var jump_collider_tuck: float = 0.22`
    - Mientras el personaje está en el aire (`not on_floor`), la cápsula reduce su altura desde la base inferior en hasta `jump_collider_tuck` (manteniendo el tope superior en la cabeza `capsule_height` y elevando el punto inferior de los pies en `+tuck`), y recupera suavemente su dimensión completa al aterrizar.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Durazno permanece dentro de la cápsula durante todo el salto
- **Dado** el personaje Durazno ejecutando `Durazno_Jump`.
- **Cuando** la animación avanza al ápice del salto (`t = 0.27s`).
- **Entonces** la pista de posición del hueso `Hips` no añade desplazamiento vertical extra sobre el `CharacterBody3D` y el modelo se mantiene alineado con la cápsula de colisión.

### Escenario 2: Salto métrico supera bloques de 1 unidad de Cyclops
- **Dado** la configuración por defecto (`target_jump_height = 1.20`, `jump_time_to_apex = 0.30`).
- **Cuando** se consulta `get_max_jump_height()` en `PlayerLocomotionCore`.
- **Entonces** la altura máxima de salto es exactamente `1.20 m` ($> 1.0\text{ unidad}$ de Cyclops).

### Escenario 3: Contracción dinámica de la cápsula en el aire
- **Dado** `dynamic_jump_collider = true` y `jump_collider_tuck = 0.22`.
- **Cuando** el jugador salta y se encuentra en el aire.
- **Entonces** el `CapsuleShape3D` reduce su altura y eleva su centro para despejar la parte inferior de las piernas encogidas, y al tocar tierra restaura `capsule_height` completo.
