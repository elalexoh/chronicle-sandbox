# Plan Técnico: Experimentación Baked Low-Poly en Cofre (`chest_ffcc.blend`)

- **Spec Asociada**: `specs/201-chest-baked-lowpoly/spec.md`
- **Fecha**: 2026-12-09

## 1. Arquitectura y Diseño de Solución
Se operará directamente sobre `blender/chest_ffcc.blend` mediante scripts Python ejecutados vía Blender MCP (`execute_blender_code`):
1. **Inspección de materiales y eje de bisagra**: Leer los nodos de `Mat_ChestWood`, `Mat_ChestMetal`, `Mat_ChestLock` y `Mat_SilverCoin` para conservar sus colores/gradientes base y verificar el signo de rotación en X de `ChestLid`.
2. **Preparación de geometría base para duplicados**:
   - Crear un template temporal (o duplicar desde el original 5 veces en `X = 1.6, 3.2, 4.8, 6.4, 8.0`).
   - Aplicar `shade_flat()` a todos los polígonos de cada duplicado.
   - Rotar `ChestLid` en X para dejarlo entreabierto (~25°).
   - Generar UV map en `SilverCoins` y asegurar un atlas UV combinado o sin solapamientos por objeto (`ChestBase`, `ChestLid`, `SilverCoins`) para que los 3 objetos puedan hornearse en una sola textura compartida por variante sin pisarse.
3. **Rig de iluminación para Bake (Cycles)**:
   - Configurar `CYCLES` (CPU o GPU disponible, denoiser activo, 32–64 samples para gradientes suaves sin ruido).
   - Añadir iluminación suave cenital/3-puntos + luz ambiental cálida (estilo diorama NDS) para que el bake `COMBINED` genere gradientes suaves por cara y oclusión ambiental natural en hendiduras, herrajes e interior entreabierto.
4. **Horneado por variante (`V1`..`V5`)**:
   - Crear imagen `chest_baked_<variant>` en la resolución objetivo (`64x64`, `128x128`, `256x256`).
   - Hornear `COMBINED` (para `V1`–`V4`) o `AO` + `DIFFUSE` color (para `V5`).
   - Asignar un material único por variante (`Mat_ChestBaked_<variant>`) con `ShaderNodeTexImage` configurado en `Closest` o `Linear` según corresponda, conectado a `Emission` (`V1`–`V4`) o `Principled BSDF` (`V5`).
   - Empaquetar todas las imágenes (`img.pack()`) y guardar `blender/chest_ffcc.blend`.

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `blender/chest_ffcc.blend` | Modificar | Añadir los 5 duplicados con tapa entreabierta, Flat Shading, etiquetas y texturas horneadas empaquetadas |
| `specs/201-chest-baked-lowpoly/*` | Crear | Documentación SDD (`spec.md`, `plan.md`, `tasks.md`) |

## 3. Estrategia de Pruebas y Verificación
- **Verificación en Blender**: Comprobar vía script que existen los 5 duplicados + el original, que todas las imágenes tienen tamaño > 0 y están empaquetadas (`packed_file is not None`), y que cada variante usa el filtro (`Closest`/`Linear`) y shader esperado.
- **Evaluación manual**: El usuario inspeccionará visualmente los 5 cofres directamente en Blender.
- **Suite Godot (`.\test.cmd`)**: Se ejecutará al cierre de la rama Gitflow (`.\gitflow.cmd feature finish 201-chest-baked-lowpoly`) para garantizar integridad del repositorio.
