# Tareas: Experimentación Baked Low-Poly en Cofre (`chest_ffcc.blend`)

- **Spec**: `specs/201-chest-baked-lowpoly/spec.md`
- **Plan**: `specs/201-chest-baked-lowpoly/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Preparación e Inspección
- [x] **T01**: Cerrar Spec 200 en Gitflow y crear rama `feature/201-chest-baked-lowpoly`.
- [x] **T02**: Inspeccionar materiales actuales y eje de rotación de `ChestLid` en `blender/chest_ffcc.blend`.

## Fase 2: Implementación en Blender
- [x] **T03**: Crear los 5 duplicados (`V1`–`V5`) alineados en `+X`, con `Flat Shading`, `ChestLid` entreabierta y etiquetas de texto 3D.
- [x] **T04**: Preparar UVs sin solapamiento (incluyendo `SilverCoins`) y añadir gradiente vertical sutil en materiales fuente para el bake.
- [x] **T05**: Hornear con Cycles las 5 variantes (`64px Nearest`, `128px Nearest`, `128px Linear`, `256px Linear`, `128px AO+Lit`) y asignar sus shaders finales (`Emission`/Unlit vs `Principled`).

## Fase 3: Verificación y Cierre
- [x] **T06**: Verificar empaquetado de texturas, guardar `blender/chest_ffcc.blend` y actualizar estado de tareas.
