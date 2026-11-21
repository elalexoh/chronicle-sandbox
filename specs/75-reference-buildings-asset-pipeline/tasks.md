# Tareas: Pipeline de Assets de Construcciones y Árboles

- **Spec**: `specs/75-reference-buildings-asset-pipeline/spec.md`
- **Plan**: `specs/75-reference-buildings-asset-pipeline/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Definición y Preparación
- [x] **T01**: Crear la especificación, el plan técnico y esta lista de tareas con la paleta mediterránea, escala 1u=1m y alcance de la iteración 1.
- [x] **T02**: Configurar en Blender la colección `75_reference_buildings`, los materiales planos de la paleta y el entorno de render Workbench con `view_transform = 'Standard'`.

## Fase 2: Blockout y Componentes
- [x] **T03**: Construir el blockout de `house_a` (cimiento, muros, hastiales, tejado a dos aguas, alero y cumbrera) con bbox final `8.76 × 7.83 × 6.77 m`.
- [x] **T04**: Añadir los componentes `door_arched` y `window_rect` con sus pivotes de anclaje, y colocarlos en `house_a` (puerta, ventanas superiores, inferior, lateral y traseras).
- [x] **T05**: Construir `olive_tree_a` y `cypress_a` con troncos de 8 lados y copas de icosaedros aplanados.

## Fase 3: Validación y Export
- [x] **T06**: Renderizar vistas 3/4 y frontal, revisar contra la referencia y ajustar proporciones/colores (4 iteraciones v1→v4, aprobado por revisión visual).
- [x] **T07**: Exportar los `.glb` a `game/assets/models/...` y verificar bbox, tris, origen en la base y tamaño de archivo (5 activos glTF 2.0 con raíz única y 0 aristas non-manifold).
- [x] **T08**: Actualizar `docs/contexto_proyecto.md` con la Matriz Canónica de assets, rutas y convenciones del pipeline.
