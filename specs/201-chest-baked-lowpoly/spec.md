# Especificación: Experimentación Baked Low-Poly en Cofre (`chest_ffcc.blend`)

- **ID**: `201-chest-baked-lowpoly`
- **Estado**: Aprobado
- **Fecha**: 2026-12-09

## 1. Objetivo y Resumen
Experimentar exclusivamente dentro de Blender (`blender/chest_ffcc.blend`) con la estética **Baked Low-Poly** (Flat Shading + iluminación/AO horneada con gradientes suaves en textura) generando múltiples duplicados del cofre lado a lado con distintos setups para evaluación visual directa del usuario.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Preservación del Original)**: El cofre original (`ChestBase`, `ChestLid`, `SilverCoins`) en `(0, 0, 0)` debe permanecer intacto como referencia.
- **RN-02 (Duplicados Comparativos)**: Se crearán 5 variantes duplicadas alineadas en el eje `+X` (`1.6m` de separación), cada una con un objeto de texto identificador frente a ella y su propia colección/nomenclatura clara.
- **RN-03 (Tapa Entreabierta y Flat Shading)**: Todos los duplicados tendrán `Flat Shading` en todas sus caras y la tapa (`ChestLid`) ligeramente entreabierta (~25°–30°) antes de hornear, para evitar manchas de oclusión cerradas y mostrar el interior/monedas.
- **RN-04 (Setups a Comparar)**:
  - `V1_64px_Nearest_Combined`: Textura `64x64`, filtrado `Closest`, bake `COMBINED` (albedo + luz cenital suave + AO + gradiente vertical), shader `Emission`/Unlit.
  - `V2_128px_Nearest_Combined`: Textura `128x128`, filtrado `Closest`, bake `COMBINED`, shader `Emission`/Unlit.
  - `V3_128px_Linear_Combined`: Textura `128x128`, filtrado `Linear`, bake `COMBINED`, shader `Emission`/Unlit.
  - `V4_256px_Linear_Combined`: Textura `256x256`, filtrado `Linear`, bake `COMBINED`, shader `Emission`/Unlit.
  - `V5_128px_AO_Gradient_Lit`: Textura `128x128`, filtrado `Closest`, bake `AO` + albedo con gradiente suave, conectado a `Principled BSDF` (recibe luz en tiempo real).
- **RN-05 (Cobertura UV Completa)**: Las mallas sin UV (como `SilverCoins`) recibirán un UV unwrap limpio para participar en el horneado sin artefactos.
- **RN-06 (Auto-contenido)**: Las texturas horneadas se empaquetarán en `blender/chest_ffcc.blend` y el archivo se guardará listo para inspección manual en Blender.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Comparación lado a lado en Blender
- **Dado** el archivo `blender/chest_ffcc.blend` abierto en Blender
- **Cuando** se inspecciona la escena en modo Material Preview o Rendered
- **Entonces** el cofre original permanece intacto en `X = 0` y existen 5 duplicados etiquetados (`V1` a `V5`) con tapa entreabierta, Flat Shading y sus respectivas texturas horneadas empaquetadas.

## 4. Casos Borde y Manejo de Errores
- Si `SilverCoins` carece de capa UV, generar `UVMap` mediante Smart UV Project antes del bake.
- Verificar la dirección de apertura de `ChestLid` para asegurar que gira hacia atrás/arriba y no atraviesa `ChestBase`.
- Asegurar un rig de iluminación temporal suave (World + Sun/Area suave) para el bake de Cycles y restaurar/limpiar luces temporales si interfieren con el viewport.

## 5. Fuera de Alcance (Out of Scope)
- Exportación a `.glb` / `.fbx`.
- Integración en Godot (`poc_dungeon` o escenas de juego).
- Pruebas en GDScript/GUT (no hay cambios en `game/`).
