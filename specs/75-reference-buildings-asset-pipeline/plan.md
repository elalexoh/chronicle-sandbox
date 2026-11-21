# Plan Técnico: Pipeline de Assets de Construcciones y Árboles

- **Spec Asociada**: `specs/75-reference-buildings-asset-pipeline/spec.md`
- **Fecha**: 2026-11-16

## 1. Arquitectura y Diseño de Solución
La iteración se ejecuta directamente en la **sesión viva de Blender 5.2.2 LTS** mediante el MCP `mcp-for-blender`, usando `execute_blender_code` con la API `bpy`. El script es **idempotente y no destructivo**:

1. Crea (o recrea) la colección raíz `75_reference_buildings`.
2. Genera materiales planos compartidos desde una paleta central.
3. Construye cada activo en su propia subcolección con un Empty raíz en `(0,0,0)`.
4. Exporta cada raíz (y sus hijos) como `.glb` independiente.
5. Renderiza vistas de validación con Workbench y `view_transform = 'Standard'`.

## 2. Convenciones de Coordenadas y Nombres
- **Unidades**: métricas, `scale_length = 1.0`; 1 unidad = 1 metro.
- **Eje vertical**: Blender `+Z`. El exportador glTF convierte a `+Y` (Godot) automáticamente.
- **Fachada**: hacia `-Y`.
- **Origen**: centro de la base del activo en `(0,0,0)`.
- **Colecciones**:
  - `75_reference_buildings/bld_house_a`
  - `75_reference_buildings/comp_door_arched`
  - `75_reference_buildings/comp_window_rect`
  - `75_reference_buildings/olive_tree_a`
  - `75_reference_buildings/cypress_a`
- **Objetos**: prefijo del activo + parte (`bld_house_a_roof_front`, `comp_window_rect_glass`, etc.).

## 3. Geometría
### 3.1 Casa `house_a`
- Caja envolvente final: `8.76 × 7.83 × 6.77 m` (incluye aleros y escalones).
- Cimiento de piedra: `8.2 × 6.7 × 0.45 m`.
- Muros de estuco: `8.0 × 6.5 × 3.75 m` (de `z=0.45` a `z=4.20`).
- Tejado a dos aguas con cumbrera paralela a `X`, alero `0.38 m`, pendiente `34°`, altura de cumbrera `6.65 m`, espesor de faldón `0.16 m`.
- Hastiales triangulares de estuco en `x = ±4.0`.
- Puerta en arco centrada en la fachada `-Y`, con dos peldaños de piedra.
- Ventanas: 2 superiores en fachada, 1 inferior, 1 lateral izquierda y 2 traseras.
- Entramado: 4 postes de esquina, cinturón horizontal a `z=2.5` y placa superior bajo el alero.

### 3.2 Componentes
- `door_arched`: panel `0.9 × 1.6 m` + arco de medio punto `r=0.45 m`, marco de `0.14 m`, umbral y manilla a `1.05 m`. Caja total `1.14 × 0.32 × 2.11 m`. Pivote en base central.
- `window_rect`: `0.90 × 0.20 × 1.26 m`, vidrio, cruz de parteluces y alféizar de piedra. Pivote en centro.

### 3.3 Árboles
- `olive_tree_a`: tronco cónico de 8 lados + 3 icosaedros aplanados (subdivisión 1) como copa. Altura ~4.5 m.
- `cypress_a`: tronco fino + 2 icosaedros alargados apilados. Altura ~5.5 m.

## 4. Materiales
- Paleta mediterránea final: teja `#A8573B`, cumbrera `#8F4A32`, estuco `#E6DAC0`, piedra `#9A9082`, madera `#66422F`, madera clara `#8F6A45`, vidrio `#75817D`.
- Función `hex_to_linear()` para convertir sRGB → lineal y evitar colores lavados.
- Materiales con nodo Principled BSDF; `Base Color`, `Roughness`, `Metallic`; se asigna también `diffuse_color` para Workbench.
- Sin texturas; `use_backface_culling = False` (doble cara).

## 5. Export
- Formato: `GLB` (`export_format='GLB'`).
- Solo la jerarquía seleccionada (`use_selection=True`), transformaciones aplicadas (`export_apply=True`), `export_yup=True`.
- Rutas:
  - `game/assets/models/buildings/house_a/house_a.glb`
  - `game/assets/models/buildings/components/door_arched.glb`
  - `game/assets/models/buildings/components/window_rect.glb`
  - `game/assets/models/forest/olive_tree_a/olive_tree_a.glb`
  - `game/assets/models/forest/cypress_a/cypress_a.glb`
- Si el operador rechaza algún argumento, se reintenta con el conjunto mínimo.

## 6. Validación
1. **Conteo de tris** por activo (objetivo: 300-800 en blockout; ≤ 1.500 final).
2. **Caja envolvente** en metros y origen en la base.
3. **Renders**: 3/4 y alzado frontal a `C:/Users/alexa/AppData/Local/Temp/opencode/renders/`.
4. **Revisión visual** comparando contra la referencia (modelo de visión).
5. **Verificación de archivos** `.glb` exportados (existencia y tamaño).
6. **Import headless en Godot** (opcional, siguiente iteración) para comprobar escala/orientación.

## 7. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `specs/75-reference-buildings-asset-pipeline/spec.md` | Crear | Requerimientos, paleta y criterios de aceptación. |
| `specs/75-reference-buildings-asset-pipeline/plan.md` | Crear | Diseño técnico y convenciones. |
| `specs/75-reference-buildings-asset-pipeline/tasks.md` | Crear | Tareas atómicas y estado. |
| `game/assets/models/buildings/house_a/house_a.glb` | Crear | Asset de la casa. |
| `game/assets/models/buildings/components/door_arched.glb` | Crear | Componente puerta. |
| `game/assets/models/buildings/components/window_rect.glb` | Crear | Componente ventana. |
| `game/assets/models/forest/olive_tree_a/olive_tree_a.glb` | Crear | Olivo low-poly. |
| `game/assets/models/forest/cypress_a/cypress_a.glb` | Crear | Ciprés low-poly. |
| `docs/contexto_proyecto.md` | Modificar | Registrar el pipeline y las rutas al cierre. |

## 8. Estrategia de Pruebas
- **Script `bpy` determinista**: mismos parámetros → misma geometría y nombres.
- **Comprobaciones automáticas en el script**: número de objetos, tris, bbox y tamaño de archivos exportados.
- **Revisión visual asistida** con modelo de visión sobre los renders.
- **Pruebas de importación** en Godot en la iteración de integración (no en esta).
