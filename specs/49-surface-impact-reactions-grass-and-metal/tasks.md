# Tareas de Implementación: Reacciones de Impacto por Superficie (Chispas Metálicas vs Efectos de Pasto Distintivos)

- **Spec ID**: `specs/49-surface-impact-reactions-grass-and-metal`
- **Fecha**: 2026-11-13
- **Fase**: SDD Fase 3 (Tasks)

---

## Tareas

- [x] **T01**: Añadir `_surface_material` y getters/setters en `CombatTargetCore` y extender la firma de `CombatFeedbackPort.on_hit_landed` y `CombatResolverCore.resolve_active_hitbox` para propagar el tipo de material del objetivo impactado.
- [x] **T02**: Actualizar `GodotCombatArenaAdapter.on_hit_landed` para propagar y emitir chispas al impactar objetivos con superficie de metal.
- [x] **T03**: Remover la emisión incondicional de chispas en `GodotCharacterVisualAdapter.apply_animation_state` asegurando que al blandir la espada al aire solo se proyecte la estela blanca translúcida.
- [x] **T04**: Implementar en `GodotCharacterVisualAdapter` la detección de superficie de suelo (`detect_ground_surface_type()`) y construir los tres sistemas de partículas de pasto: `_grass_blades_particles`, `_grass_turf_particles` y `_grass_swirl_particles`.
- [x] **T05**: Integrar en `GodotCharacterVisualAdapter` los disparadores reactivos de pasto según el tipo de ataque: briznas direccionales en Golpes 1 y 2, impacto con tierra en Golpe 3 y vórtice circular 360° en Spin Attack.
- [x] **T06**: Crear la suite de pruebas `test_surface_impact_reactions.gd` y actualizar tests existentes garantizando que pasen con cero errores en `.\test.cmd`.
- [x] **T07**: Actualizar la Matriz Canónica y la Sección 5 en `docs/contexto_proyecto.md` registrando la especificación 49 completada.
