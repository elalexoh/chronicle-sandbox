# Tareas: Variación de Shader VFX — Ráfaga de Fuego con Desvanecimiento Breve

- **Spec**: `specs/154-vfx-fire-burst-shader-variant/spec.md`
- **Plan**: `specs/154-vfx-fire-burst-shader-variant/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Preparación y Rama Gitflow
- [x] **T01**: Crear la rama `feature/154-vfx-fire-burst-shader-variant` desde `development` preservando los cambios locales del showroom.

## Fase 2: Shaders, Material y Escena
- [x] **T02**: Crear `game/src/scenes/showroom/s_fire_burst.tres` (`VisualShader`) con panning rápido, `AutoLoop` / `BurstProgress`, erosión por `dissapear_texture` y borde brillante.
- [x] **T03**: Crear `game/src/scenes/showroom/m_fire_burst.tres` (`ShaderMaterial`) con `T_Noise_HU85k.png`, `T_VFX_exp_dissapear.png` y gradientes HDR.
- [x] **T04**: Añadir `SmCylinderFireBurst` en `game/src/scenes/showroom/animation_showroom_level.tscn` usando `sm_cylinder.obj` y `m_fire_burst.tres`.

## Fase 3: Pruebas Unitarias, Documentación y Cierre
- [x] **T05**: Crear `game/tests/unit/test_vfx_fire_burst_shader.gd` y ejecutar `.\test.cmd` en verde.
- [x] **T06**: Actualizar `docs/contexto_proyecto.md`, marcar `spec.md` como `Completado` y cerrar la rama con `.\gitflow.cmd feature finish 154-vfx-fire-burst-shader-variant`.
