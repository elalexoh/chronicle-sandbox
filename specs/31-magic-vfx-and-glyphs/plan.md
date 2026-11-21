# Plan Técnico: Sistema de Efectos Visuales y Glifos Rúnicos de Magia (VFX)

- **Spec Asociada**: `specs/31-magic-vfx-and-glyphs/spec.md`
- **Fecha**: 2026-11-13

## 1. Arquitectura y Diseño de Solución

La arquitectura sigue el principio de separación estricta:
1. **Core de Magia (`MagicCasterCore`)**: Mantiene su estado determinista puro en `RefCounted` (60 Hz, FX32, estados `IDLE`, `CASTING`, `LOCKED`, eventos `on_ring_locked`, `on_spell_cast`). No sufre alteraciones en su lógica matemática.
2. **Componente Reutilizable `RetroVFXSprite3D`**:
   - Subclase o helper sobre `Sprite3D` que maneja secuencias de frames (flipbooks) con modo desacoplado para tests headless (si no hay texturas cargadas o entorno gráfico, avanza de manera segura sin crashear).
   - Configurado con `axis = Vector3.AXIS_Y` para colocarse plano sobre el suelo como una calcomanía rúnica horizontal.
   - Propiedades: `texture_filter = TEXTURE_FILTER_NEAREST`, `shading_mode = SHADING_MODE_UNSHADED`, `double_sided = true`.
   - Modos de reproducción: `LOOP` (para auras y anillos activos/bloqueados) y `ONESHOT` (para explosiones que se autodestruyen con `queue_free()` al terminar).
3. **Adaptador Visual (`GodotMagicVisualAdapter`)**:
   - Se actualiza `_build_visual_nodes()` para reemplazar las mallas de alambre (`TorusMesh` / `CylinderMesh`) por:
     - `_player_aura_glyph`: Instancia de `RetroVFXSprite3D` anclada a la posición de los pies del jugador, visible solo cuando `MagicCasterCore.is_casting()`.
     - `_active_ring_root`: Instancia de `RetroVFXSprite3D` en el suelo con escala `1.0x` (`Effect_EldenRing`).
     - `_locked_ring_views`: Instancias de `RetroVFXSprite3D` en el suelo con escala `1.25x` (`Effect_EldenRing`).
     - `_spell_bursts`: Genera un `RetroVFXSprite3D` en `ONESHOT` (`Effect_Explosion2`) en la posición de impacto al invocarse `on_spell_cast()`.
4. **Organización de Assets en `game/assets/vfx/`**:
   - Se copian las secuencias necesarias a `game/assets/vfx/` para ser consumidas de forma canónica mediante rutas `res://assets/vfx/...`.

---

## 2. Archivos a Crear / Modificar

| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/adapters/vfx/retro_vfx_sprite_3d.gd` | Crear | Componente 3D para animación secuencial de spritesheets/frames en quads horizontales o billboards con soporte headless. |
| `game/src/adapters/godot_magic_visual_adapter.gd` | Modificar | Integrar el aura en los pies del jugador, el glifo activo en el suelo, los anillos fijados a 1.25x y las detonaciones `Effect_Explosion2`. |
| `game/assets/vfx/` (subcarpetas de frames) | Crear | Copia de secuencias requeridas desde `assets/VFX/` hacia el árbol de recursos de Godot. |
| `game/tests/unit/test_magic_visual_adapter.gd` | Modificar | Pruebas unitarias que verifiquen el ciclo de vida del aura, tamaños 1.0x vs 1.25x y generación de explosiones sin fugas de memoria. |

---

## 3. Contratos, Modelos e Interfaces

### `RetroVFXSprite3D` API:
```gdscript
class_name RetroVFXSprite3D
extends Sprite3D

enum PlayMode { LOOP, ONESHOT }

var play_mode: PlayMode = PlayMode.LOOP
var fps: float = 30.0
var frame_textures: Array[Texture2D] = []
var current_frame_idx: int = 0
var is_playing: bool = true

func setup_frames(textures: Array[Texture2D], target_fps: float = 30.0, mode: PlayMode = PlayMode.LOOP) -> void: ...
func advance(delta: float) -> void: ...
```

---

## 4. Estrategia de Pruebas y Mocks (Obligatorio)

1. **Aislamiento Headless (`.\test.cmd`)**:
   - `RetroVFXSprite3D` debe operar correctamente incluso cuando `frame_textures` esté vacío o con texturas dummy en el runner de consola de Godot sin contexto de GPU.
2. **Pruebas Unitarias (`test_magic_visual_adapter.gd`)**:
   - Verificar que el aura del jugador se vuelve visible al canalizar (`is_casting = true`) y se oculta al soltar.
   - Verificar que los anillos fijados (`locked_rings`) tienen escala `Vector3(1.25, 1.25, 1.25)`.
   - Verificar que el anillo activo tiene escala `Vector3(1.0, 1.0, 1.0)`.
   - Verificar que `on_spell_cast()` genera la animación de explosión y que expira limpiamente sin fugas de memoria.
3. **Verificación Visual**:
   - Verificación en `test_arena` o sandbox interactivo con teclado/gamepad.

---

## 5. Riesgos y Consideraciones Técnicas
- **Consumo de Memoria de Texturas**: Importar 60 frames individuales por secuencia. Cada PNG tiene apenas 5-15 KB, sumando menos de 1.5 MB en total para los tres efectos, lo cual es óptimo y ligero para la VRAM.
- **Z-Fighting**: Offset en Y de `+0.04m` para anillos fijados, `+0.05m` para anillo activo y `+0.06m` para aura del jugador, garantizando que no se solapen con parpadeo.
