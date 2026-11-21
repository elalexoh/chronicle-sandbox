# Tareas de Implementación: Ráfagas de Viento e Impacto en Pasto para Ataques Físicos

- **Spec ID**: `specs/54-grass-impact-wind-gust-effects`
- **Fecha**: 2026-11-13
- **Fase**: SDD Fase 3 (Tasks)

---

## Tareas

- [x] **T01**: En `GodotCharacterVisualAdapter`, implementar `_wind_gust_ring_mesh`, `_grass_wind_puff_particles`, la función `trigger_grass_wind_gust()` y la señal `ground_impact_wind_triggered`, disparándolas en Finisher 3, Golpe Aéreo, Spin Attack y Combos 1-2 sobre césped.
- [x] **T02**: En `forest_level.gd`, conectar `ground_impact_wind_triggered` y sincronizar los parámetros `u_shockwave` del material del pasto.
- [x] **T03**: Crear la suite de pruebas unitarias `game/tests/unit/test_grass_wind_gust_effects.gd` y verificar con `.\test.cmd`.
- [x] **T04**: Actualizar la Matriz Canónica y la Sección 5 en `docs/contexto_proyecto.md` con la especificación 54 completada.
