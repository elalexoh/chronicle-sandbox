# Tareas: Sistema de Efectos Visuales y Glifos Rúnicos de Magia (VFX)

- **Spec**: `specs/31-magic-vfx-and-glyphs/spec.md`
- **Plan**: `specs/31-magic-vfx-and-glyphs/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

---

## Fase 1: Assets y Componente Base de Animación VFX
- [x] **T01**: Migrar y estructurar las secuencias de frames requeridas (`Effect_Constellation`, `Effect_EldenRing`, `Effect_Explosion2`) dentro de `game/assets/vfx/`.
- [x] **T02**: Crear el componente `game/src/adapters/vfx/retro_vfx_sprite_3d.gd` (`Sprite3D` con `axis = AXIS_Y`, modos `LOOP`/`ONESHOT`, avance de frames y soporte headless seguro).

## Fase 2: Integración en el Adaptador Visual de Magia
- [x] **T03**: Integrar en `game/src/adapters/godot_magic_visual_adapter.gd` el aura del jugador en los pies (`CastingAuraGlyph`) sincronizada con `is_casting()`.
- [x] **T04**: Reemplazar en `godot_magic_visual_adapter.gd` el anillo móvil geométrico por el glifo rúnico animado plano en el suelo (`Effect_EldenRing`) a escala `1.0x`.
- [x] **T05**: Actualizar los anillos bloqueados (`Ring Lock`) para usar el glifo rúnico con escala fija de `1.25x` persistente en el suelo.
- [x] **T06**: Implementar en `on_spell_cast()` la instanciación de la explosión mágica animada (`Effect_Explosion2`) en modo `ONESHOT` con autodestrucción.

## Fase 3: Pruebas Unitarias, Validación y Documentación
- [x] **T07**: Actualizar y expandir las pruebas unitarias en `game/tests/unit/test_magic_visual_adapter.gd` y `test_retro_vfx_sprite_3d.gd` cubriendo todos los criterios de aceptación y verificar con `.\test.cmd`.
- [x] **T08**: Actualizar `docs/contexto_proyecto.md` en la matriz canónica y el historial de specs completadas.
