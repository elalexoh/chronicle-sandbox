# Especificación: Colisión AABB Determinista y Apilamiento en Bordes para Cajas Lanzables

- **ID**: `196-aabb-throwable-box-stacking`
- **Estado**: Aprobado
- **Fecha**: 2026-12-09

## 1. Objetivo y Resumen
Eliminar por completo el solapamiento/atravesamiento entre cajas/barriles lanzados (`CarryableEntityCore`) y otras cajas estacionarias (`CarryableEntityCore` o `PushableBoxCore`) cuando caen sobre el borde o impactan lateralmente tras un lanzamiento desde lejos. Se implementa resolución de volumen AABB determinista a 60 Hz separada por ejes (`XZ` luego `Y`) en el Core puro y detección multi-punto (centro + 4 esquinas) en el adaptador `GodotPuzzleOrchestrator` para geometría estática del escenario.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Volumen AABB Explícito):** Toda entidad `CarryableEntityCore` posee dimensiones AABB deterministas (`half_extent` y `height`) coherentes con su representación 3D (`0.35 m` / `0.75 m` para barriles/cajas; `0.225 m` / `0.70 m` para llaves de cristal).
- **RN-02 (No Atravesamiento Lateral en Vuelo):** Durante el lanzamiento (`STATE_THROWN`), si la caja impacta lateralmente contra otra caja estacionaria (`CarryableEntityCore` o `PushableBoxCore`) a su misma altura, la velocidad horizontal se detiene en la cara de contacto respetando la separación mínima `half_A + half_B`, cayendo verticalmente junto a ella sin invadir su volumen.
- **RN-03 (Apilamiento con Solape sin Centrado):** Si la caja lanzada cae desde arriba con cualquier solape horizontal sobre la tapa superior de otra caja (`CarryableEntityCore` con `stack_level < max_stack_height` o `PushableBoxCore`), queda apoyada/apilada encima (`y = base.y + base_height`) **conservando su posición `(x, z)` de caída sin centrarse**.
- **RN-04 (Tope de Torre `max_stack_height`):** Si la caja lanzada cae sobre una torre que ya alcanzó `max_stack_height` (3 niveles), no se apila un 4.º nivel ni la atraviesa: se resuelve horizontalmente hacia el borde más cercano para caer al lado.
- **RN-05 (Soporte Multi-Punto en Escenario Estático):** En `GodotPuzzleOrchestrator`, la detección de suelo/repisas estáticas para objetos lanzados usa 5 puntos (centro + 4 esquinas) y excluye los `GroundBody`/`BoxBody` de cajas para evitar conflictos con la resolución AABB del Core.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Lanzamiento desde lejos cayendo en el borde de otra caja
- **Dado** una caja estacionaria A en `(0, 0, 2)` y una caja lanzada B cayendo desde arriba con su centro en `(0.55, 0.9, 2.0)` (solapando el borde derecho de A sin centrarse)
- **Cuando** B desciende hasta alcanzar la tapa superior de A (`y = 0.75`)
- **Entonces** B pasa a `STATE_STACKED` sobre A en `(0.55, 0.75, 2.0)` manteniendo su `x = 0.55` sin centrarse ni atravesar a A.

### Escenario 2: Impacto lateral en vuelo contra caja estacionaria o PushableBox
- **Dado** una caja empujable o barril estacionario en `(0, 0, 2)` y una caja B lanzada horizontalmente hacia `+Z` a baja altura (`y = 0.2`)
- **Cuando** B alcanza la cara frontal del obstáculo
- **Entonces** B frena en `Z <= 2.0 - (half_B + half_obs)` sin invadir el AABB del obstáculo y cae al suelo en frente de él.

## 4. Casos Borde y Manejo de Errores
- Colisiones diagonales contra esquinas: resolución por eje de menor penetración en `XZ`.
- Cajas nulas o derrotadas (`is_defeated()`) son ignoradas como obstáculos.
- Compatibilidad hacia atrás: parámetros opcionales en `step_thrown_physics` con defaults vacíos para no romper llamadas existentes.

## 5. Fuera de Alcance (Out of Scope)
- Simulación física de vuelco/rotación (`RigidBody3D`) o gravedad en cadena al retirar una caja inferior de una torre ya formada.
