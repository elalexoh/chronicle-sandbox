# Plan Técnico: Oclusión 3D del Anillo de Apuntado e Interacción Sutil con el Pasto

## 1. Arquitectura y Componentes Afectados

```mermaid
flowchart TD
    MC[MagicCasterCore] -->|Posición y Elemento| GMVA[GodotMagicVisualAdapter]
    GMVA -->|no_depth_test = false| RVFX[RetroVFXSprite3D]
    RVFX -->|Profundidad estándar| ZBuffer[Godot 3D Depth Buffer]
    CP[ChronicleProp / Props 3D] -->|Oclusión natural en Z| ZBuffer
    GMVA -->|Anillos Activos y Fijados| FL[ForestLevel _sync_grass_flattening]
    FL -->|Posiciones y Colores Elementales| GBS[grass_billboard.gdshader]
    GBS -->|Desplazamiento sutil| Vertices[Vértices de Césped]
    GBS -->|Resplandor elemental| Fragment[Albedo / Emisión de Puntas]
```

## 2. Archivos a Modificar / Crear

1. **`game/src/shaders/forest/grass_billboard.gdshader`**:
   - Reemplazar uniformes escalares individuales por arrays de anillos mágicos:
     - `uniform vec4 u_magic_rings_pos[4]` (xyz = posición global, w = radio).
     - `uniform vec4 u_magic_rings_color[4]` (rgb = color elemental, a = intensidad de resplandor).
     - `uniform int u_magic_rings_count = 0`.
   - Ajustar el desplazamiento de vértices a un valor sutil:
     - Factor de inclinación suave: `VERTEX.y -= factor * 0.18; VERTEX.xz += push_dir * factor * 0.15;`.
   - En `fragment()`, teñir e iluminar las puntas del césped (`(1.0 - UV.y)`) según la proximidad a cada anillo y su color elemental.
2. **`game/src/adapters/godot_magic_visual_adapter.gd`**:
   - Cambiar el modo predeterminado a un modo que preserve el Z-Buffer (`DEPTH_AWARE` / `STANDARD`), asegurando que `set_overlay_mode(false)` sea el estado por defecto.
   - En `set_overlay_mode(false)`: `no_depth_test = false` y `render_priority = 0`.
   - Exponer métodos de consulta para obtener el array de anillos actuales (activo + fijados) con sus posiciones, radios y colores calculados.
3. **`game/levels/forest/forest_level.gd`**:
   - Actualizar `_sync_grass_flattening()` para recopilar el anillo activo (si existe) y los anillos fijados (*Ring Lock*).
   - Pasar los arrays de posiciones y colores a `_grass_mat` y `_grass_tall_mat`.
4. **`game/tests/unit/test_magic_grass_interaction.gd`**:
   - Pruebas unitarias para validar:
     - Oclusión activa: `no_depth_test` en `false` por defecto.
     - Extracción correcta de hasta 4 anillos (1 activo + 3 fijados) con sus colores y radios.
     - Sincronización de parámetros hacia el material de pasto.

## 3. Plan de Verificación
- Ejecutar `.\test.cmd` para asegurar cero regresiones en los 197+ tests existentes.
- Validar visualmente en editor / ejecución que el cristal oculta el anillo al pasar por detrás.
