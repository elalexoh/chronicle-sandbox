# Tareas: Detonación Mágica Volumétrica 3D Estilo FFCC (Opción C)

- [x] Tarea 1: Estructura y Componentes de la Explosión Volumétrica (`godot_magic_visual_adapter.gd`) <!-- id: 1 -->
  - [x] 1.1 Configurar el sprite `RetroVFXSprite3D` como billboard vertical elevado ($Y \approx 1.1\text{m}$, $\text{altura} \approx 2.0\text{m}$) con modulación elemental.
  - [x] 1.2 Construir el pilar cilíndrico vertical de luz aditiva con material de desvanecimiento continuo.
  - [x] 1.3 Incorporar el emisor de partículas 3D `CPUParticles3D` con chispas semiesféricas radiales y gravedad física.
- [x] Tarea 2: Sincronización y Ciclo de Vida en `sync_visuals` <!-- id: 2 -->
  - [x] 2.1 Animar el desvanecimiento alpha de la columna de luz y el avance de frames del sprite a 45 FPS.
  - [x] 2.2 Garantizar la liberación limpia de nodos (`queue_free()`) tras $0.65\text{s}$.
- [x] Tarea 3: Pruebas Automatizadas y Verificación <!-- id: 3 -->
  - [x] 3.1 Crear `test_volumetric_spell_burst.gd` y validar configuración 3D, tintes y ciclo de vida.
  - [x] 3.2 Ejecutar suite completa con `.\test.cmd` (Clean CLI).
  - [x] 3.3 Actualizar `docs/contexto_proyecto.md`.
