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

## 3. Animación Stepped (15 FPS), Posing Expresivo y VFX Retro
1. **Muestreo de Animación a 15 FPS + Blending Controlado**:
   - Mientras la física corre a `60 Hz` (`delta ≈ 0.0166s`), el acumulador de animación en `CharacterVisualCore` discretiza el tiempo en pasos de `1.0 / 15.0 = 0.0666s` (actualizando la pose cada 4 ticks de 60 Hz) para lograr el *game feel* clásico de DS.
   - **Regla de Blending**: Usar `blend = 0.0` (snap instantáneo) al pasar de *Wind-up* a *Active* en ataques o al recibir impacto para maximizar la lectura de silueta; usar `blend = 0.08 - 0.12s` solo en transiciones de locomoción (`IDLE <-> RUN`).
2. **Movimiento Secundario Procedural (60 Hz sobre 15 FPS)**:
   - Aplicar *Squash & Stretch* en `VisualPivot.scale` (estiramiento en salto, aplastamiento en aterrizaje, recoil en impacto) y *lean* sutil en giros a 60 Hz para mantener fluidez de respuesta sin romper las poses stepped del esqueleto.
3. **VFX Retro NDS (Slash Arcs, Hit Flash y Dust Puffs)**:
   - **Hit Flash**: Exponer `uniform float hit_flash : hint_range(0.0, 1.0) = 0.0;` en `retro_nds.gdshader` para parpadeo blanco/rojo de 2-4 frames sin intercambiar materiales.
   - **Slash Arcs y Chispas**: Usar mallas/planos curvos con `cull_disabled` y mezcla aditiva o textura nearest de alto contraste que aparecen solo durante la ventana `ACTIVE` del tajo.
   - **Blob Shadow en Plataforma 3D**: Proyectar siempre un disco oscuro semitransparente sobre el suelo (`ground_y + 0.01`) bajo el personaje; al ganar altura (`player_y - ground_y`), reducir linealmente escala y opacidad hasta un mínimo legible (`min_scale`, `min_alpha`) para lectura exacta de aterrizaje.

## 4. Calibración de Colorimetría, Iluminación y Texturizado (Prevención de Colores Apagados)
1. **Evitar Desaturación por Tonemapping PBR**:
   - Godot 4 utiliza por defecto `Filmic` o `ACES` en `WorldEnvironment`, curvas diseñadas para compresión de rango dinámico fotorrealista que lavan colores saturados y tonos de piel anime/chibi.
   - En niveles retro/NDS, priorizar `Tonemap Mode = Linear` o `None`, o activar `Adjustments` en el entorno con `saturation = 1.15 - 1.25` y `contrast = 1.05 - 1.10`.
2. **Neutralizar el Sky Washout (Luz Ambiental)**:
   - Los cielos fríos o azulados contaminan las sombras de los personajes desaturando tonos cálidos.
   - Configurar `ambient_light_sky_contribution` entre `0.2` y `0.4`, o agregar un ligero tinte cálido a `ambient_light_color` para preservar los tonos de piel.
3. **Pintura de Texturas: Sobresaturación y Hue Shifting**:
   - Toda textura/atlas plano para modelos de personajes debe pintarse entre un +15% y +25% más saturada que el tono final deseado.
   - Aplicar **Hue Shifting**: las áreas sombreadas no deben transicionar hacia el negro o gris neutro, sino girar en el círculo cromático hacia tonalidades púrpuras, rojizas o azuladas profundas para mantener la frescura y volumen anime.
4. **Parámetro `saturation_boost` en Shaders**:
   - En `retro_nds.gdshader` y shaders de personajes, exponer `uniform float saturation_boost : hint_range(0.8, 1.8) = 1.0;` para calibrar o compensar modelos y atlas rápidamente sin obligar a redibujar texturas.
