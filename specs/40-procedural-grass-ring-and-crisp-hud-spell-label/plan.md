# Plan Técnico: Anillo Procedural en Shader de Pasto y Texto de Hechizo Nítido en Pantalla

## 1. Arquitectura y Componentes Afectados

```mermaid
flowchart TD
    MC[MagicCasterCore] -->|Posiciones y Elementos| GMVA[GodotMagicVisualAdapter]
    GMVA -->|Oculta Sprites 3D| RVFX[RetroVFXSprite3D Ring Oculto]
    GMVA -->|Cálculo de Anillos| SH_SYNC[Sincronización a Shaders]
    SH_SYNC --> GBS[grass_billboard.gdshader]
    SH_SYNC --> GDS[ground_shader.gdshader]
    GBS -->|Perímetro Brillante + Albedo Intenso| GrassMesh[Malla de Pasto]
    GDS -->|Perímetro y Tinte de Base| GroundMesh[Malla de Terreno]
    GMVA -->|Proyección 3D a 2D via Camera3D| HUD2D[CanvasLayer / Label 2D Nítido]
    HUD2D -->|Resolución Nativa 1080p/4K Sin Pixelar| Screen[Pantalla del Jugador]
```

## 2. Detalle de Implementación por Módulo

1. **`game/src/adapters/godot_magic_visual_adapter.gd`**:
   - **Retirar dibujo de sprite en el suelo**: Ocultar `_active_ring_vfx` y `_locked_ring_views[i].vfx` (`visible = false`).
   - **Capa 2D para Texto de Hechizos (`CanvasLayer`)**:
     - Crear un `CanvasLayer` interno (Layer 90) con nodos `Label` 2D (con tipografía nativa, `outline_size = 6`, `outline_color = Color.BLACK`, sombras y texto de tamaño constante).
     - En `sync_visuals(delta)`:
       - Obtener la cámara activa mediante `_world_root.get_viewport().get_camera_3d()` o referencia inyectada.
       - Si la cámara es válida y el anillo está activo:
         `var s_pos := cam.unproject_position(active_ring_pos + Vector3(0.0, 1.8, 0.0))`
         Posicionar el label 2D centrado en `s_pos`, formatear `"TARGET RING: %s (Stack %dx)"` y aplicar color elemental.
       - Repetir para anillos fijados en el suelo.
       - Ocultar los `Label3D` antiguos del `SubViewport` para evitar duplicidad.
2. **`game/src/shaders/forest/grass_billboard.gdshader`**:
   - En `fragment()`:
     - Detectar distancia al radio: `float ring_edge_dist = abs(r_dist - r_rad);`
     - Perímetro brillante: `float ring_edge = smoothstep(0.25, 0.0, ring_edge_dist);`
     - Interior con cambio de color intenso: `float inner_mask = smoothstep(r_rad, r_rad - 0.45, r_dist);`
     - `ring_glow_accum` suma el perímetro a alta intensidad ($1.8\times$) y el interior a intensidad viva ($0.85\times$).
     - `ALBEDO` mezcla hasta un $95\%$ con el color elemental del hechizo.
     - `EMISSION` proyecta un resplandor vivo ($0.75\times$).
3. **`game/src/shaders/forest/ground_shader.gdshader`**:
   - Añadir uniformes multianillo (`u_magic_rings_pos[4]`, `u_magic_rings_color[4]`, `u_magic_rings_count`).
   - En `fragment()`, aplicar la misma circunferencia luminosa y tinte en el suelo para formar una base unificada bajo la hierba.
4. **`game/levels/forest/forest_level.gd`**:
   - Sincronizar los parámetros de anillos no solo a `_grass_mat` y `_grass_tall_mat`, sino también al material del terreno `_ground` (`ground_mat`).

## 3. Plan de Verificación y Pruebas
- Crear `test_crisp_hud_spell_label.gd` para validar:
  - Ocultación del sprite plano en el suelo.
  - Creación del `CanvasLayer` y proyección de coordenadas en pantalla para el label 2D.
  - Sincronización de uniformes en materiales de pasto y suelo.
- Ejecutar `.\test.cmd` y constatar 0 regresiones.
