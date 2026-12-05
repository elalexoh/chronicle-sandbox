# Plan 169: Cluster de Complementos de Prado en Blender

## 1. Estrategia de Modelado Procedural vía Blender MCP (`execute_blender_code`)
1. Limpiar/preparar escena en Blender con iluminación suave de estudio/día e inicializar colección `Terrain_Meadow_Props`.
2. Construir materiales compartidos en paleta atenuada mate (`Roughness = 1.0`, `Specular IOR Level = 0.0` / `Principled BSDF` mate sin brillo plástico) para follaje verde oscuro/medio/claro, flores (amarilla, crema, rosada), moras, sombreros de hongo rojo y ocre, tallos, piedra gris cálida, musgo, lechuga y manzana.
3. Modelar cada prop con `bmesh` (icospheres facetadas / conos / cilindros estilizados Low-Poly), asignando materiales por cara, uniendo piezas de cada prop en un único `Mesh` con origen en `(x_slot, 0, 0)` y base exacta en `Z = 0.0`.
4. Verificar visualmente desde ángulo isométrico/frontal usando `look` / `get_viewport_screenshot`, ajustar proporciones si hace falta y guardar en `e:\www\Deeply\clone-ffcc\blender\terrain_meadow_props_cluster.blend`.
