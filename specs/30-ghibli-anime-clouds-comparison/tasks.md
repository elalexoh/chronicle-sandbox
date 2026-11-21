# Tareas: Comparativa de Nubes Studio Ghibli / Anime (Opción A vs Opción B)

- **Spec**: `specs/30-ghibli-anime-clouds-comparison/spec.md`
- **Plan**: `specs/30-ghibli-anime-clouds-comparison/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

---

## Fase 1: Opción A - Shader de Cielo Anime 2D
- [x] **T01**: Crear shader `game/src/shaders/sky/anime_sky_2d.gdshader` y adaptador `game/src/adapters/anime_sky_2d_adapter.gd` con gradiente limpio, corte cel-shaded de nubes por `NoiseTexture2D` y presets Día / Atardecer.
- [x] **T02**: Crear escena sandbox `game/src/scenes/sandbox_anime_sky_2d.tscn` y `sandbox_anime_sky_2d.gd` integrando el cielo 2D sobre el nivel de bosque real (`forest_level`) con cámara orbital 360° y HUD responsive.

## Fase 2: Opción B - Cúmulos 3D de Mallas Cel-Shaded
- [x] **T03**: Crear shader spatial 3D `game/src/shaders/clouds/ghibli_cloud_mesh.gdshader` con normales radiales unificadas, deformación por ruido y sombreado cel-shaded de 3 tonos con rim light.
- [x] **T04**: Crear componente generador `game/src/adapters/ghibli_cloud_mesh.gd` que agrupa esferas en racimos orgánicos de cúmulos y sincroniza la iluminación con los presets.
- [x] **T05**: Crear escena sandbox `game/src/scenes/sandbox_ghibli_clouds_3d.tscn` y `sandbox_ghibli_clouds_3d.gd` con cúmulos 3D colocados en el cielo sobre el bosque real, cámara 360° y HUD.

## Fase 3: Integración, Pruebas y Capturas
- [x] **T06**: Actualizar `game/src/scenes/boot_selector.gd` para incluir los accesos directos a ambas escenas sandbox y navegación con teclado/gamepad.
- [x] **T07**: Crear y ejecutar pruebas unitarias en `game/tests/unit/test_ghibli_clouds_comparison.gd` y validar con `.\test.cmd`.
- [x] **T08**: Crear y ejecutar `game/src/scenes/capture_clouds_comparison.gd` para generar las 4 capturas comparativas (Noon y Sunset para ambas opciones) y actualizar `docs/contexto_proyecto.md`.
