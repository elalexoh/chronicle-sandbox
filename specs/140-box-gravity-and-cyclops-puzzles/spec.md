# Especificación: Gravedad en Cajas Empujables y Zona de Puzzles Cyclops en PoC Sandbox

- **ID**: `140-box-gravity-and-cyclops-puzzles`
- **Estado**: Completado
- **Fecha**: 2026-12-02

## 1. Objetivo y Resumen
1. **Gravedad determinista a 60 Hz en cajas (`PushableBoxCore` + `GodotPushableBox` + `GodotPushBoxOrchestrator`)**:
   - Cuando una caja es empujada/jalada fuera del borde de una plataforma elevada (o inicia en altura), cae de forma determinista a 60 Hz hasta apoyarse sobre el suelo o plataforma inferior detectada, con feedback visual de aterrizaje (polvo/micro-squash).
   - Mientras la caja está cayendo (`is_falling`), el agarre/empuje se libera limpiamente para evitar que el jugador quede flotando o acoplado en el aire.
2. **Zona de Puzzles 100% Cyclops en `poc_sandbox`**:
   - Reemplazar los modelos de la zona de puzzles (caja empujable, baldosa de peso, pedestal y reja/barreras) por bloques **`CyclopsBlock`** de tamaño proporcional a cada elemento.
   - Añadir una **plataforma Cyclops de `2.0m` de altura** con escalones accesibles para el jugador y una **segunda caja empujable** encima para probar la caída por gravedad al nivel del suelo (`y = 0.0`).

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Gravedad Determinista 60 Hz en `PushableBoxCore`)**:
  - `PushableBoxCore` incorpora `step_gravity(delta: float, support_ground_y: float) -> Dictionary` con velocidad vertical `_vertical_velocity: float`, gravedad configurable (`gravity_mps2: float = 20.0`, caída máxima `max_fall_speed_mps: float = 16.0`) y detección de aterrizaje cuando `_position.y <= support_ground_y`.
  - Al tocar suelo, `_position.y = support_ground_y`, `_vertical_velocity = 0.0`, `_is_falling = false` y emite `landed_now = true`.
- **RN-02 (Detección de Suelo de Plataforma en Adaptador)**:
  - `GodotPushableBox` detecta la altura de soporte `support_ground_y` debajo de la caja mediante `RayCast3D` / consulta de física (`PhysicsRayQueryParameters3D` excluyendo su propio `BoxBody`), con fallback a `0.0` en entornos headless sin árbol de colisión.
- **RN-03 (Liberación al Caer por el Borde)**:
  - Si la caja entra en caída (`is_falling() == true`), `PushBoxInteractionCore` libera automáticamente el agarre (`release()`) para que el jugador no quede acoplado ni flote fuera de la plataforma.
  - Si la caja vuelve a `reset_to_spawn()`, su `_position` y `_vertical_velocity` se restauran a `_spawn_position` (incluyendo si su spawn está a `y = 2.0`).
- **RN-04 (Elementos de Puzzle con `CyclopsBlock` en `poc_sandbox`)**:
  - `GodotPushableBox` soporta modo visual `use_cyclops_visual: bool` (usando `CyclopsBlock` en lugar de `BoxMesh` genérico cuando se solicita o en `poc_sandbox`).
  - En `poc_sandbox.gd` / `Zone2_Puzzles`, la baldosa de peso (`WeightSwitch`), el pedestal de cristal, la reja y las cajas empujables se representan con bloques `CyclopsBlock` de tamaño proporcional y colores distintivos.
- **RN-05 (Prueba de Caída desde 2.0m en `poc_sandbox`)**:
  - En `Zone2_Puzzles` de `poc_sandbox`, se construye una plataforma `CyclopsBlock` de `2.0` unidades de altura (`height = 2.0`), con escalones Cyclops (`0.5m`, `1.0m`, `1.5m`) para que el jugador suba fácilmente, y una segunda `GodotPushableBox` (`poc_push_box_high`) colocada sobre la plataforma (`y = 2.0`) lista para empujarse al vacío hacia `y = 0.0`.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: La caja cae por gravedad al salir de una plataforma de 2.0m
- **Dado** que `poc_push_box_high` está sobre una plataforma a `y = 2.0` y el jugador la empuja fuera del borde
- **Cuando** `support_ground_y` debajo de la caja pasa a `0.0`
- **Entonces** la caja libera al jugador, cae progresivamente acelerada por gravedad a 60 Hz y aterriza limpiamente en `y = 0.0` generando feedback visual.

### Escenario 2: Zona de puzzles Cyclops proporcional en `poc_sandbox`
- **Dado** que se inicia `poc_sandbox`
- **Cuando** el jugador visita `Zone2_Puzzles`
- **Entonces** las cajas, la baldosa de peso, el pedestal, la reja y la plataforma elevada de `2.0m` con escalones están construidos con bloques `CyclopsBlock` proporcionales y funcionales.

## 4. Casos Borde
- **Caja cayendo sobre un `WeightSwitch`**: al aterrizar en `y = 0.0` dentro del radio del interruptor, activa el *snap* magnético y el interruptor de peso.
- **Headless / Sin `World3D`**: si `get_world_3d()` es nulo en tests unitarios, `support_ground_y` hace fallback seguro a `0.0` (o al valor pasado explícitamente en el test).

## 5. Fuera de Alcance
- Daño a enemigos por aplastamiento de caja al caer.
- Cajas empujables flotantes o con rebote elástico.
