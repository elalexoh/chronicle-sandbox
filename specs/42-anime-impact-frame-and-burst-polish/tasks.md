# Tareas: Impact Frame de Anime, Onda de Choque en Pasto y Pulido de Explosión

- [x] Tarea 1: Onda de Choque de Viento en Shader de Césped (`grass_billboard.gdshader`) <!-- id: 1 -->
  - [x] 1.1 Declarar uniformes `u_shockwave_pos`, `u_shockwave_radius` y `u_shockwave_strength`.
  - [x] 1.2 Implementar desplazamiento de onda expansiva en `vertex()`.
- [x] Tarea 2: Pulido de Explosión e Impact Frame en Adaptador (`godot_magic_visual_adapter.gd`) <!-- id: 2 -->
  - [x] 2.1 Retirar el pilar cilíndrico de luz `SpellBurstPillar`.
  - [x] 2.2 Calibrar la escala contenida: Stack 1x (~$1.0\text{m}$), Stack 2x (~$1.6\text{m}$), Stack 3x (~$2.4\text{m}$).
  - [x] 2.3 Implementar Impact Frame (fondo negro + destello blanco central) con micro-hitstop de $0.05\text{s}$ para `stacked_count >= 3`.
- [x] Tarea 3: Vibración Sutil de Cámara y Shockwave en Nivel (`forest_level.gd`) <!-- id: 3 -->
  - [x] 3.1 Añadir micro-screen shake a `_camera` (amplitud $0.08\text{m}$, decay $0.15\text{s}$) en Stack máximo.
  - [x] 3.2 Sincronizar la propagación de la onda de choque radial en los materiales de pasto durante $0.35\text{s}$.
- [x] Tarea 4: Pruebas Automatizadas y Verificación <!-- id: 4 -->
  - [x] 4.1 Crear `test_anime_impact_frame.gd` y actualizar `test_volumetric_spell_burst.gd`.
  - [x] 4.2 Ejecutar suite completa con `.\test.cmd` (Clean CLI).
  - [x] 4.3 Actualizar `docs/contexto_proyecto.md`.
