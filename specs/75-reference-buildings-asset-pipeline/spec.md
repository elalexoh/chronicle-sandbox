# Especificación: Pipeline de Assets de Construcciones y Árboles (Referencia Medieval Mediterránea)

- **ID**: `75-reference-buildings-asset-pipeline`
- **Estado**: En progreso
- **Fecha**: 2026-11-16

## 1. Objetivo y Resumen
Construir por separado los edificios y árboles de una referencia de poblado **medieval mediterráneo**, con estética **NDS low-poly** y escala **1 unidad = 1 metro**, para incorporarlos a los niveles del proyecto.

La primera iteración entrega:
1. La casa principal (`house_a`), basada en el edificio centro-izquierda de la referencia.
2. Dos componentes reutilizables exportables por separado: `door_arched` (puerta en arco) y `window_rect` (ventana rectangular).
3. Dos árboles low-poly: `olive_tree_a` (olivo) y `cypress_a` (ciprés).

El resto de edificios y la modularización completa (tejados, vigas, barandillas, etc.) se abordarán en iteraciones posteriores.

## 2. Contexto y Alcance
- **Referencia**: boceto en escala de grises de un poblado con 6 edificios y 4 masas vegetales. Las nubes del cielo se ignoran.
- **Estilo**: pueblo medieval mediterráneo — teja terracota, estuco claro, piedra caliza, madera oscura, olivos y cipreses.
- **Estética**: low-poly NDS, caras planas y colores planos; sin texturas en esta iteración.
- **Escala**: 1 unidad Blender/Godot = 1 metro.
- **Herramienta**: Blender 5.2.2 LTS vía MCP (`mcp-for-blender`), código `bpy` ejecutado en la sesión viva del usuario.

### En alcance (iteración 1)
- `house_a`: 2 plantas + desván, tejado a dos aguas, puerta en arco, ventanas, cimientos de piedra, escalones y entramado de madera.
- Componentes `door_arched` y `window_rect` con pivote de anclaje, exportados aparte.
- `olive_tree_a` y `cypress_a`.
- Export `.glb` a `game/assets/models/...`.
- Renders de validación (3/4 y alzado frontal).

### Fuera de alcance
- Edificios 1, 3, 4, 5 y 6 (iteraciones siguientes).
- Interiores, colisiones, LODs y texturas pintadas.
- Integración en escenas/niveles (se hará tras validar los assets).

## 3. Reglas de Negocio / Requerimientos
- **RN-01 (Un activo por edificio)**: cada edificio vive en su propia colección de Blender y se exporta como un `.glb` independiente, con un Empty raíz en el centro de la base (`0, 0, 0`).
- **RN-02 (Presupuesto de polígonos)**: blockout de 300-800 tris por edificio; asset final ≤ 1.500 tris. Árboles ≤ 400 tris.
- **RN-03 (Paleta mediterránea)**: usar la paleta de la sección 4, con variaciones de teja y estuco para evitar planos monótonos.
- **RN-04 (Materiales planos)**: Principled BSDF con `roughness ≥ 0.9`, `metallic = 0`, sombreado plano (flat shading) y doble cara; sin texturas en esta iteración.
- **RN-05 (Componentes reutilizables)**: puerta con pivote en la base central y ventana con pivote en el centro; se exportan aparte y se reutilizan en la casa.
- **RN-06 (Escala y orientación)**: 1u = 1m; fachada principal hacia `-Y`; suelo en `Z = 0`.
- **RN-07 (No destructivo)**: el script solo crea/elimina su colección `75_reference_buildings`; no toca otros objetos de la escena del usuario.
- **RN-08 (Validación visual)**: render 3/4 y alzado frontal, revisados contra la referencia antes de exportar.
- **RN-09 (Trazabilidad)**: rutas, nombres y convenciones documentados en `docs/contexto_proyecto.md` al cierre de la iteración.

## 4. Paleta Mediterránea
| Elemento | HEX base | HEX sombra/variante |
| :--- | :--- | :--- |
| Teja terracota | `#A8573B` | `#8A4630` / `#BC6C4C` |
| Cumbrera de teja | `#8F4A32` | — |
| Estuco / cal | `#E6DAC0` | `#CFC1A4` |
| Piedra caliza | `#9A9082` | `#7B7367` |
| Madera oscura | `#66422F` | — |
| Madera clara | `#8F6A45` | — |
| Hierro forjado | `#3E3A36` | — |
| Vidrio | `#75817D` | — |
| Olivo | `#7D8B5A` | `#5F6B44` |
| Ciprés | `#4F6247` | `#3C4C37` |
| Tronco | `#5A4632` | — |

## 5. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Construcción aislada de la casa
- **Dado** el script de construcción de `house_a`
- **Cuando** se ejecuta en Blender
- **Entonces** existe una colección `75_reference_buildings/bld_house_a` con un Empty raíz en `(0,0,0)`
- **Y** la caja envolvente mide aproximadamente `8.76 × 7.83 × 6.77 m` (incluye aleros y escalones)
- **Y** la fachada principal (puerta) mira hacia `-Y`.

### Escenario 2: Componentes reutilizables
- **Dado** los componentes `door_arched` y `window_rect`
- **Cuando** se exportan
- **Entonces** cada uno tiene su propio Empty raíz en su punto de anclaje
- **Y** la puerta mide `0.9 × 2.0 m` (más arco) y la ventana `0.9 × 1.3 m`.

### Escenario 3: Export Godot
- **Dado** los assets validados
- **Cuando** se exportan a `.glb`
- **Entonces** existen en `game/assets/models/buildings/house_a/house_a.glb`, `game/assets/models/buildings/components/door_arched.glb`, `game/assets/models/buildings/components/window_rect.glb` y `game/assets/models/forest/olive_tree_a/olive_tree_a.glb`
- **Y** conservan escala `1u = 1m` y origen en la base.

### Escenario 4: No regresión de la escena del usuario
- **Dado** una escena de Blender con otros objetos
- **Cuando** se ejecuta el script
- **Entonces** el cubo u otros objetos ajenos no se borran ni se modifican permanentemente.

## 6. Riesgos y Mitigaciones
- **Referencia en escala de grises**: los colores son inferidos del estilo mediterráneo; se validarán con el usuario.
- **Partes ocultas**: traseras y laterales se completan por simetría/coherencia; se documentan como invención.
- **Escala estimada**: puerta de 2.0 m y personaje de 1.2 m como referencias; se ajusta tras el primer render.
- **API de Blender 5.2**: el script usa detección de tipos/identificadores y `try/except` para evitar nombres localizados o enums obsoletos.
