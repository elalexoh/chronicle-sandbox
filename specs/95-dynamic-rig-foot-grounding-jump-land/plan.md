# Plan Técnico: Alineación Dinámica de Pies al Suelo por Rig en Salto y Aterrizaje

- **Spec Asociada**: `specs/95-dynamic-rig-foot-grounding-jump-land/spec.md`
- **Fecha**: 2026-11-18

## 1. Arquitectura y Diseño de Solución
1. **Evaluación Cinemática Síncrona de `Animation` sobre `Skeleton3D` (`GodotCharacterVisualAdapter`)**:
   - Añadir un método auxiliar `_compute_animation_min_foot_y(skel: Skeleton3D, anim: Animation, time_sec: float, skel_to_root: Transform3D) -> float` que:
     - Localiza los huesos de pies (`Foot`, `ToeBase` por coincidencia insensible a mayúsculas).
     - Construye las transformaciones locales de cada hueso involucrado muestreando `anim.position_track_interpolate`, `anim.rotation_track_interpolate` y `anim.scale_track_interpolate` (con fallback a `skel.get_bone_rest(b)`), y multiplica hacia arriba por la cadena de padres hasta la raíz del esqueleto.
     - Retorna la mínima coordenada `Y` en espacio local del personaje (`_visual_pivot`).
   - Esto se ejecuta de forma 100% síncrona durante `_setup_durazno_animations()` / `_setup_annia_animations()` sin requerir `await process_frame` ni árbol de escena.
2. **Re-anclaje Dinámico de `Hips` (`_ground_animation_hips_to_idle_feet`)**:
   - Mide `idle_foot_y` en `Durazno_Idle` / `Annia_Idle` (en `t = 0.0`).
   - Para `Durazno_Jump` / `Annia_Jump`: mide `min(foot_y(0.0), foot_y(length))` y desplaza todas las claves `TYPE_POSITION_3D` de `Hips` en `(idle_foot_y - jump_ref_foot_y) / skel_scale_y`.
   - Para `Durazno_Land` / `Annia_Land`: muestrea el clip (ej. 9 muestras uniformes) para hallar `land_min_foot_y` y desplaza todas las claves `TYPE_POSITION_3D` de `Hips` en `(idle_foot_y - land_min_foot_y) / skel_scale_y`.

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/adapters/godot_character_visual_adapter.gd` | Modificar | Implementar evaluación síncrona de altura de pies y `_ground_animation_hips_to_idle_feet(...)` aplicado a `Durazno_Jump`, `Durazno_Land`, `Annia_Jump` y `Annia_Land`. |
| `game/tests/unit/test_jump_collider_and_landing_sync.gd` | Modificar | Añadir pruebas que verifiquen que `Durazno_Jump` (inicio/fin) y `Durazno_Land` (apoyo) alinean los pies a `idle_foot_y` (`±0.05 m`) y mantienen `Hips` *in-place*. |
| `docs/contexto_proyecto.md` | Modificar | Documentar la Spec 95 en la Matriz Canónica y el Historial. |

## 3. Estrategia de Pruebas
- Ejecutar `.\test.cmd` completo (incluyendo `test_metric_jump_and_collider_sync.gd`, `test_durazno_transitions_and_landing.gd` y `test_jump_collider_and_landing_sync.gd`).
- Verificar con el script de medición `measure_durazno_feet.gd` que los pies pasan de `+0.61 m` a `~0.03 m` en `Durazno_Jump` (inicio/fin) y `Durazno_Land` (apoyo).
