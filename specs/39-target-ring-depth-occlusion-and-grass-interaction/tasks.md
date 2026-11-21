# Tareas: Oclusión 3D del Anillo de Apuntado e Interacción Sutil con el Pasto

- [x] Tarea 1: Shader de Césped Reactivo (`grass_billboard.gdshader`) <!-- id: 1 -->
  - [x] 1.1 Declarar uniformes para hasta 4 anillos mágicos (`u_magic_rings_pos[4]`, `u_magic_rings_color[4]`, `u_magic_rings_count`).
  - [x] 1.2 Ajustar desplazamiento en `vertex()` a escala sutil ($Y -0.18$, $XZ +0.15$).
  - [x] 1.3 Implementar resplandor/tinte de puntas en `fragment()` según proximidad al perímetro de cada anillo.
- [x] Tarea 2: Adaptador Visual de Magia y Test de Profundidad (`godot_magic_visual_adapter.gd`) <!-- id: 2 -->
  - [x] 2.1 Configurar `no_depth_test = false` por defecto en el glifo y el aura (`set_overlay_mode(false)`).
  - [x] 2.2 Proveer método helper `get_magic_rings_shader_data()` para obtener posiciones, radios y colores de anillos activos y fijados.
- [x] Tarea 3: Sincronización en Nivel del Bosque (`forest_level.gd`) <!-- id: 3 -->
  - [x] 3.1 Actualizar `_sync_grass_flattening()` para enviar datos de anillos activos y fijados a `_grass_mat` y `_grass_tall_mat`.
  - [x] 3.2 Asegurar que la reacción ocurra siempre que haya anillos presentes en la escena.
- [x] Tarea 4: Pruebas Automatizadas y Verificación <!-- id: 4 -->
  - [x] 4.1 Crear `test_magic_grass_interaction.gd` y actualizar `test_magic_glyph_visibility.gd`.
  - [x] 4.2 Ejecutar suite completa con `.\test.cmd` (Clean CLI) y verificar 0 fallos.
  - [x] 4.3 Actualizar `docs/contexto_proyecto.md`.
