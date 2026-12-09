# Especificación: Paquete Unificado de Juice en Puzzles e Interacción con Objetos

- **ID**: `200-puzzle-and-object-interaction-juice`
- **Estado**: Aprobado
- **Fecha**: 2026-12-09

## 1. Objetivo y Resumen
Añadir retroalimentación visual, sonora y kinestésica (*game feel / juice*) a la resolución de puzzles e interacción con objetos en los adaptadores universales (`GodotPuzzleOrchestrator`, `GodotPushableBox`, `GodotPushBoxOrchestrator`, `GodotElementalReceptor`, `GodotNacarFountain`) y en `poc_dungeon_level.gd` (puertas y transición entre salas), manteniendo la arquitectura Clean Core y la compatibilidad 100% headless (`.\test.cmd`).

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Puertas y Transición en `poc_dungeon`)**:
  - Al abrirse `north_gate`, la barrera visual anima su descenso/colapso con `Tween` y flash de emisión, disparando un `trigger_shake()` suave en `GodotFollowCameraAdapter`.
  - Al cruzar Puerta Norte o Sur, `_transition_to_stage()` ejecuta un fade corto (`~0.18s` out + `~0.18s` in) mediante `GodotScreenTransitionAdapter` (o overlay equivalente seguro en headless), bloqueando brevemente el input del jugador durante el cambio de sala.
- **RN-02 (Receptores y Obstáculos Elementales)**:
  - Un receptor que se activa realiza un *pop* de escala (`TRANS_BACK`) y emite partículas de burst del color de su elemento.
  - Un obstáculo (`is_obstacle = true`) al destruirse realiza un *squash/pop* animado, flash de emisión, burst de partículas elementales y `trigger_shake()` en la cámara antes de ocultarse.
  - Si un hechizo de elemento **incorrecto** impacta dentro del radio de un receptor/obstáculo no activado, este ejecuta un micro-temblor lateral, emite chispas neutras y reproduce un SFX sordo de rechazo (`sfx_receptor_reject`).
- **RN-03 (Cajas Empujables y Placas de Peso)**:
  - Al enganchar una caja (`STATE_ENGAGING`), la malla realiza un *squash* sutil de peso.
  - Al hacer *snap* magnético sobre una `WeightSwitchMarker`, la caja ejecuta un *squash & stretch* vertical, emite partículas en la base y reproduce `sfx_box_snap`.
  - `WeightSwitchMarker` anima físicamente su altura Y (hundimiento al activarse, retorno al soltarse).
  - Al reiniciar cajas (`reset_all_boxes()`), las cajas reaparecen con un *pop* de escala (`0.1 -> 1.0`), partículas azules y `sfx_box_reset`.
- **RN-04 (Pedestales de Cristal y Objetos Cargables)**:
  - Al colocar una `KIND_CRYSTAL_KEY` en un `CrystalPedestalMarker`, el cristal desciende/encaja suavemente con `Tween`, comienza a rotar suavemente sobre el pedestal, emite partículas celestes y reproduce `sfx_pedestal_unlock`.
  - Los objetos cargables (`CarryableEntityCore`) muestran un *pop* de escala al levantarse y un *squash* + puff de polvo al aterrizar tras ser lanzados.
- **RN-05 (Fuentes de Nácar, Cofre Opcional y HUD)**:
  - Al recargar magia en `GodotNacarFountain`, la baldosa pulsa en escala/brillo, emite partículas ascendentes del color elemental y el `MagicHudPanel` de `poc_dungeon` hace un *pop* de escala (`1.12 -> 1.0`).
  - Al abrir `OptionalChest`, el cofre ejecuta un *pop* de escala + partículas doradas.
- **RN-06 (Catálogo de Audio Extendido con Fallback)**:
  - `AudioCatalogCore` registra `sfx_pedestal_unlock`, `sfx_obstacle_shatter`, `sfx_box_snap`, `sfx_box_reset` y `sfx_receptor_reject` reutilizando `.wav` existentes con variación de `pitch_min`/`pitch_max` y `volume_db`.
  - `sfx_plate_press` y `sfx_gate_open` incorporan variación sutil de pitch para evitar fatiga auditiva.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Resolución de Obstáculo y Receptor Elemental
- **Dado** un `GodotElementalReceptor` de tipo `PYRA` en la sala.
- **Cuando** detona un hechizo `CRIO` en su radio.
- **Entonces** permanece inactivo, ejecuta micro-temblor de rechazo y emite `sfx_receptor_reject`.
- **Cuando** detona un hechizo `PYRA` en su radio.
- **Entonces** se activa con *pop* de escala y partículas `PYRA`; si es obstáculo, colapsa con animación y dispara `trigger_shake()` en cámara.

### Escenario 2: Encaje de Llave Cristal en Pedestal y Apertura de Puerta
- **Dado** una Llave Cristal soltada sobre un `CrystalPedestalMarker`.
- **Cuando** `GodotPuzzleOrchestrator` detecta la llave en rango.
- **Entonces** reproduce `sfx_pedestal_unlock`, anima el encaje/rotación del cristal y, si abre `north_gate`, anima la barrera de la puerta y sacude la cámara.

### Escenario 3: Seguridad Headless
- **Dado** cualquier adaptador con `Tween` o partículas instanciadas en pruebas unitarias sin `SceneTree`.
- **Cuando** se invocan sus métodos de feedback (`trigger_snap_feedback`, `try_activate_by_spell`, etc.).
- **Entonces** no se producen errores ni crashes y `.\test.cmd` pasa al 100%.

## 4. Casos Borde y Manejo de Errores
- **Spam de interacciones / Tweens concurrentes**: Todo `Tween` creado debe guardar referencia y hacer `if _tween != null and _tween.is_valid(): _tween.kill()` antes de crear uno nuevo.
- **Nodos fuera del árbol (`not is_inside_tree()`)**: Todo `create_tween()`, `get_tree()` o emisión de partículas debe estar protegido con `is_inside_tree()`.
- **Transición interrumpida**: Si `_is_stage_transitioning` es `true`, no se disparan nuevas transiciones de puerta hasta finalizar el fade de entrada.

## 5. Fuera de Alcance (Out of Scope)
- Creación o edición de archivos `.wav` binarios externos o modelos `.glb` en Blender.
- Cambios en las reglas deterministas de `FX32` o en la tabla canónica de controles (`AGENTS.md`).
