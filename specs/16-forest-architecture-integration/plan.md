# Plan Técnico: Integración Arquitectural del Nivel Bosque

- **Spec Asociada**: `specs/16-forest-architecture-integration/spec.md`
- **Fecha**: 2026-11-12

## 1. Arquitectura y Diseño de Solución

Actualmente, el proyecto mantiene los recursos de vegetación y la escena de demostración visual en la carpeta provisional `game/vegetation_reference/`. Para cumplir con las directrices de arquitectura limpia del proyecto:

1. **Estructura Canónica de Recursos**:
   - `game/assets/models/forest/`: Almacenará mallas y escenas 3D (`tree.glb`, `tree3.glb`, `rock2.glb`, `flower.res`, `grass_plane_mesh.res`, `grassTall_plane_mesh.res`).
   - `game/assets/textures/forest/`: Almacenará las texturas de vegetación (`leaf_alpha.png`, `leaf_particle.png`, `rock_color.png`, `tree_bark.png`).
   - `game/assets/materials/forest/`: Almacenará los materiales de los recursos (`flower.tres`, `grass.tres`, `grassTall.tres`, `leaves_mat.tres`).
   - `game/src/shaders/forest/`: Almacenará los shaders visuales del bosque (`ground_shader.gdshader`, `tree_leaves.gdshader`, `trunk_shader.gdshader`, `edge_detection_shader.glsl`) y el compositor `edge_detection_compositor.gd`.
   - `game/levels/forest/`: Almacenará la escena del nivel `forest_level.tscn` y su script `forest_level.gd`.

2. **Resolución Retro (Pixel Art 3D) en Bosque y Tutorial**:
   - En `forest_level.tscn`, el `SubViewportContainer` tendrá configurado `stretch = true` y `stretch_shrink = 2` como valor por defecto (índice 1 en `[1, 2, 3, 4, 6, 8]`).
   - En `main.tscn` (Tutorial), se estructurará o adaptará para contar con un `SubViewportContainer` idéntico con `stretch_shrink = 1` por defecto (índice 0 en `[1, 2, 3, 4, 6, 8]`), manteniendo su nitidez actual pero permitiendo al usuario cambiar a 2x, 3x, 4x, etc.
   - Ambos niveles contarán con la lógica de control compartida de resolución: teclas `1`-`6`, `+`/`-`, toggle de HUD con `[TAB]` y retorno al menú con `[ESCAPE]`.
   - En `project.godot`: actualizar `wind_noise` de `res://vegetation_reference/Assets/Textures/noise.tres` a `res://assets/textures/forest/noise.tres`.

3. **Desacoplamiento y Control de Personaje**:
   - `forest_level.tscn` contiene `GodotPlayerController` en su árbol (`SubViewport/World/Player`), permitiendo que el jugador controle al personaje Clavat Knight con todas las mecánicas desarrolladas en el Core (`PlayerControllerCore`, `MeleeCombatCore`, `FollowCameraCore`).

4. **Transición y Selector de Arranque**:
   - `boot_selector.tscn` continuará siendo la escena de arranque (`run/main_scene`).
   - El botón 2 cargará `res://levels/forest/forest_level.tscn`.
   - En `main.gd` también se agregará soporte para regresar a `boot_selector.tscn` con `[ESCAPE]`.

---

## 2. Archivos a Crear / Modificar / Mover

| Archivo / Destino | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/assets/models/forest/*` | Copiar/Mover | Mallas 3D y modelos GLB del bosque |
| `game/assets/textures/forest/*` | Copiar/Mover | Texturas de hojas, cortezas y rocas |
| `game/assets/materials/forest/*` | Copiar/Actualizar | Materiales `.tres` con referencias corregidas |
| `game/src/shaders/forest/*` | Copiar/Actualizar | Shaders y script de compositor de bordes con rutas canónicas |
| `game/levels/forest/forest_level.tscn` | Crear | Escena canónica del bosque con `stretch_shrink = 2` |
| `game/levels/forest/forest_level.gd` | Crear | Controlador del bosque con escala por defecto 2, toggle HUD y retorno a menú |
| `game/src/scenes/boot_selector.gd` | Modificar | Apuntar la opción 2 a `res://levels/forest/forest_level.tscn` |
| `game/src/scenes/main.gd` | Modificar | Permitir salir al selector de arranque con `KEY_ESCAPE` |
| `game/tests/unit/test_forest_level.gd` | Crear / Reemplazar | Suite de pruebas para `forest_level.tscn` |
| `game/tests/run_tests.gd` | Modificar | Ejecutar `test_forest_level.gd` |
| `game/vegetation_reference/` | Eliminar | Carpeta provisional eliminada tras la migración |

---

## 3. Contratos y Configuración

### Escala en `forest_level.gd`:
```gdscript
var current_scale_index: int = 1 # Índice para 2x en _pixel_scales = [1, 2, 3, 4, 6, 8]
```

### Rutas actualizadas en materiales (`.tres`):
- `grass.tres`: shader -> `res://src/shaders/forest/ground_shader.gdshader`
- `grassTall.tres`: shader -> `res://src/shaders/forest/ground_shader.gdshader`
- `flower.tres`: shader -> `res://src/shaders/forest/ground_shader.gdshader`
- `leaves_mat.tres`: shader -> `res://src/shaders/forest/tree_leaves.gdshader`, alpha -> `res://assets/textures/forest/leaf_alpha.png`

---

## 4. Estrategia de Pruebas y Mocks (Obligatorio)

- **Pruebas de Integración y de Escena (`test_forest_level.gd`)**:
  - `test_forest_level_instantiates_cleanly()`: Carga `res://levels/forest/forest_level.tscn`, verifica que no sea nulo.
  - `test_forest_level_default_pixel_scale_is_two()`: Verifica que el `SubViewportContainer.stretch_shrink == 2`.
  - `test_forest_level_contains_player_and_camera()`: Verifica la presencia y configuración correcta de `GodotPlayerController` y `Camera3D`.
  - `test_forest_level_has_no_legacy_references()`: Inspecciona el archivo de la escena asegurando que no contenga cadenas con `vegetation_reference`.
- **Ejecución Total**:
  - `.\test.cmd`: La suite completa debe ejecutar y pasar todos los tests (antiguos + nuevos).

---

## 5. Riesgos y Consideraciones Técnicas
- **Consistencia de UID en Godot**: Al mover archivos `.tres`, `.gdshader` y `.glb`, deben actualizarse sus dependencias internas para que Godot los cargue sin errores de dependencias cíclicas ni recursos perdidos.
- **Rendimiento con 10,000 MultiMeshes**: La escena utiliza `MultiMeshInstance3D` lo cual es ultra-eficiente en GPU. El `stretch_shrink = 2` alivia la carga de rasterización, manteniendo 60 FPS estables.
