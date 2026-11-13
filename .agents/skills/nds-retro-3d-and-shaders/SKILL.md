---
name: nds-retro-3d-and-shaders
description: >-
  Estándar visual y pipeline 3D estilo Nintendo DS (FFCC: Ring of Fates / Echoes of Time): shaders
  con `vertex_lighting` y `filter_nearest`, integración de modelos CC0 (KayKit / Quaternius),
  animaciones cuantizadas a 15 FPS (stepped) y sombras circulares proyectadas (Blob Shadows).
---

# Skill: Estética 3D Retro Nintendo DS y Shaders (`nds-retro-3d-and-shaders`)

Esta skill establece los lineamientos técnicos inspirados en `GodotPrompter` y *Ultimate Retro Shader Collection (URSC)* adaptados específicamente al hardware 3D de **Nintendo DS** (no PS1).

## 1. Diferencia Clave: Nintendo DS vs PlayStation 1
- **Sin Vertex Jitter agresivo**: A diferencia de PS1, el hardware de Nintendo DS en *FFCC: Ring of Fates* mantiene una geometría estable en pantalla. No aplicar temblor de vértices brusco en espacio de pantalla salvo que se configure una cuantización sub-píxel muy sutil.
- **Iluminación por Vértices (`vertex_lighting`)**: Usar `render_mode vertex_lighting, cull_back;` en los shaders `.gdshader` para replicar el sombreado Gouraud por vértices propio de NDS.
- **Filtrado Pixel-Art Estricto (`filter_nearest`)**: Todo `sampler2D` en shaders (`uniform sampler2D albedo_texture : source_color, filter_nearest;`) o `StandardMaterial3D` debe usar muestreo **Nearest** (sin suavizado bilinear/trilinear) con soporte opcional de cuantización de color `RGB555` (`32` niveles por canal).

## 2. Integración de Modelos CC0 (KayKit & Quaternius)
1. **Estructura de Nodos del Personaje**:
   - Mantener la colisión física (`CollisionShape3D`) desacoplada del pivote visual (`VisualPivot : Node3D`).
   - La rotación en 8 direcciones (`45°` / `0x2000` `fx16`) se aplica únicamente a `VisualPivot.rotation.y`.
2. **Equipamiento Visual en Manos**:
   - Soportar puntos de anclaje (`RightHandSocket`, `LeftHandSocket` o `BoneAttachment3D`) para mostrar u ocultar espada, escudo o ítems cargados de forma modular.
3. **Fallback Articulado Seguro**:
   - Todo adaptador visual de personaje/enemigo debe incluir un generador de malla Chibi Low-Poly de respaldo (cabeza, torso, brazos con espada/escudo) con el mismo shader retro NDS en caso de que el archivo `.glb` aún no haya sido importado por el editor.

## 3. Animación Stepped (15 FPS) y Sombra Circular (*Blob Shadow*)
1. **Muestreo de Animación a 15 FPS**:
   - Mientras la física corre a `60 Hz` (`delta ≈ 0.0166s`), el acumulador de animación en `CharacterVisualCore` discretiza el tiempo en pasos de `1.0 / 15.0 = 0.0666s` (actualizando la pose cada 4 ticks de 60 Hz) para lograr el *game feel* clásico de DS.
2. **Blob Shadow en Plataforma 3D**:
   - Proyectar siempre un disco oscuro semitransparente justo sobre el suelo (`ground_y + 0.01`) bajo el personaje.
   - A medida que el personaje gana altura en un salto (`height_above_ground = player_y - ground_y`), reducir linealmente la escala y la opacidad de la sombra hasta un mínimo legible (`min_scale`, `min_alpha`) para que el jugador sepa exactamente dónde aterrizará.
