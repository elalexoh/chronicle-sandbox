# Tareas: Importación de Modelo Cilindro VFX y LeLu's Noise Pack

- **Spec**: `specs/153-import-vfx-cylinder-and-noise-pack/spec.md`
- **Plan**: `specs/153-import-vfx-cylinder-and-noise-pack/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Preparación y Rama Gitflow
- [x] **T01**: Iniciar la rama `feature/153-import-vfx-cylinder-and-noise-pack` desde `development` con `.\gitflow.cmd feature start 153-import-vfx-cylinder-and-noise-pack`.

## Fase 2: Importación de Assets
- [x] **T02**: Crear `game/assets/models/vfx/` y copiar `D:\Frederick\Documentos Respaldo\Blender Projects\sm_cylinder.obj` a `game/assets/models/vfx/sm_cylinder.obj`.
- [x] **T03**: Crear `game/assets/textures/noise/lelu_noise_pack/` y copiar las 49 texturas (`.png`, `.jpg`) desde `D:\Frederick\Documentos Respaldo\Blender Projects\Godot Resources\LeLu's Noise Pack` excluyendo `.txt`.

## Fase 3: Pruebas Unitarias, Documentación y Cierre
- [x] **T04**: Crear `game/tests/unit/test_vfx_cylinder_and_noise_pack_assets.gd` validando existencia, conteo (49 texturas + 1 `.obj`), ausencia de `.txt` y tamaño > 0.
- [x] **T05**: Ejecutar `.\test.cmd` y verificar que toda la suite pase en verde.
- [x] **T06**: Actualizar `docs/contexto_proyecto.md` (Matriz Canónica) y cerrar la rama con `.\gitflow.cmd feature finish 153-import-vfx-cylinder-and-noise-pack` tras commit.
