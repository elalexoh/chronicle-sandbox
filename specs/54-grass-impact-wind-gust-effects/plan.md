# Plan Técnico: Ráfagas de Viento e Impacto en Pasto para Ataques Físicos

- **Spec ID**: `specs/54-grass-impact-wind-gust-effects`
- **Fecha**: 2026-11-13
- **Fase**: SDD Fase 2 (Plan)

---

## 1. Arquitectura y Flujo

```mermaid
graph TD
    A["Ataque Melee (Combo 1-2 / Finisher 3 / Spin / Jump Slam)"] --> B["GodotCharacterVisualAdapter"]
    B --> C{"detect_ground_surface_type() == 'grass'?"}
    C -->|Sí| D["trigger_grass_wind_gust(local_pos, radius, duration, strength)"]
    D --> E["WindGustRingMesh (Expansión radial y fade de alpha)"]
    D --> F["GrassWindPuffParticles (Partículas sutiles de viento rasante)"]
    D --> G["emit_signal('ground_impact_wind_triggered', global_pos, radius, strength, duration)"]
    G --> H["ForestLevel._on_player_ground_impact_wind"]
    H --> I["grass_billboard.gdshader (u_shockwave_pos, u_shockwave_radius, u_shockwave_strength)"]
    I --> J["Flexión de briznas 3D hacia el exterior"]
```

---

## 2. Archivos Modificados y Creados

1. **`game/src/adapters/godot_character_visual_adapter.gd`**:
   - Agregar señal: `signal ground_impact_wind_triggered(global_pos: Vector3, radius: float, strength: float, duration: float)`.
   - Crear mallas y partículas:
     - `_wind_gust_ring_mesh`: Malla horizontal concéntrica plana a $Y = 0.02\text{m}$ anclada a `_visual_pivot`.
     - `_grass_wind_puff_particles`: `CPUParticles3D` de viento rasante radial.
   - Implementar `trigger_grass_wind_gust(local_pos, max_radius, duration, strength)`.
   - Activar la ráfaga de viento en:
     - Finisher Golpe 3 ($R = 2.2\text{m}$, $S = 0.85$, $D = 0.28\text{s}$)
     - Salto Aéreo Slam ($R = 2.5\text{m}$, $S = 0.95$, $D = 0.30\text{s}$)
     - Spin Attack 360° ($R = 3.0\text{m}$, $S = 0.80$, $D = 0.32\text{s}$)
     - Combos 1 y 2 ($R = 1.2\text{m}$, $S = 0.45$, $D = 0.18\text{s}$)
2. **`game/levels/forest/forest_level.gd`**:
   - Conectar `ground_impact_wind_triggered` del adaptador visual del jugador para activar la onda expansiva en `_grass_mat` y `_grass_tall_mat`.
3. **`game/tests/unit/test_grass_wind_gust_effects.gd`**:
   - Suite de pruebas unitarias que valida la emisión de ráfaga, escala, desvanecimiento sutil y señal de sincronización con el shader de pasto.

---

## 3. Estrategia de Pruebas

- Verificación con `.\test.cmd` para comprobar los 254 tests existentes y los nuevos de viento en hierba (257+ tests).
