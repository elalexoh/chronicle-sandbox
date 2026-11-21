# Tareas: Anillo Procedural en Shader de Pasto y Texto de Hechizo Nítido en Pantalla

- [x] Tarea 1: Perímetro de Anillo e Intensificación de Color en Shaders <!-- id: 1 -->
  - [x] 1.1 Actualizar `grass_billboard.gdshader` con cálculo de perímetro (`smoothstep` en `abs(r_dist - r_rad)`) y mayor absorción de color elemental en albedo y emisión.
  - [x] 1.2 Actualizar `ground_shader.gdshader` para recibir los anillos mágicos y dibujar el perímetro luminoso en el suelo bajo el césped.
  - [x] 1.3 En `forest_level.gd`, sincronizar los uniformes multianillo también con `_ground.material_override`.
- [x] Tarea 2: Retiro del Sprite VFX del Suelo en el Adaptador <!-- id: 2 -->
  - [x] 2.1 En `godot_magic_visual_adapter.gd`, desactivar la visibilidad de los sprites flipbook en el suelo para el anillo activo y fijados.
- [x] Tarea 3: Texto de Hechizo 2D Nítido (Proyección HUD Nativo) <!-- id: 3 -->
  - [x] 3.1 Crear `CanvasLayer` y componentes `Label` 2D con tipografía nativa, outline y centrado en pantalla.
  - [x] 3.2 Implementar proyección 3D a 2D en `sync_visuals(delta)` utilizando la cámara activa.
  - [x] 3.3 Ocultar `Label3D` antiguos del `SubViewport` para evitar pixelado y duplicación.
- [x] Tarea 4: Pruebas Automatizadas y Verificación <!-- id: 4 -->
  - [x] 4.1 Crear `test_crisp_hud_spell_label.gd` y validar proyección, ocultación de VFX y sincronización de shaders.
  - [x] 4.2 Ejecutar suite completa con `.\test.cmd` (Clean CLI).
  - [x] 4.3 Actualizar `docs/contexto_proyecto.md`.
