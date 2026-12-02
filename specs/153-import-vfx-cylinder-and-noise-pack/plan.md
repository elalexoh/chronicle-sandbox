# Plan Técnico: Importación de Modelo Cilindro VFX y LeLu's Noise Pack

- **Spec Asociada**: `specs/153-import-vfx-cylinder-and-noise-pack/spec.md`
- **Fecha**: 2026-12-02

## 1. Arquitectura y Diseño de Solución
La tarea es puramente de incorporación de recursos estáticos (`.obj` y texturas `.png`/`.jpg`) dentro de `game/assets/` sin acoplar lógica nueva en `game/src/core/` ni adaptadores en `game/src/adapters/`.

1. **Rama Gitflow**: Crear `feature/153-import-vfx-cylinder-and-noise-pack` desde `development` mediante `.\gitflow.cmd feature start 153-import-vfx-cylinder-and-noise-pack`.
2. **Copia de Assets**:
   - Copiar `sm_cylinder.obj` hacia `game/assets/models/vfx/sm_cylinder.obj`.
   - Copiar recursivamente solo archivos `{*.png, *.tga, *.exr, *.jpg}` desde `D:\Frederick\Documentos Respaldo\Blender Projects\Godot Resources\LeLu's Noise Pack` hacia `game/assets/textures/noise/lelu_noise_pack/`.
3. **Verificación Automatizada**:
   - Añadir un test unitario en `game/tests/unit/test_vfx_cylinder_and_noise_pack_assets.gd` siguiendo el patrón de `GutTestLite` usado en la suite.
   - Actualizar `docs/contexto_proyecto.md` registrando los nuevos recursos en la Matriz Canónica (sección 4.2).

## 2. Archivos a Crear / Modificar
| Archivo | Acción (Crear/Modificar) | Responsabilidad |
| :--- | :--- | :--- |
| `game/assets/models/vfx/sm_cylinder.obj` | Crear (copia) | Malla cilíndrica base para VFX/shaders |
| `game/assets/textures/noise/lelu_noise_pack/*.png`, `*.jpg` | Crear (copia) | 49 texturas de ruido del pack de LeLu |
| `game/tests/unit/test_vfx_cylinder_and_noise_pack_assets.gd` | Crear | Validar existencia, extensión y tamaño > 0 en `res://assets/...` |
| `docs/contexto_proyecto.md` | Modificar | Documentar los assets VFX/Noise en la Matriz Canónica |

## 3. Contratos, Modelos e Interfaces
No aplica creación de puertos o clases `RefCounted` nuevas, ya que no hay lógica de negocio ni simulación; solo verificación de recursos estáticos en disco (`res://assets/...`).

## 4. Estrategia de Pruebas y Mocks (Obligatorio)
- **Mocks / Fakes requeridos**: Se utiliza un doble/helper local o lectura directa mediante `DirAccess`/`FileAccess` sobre `res://` sin instanciar `SceneTree` ni depender de cachés `.godot/imported/`.
- **Casos de prueba unitarios**:
  1. `test_sm_cylinder_obj_exists_and_non_empty`: verifica que `res://assets/models/vfx/sm_cylinder.obj` existe y su longitud en bytes es > 0.
  2. `test_lelu_noise_pack_textures_imported_without_non_texture_files`: verifica que `res://assets/textures/noise/lelu_noise_pack/` contiene exactamente 49 archivos de textura (`.png` / `.jpg`), todos con tamaño > 0, y cero archivos `.txt`.
- **Verificación manual / integración**: El usuario abrirá el editor de Godot para que detecte los archivos y configurará manualmente los parámetros de importación y su shader.

## 5. Riesgos y Consideraciones Técnicas
- **Tamaño del commit / repo**: Son 49 texturas + 1 `.obj`; verificar con `git status` antes de cerrar la rama que no se incluyan archivos temporales ni `.txt` no deseados.
- **Compatibilidad Headless**: Al no exigir `.import` pre-generado, `.\test.cmd` seguirá corriendo limpio y rápido en modo headless.
