# Plan Técnico: Calibración de Contraste, Saturación y Volumen del Follaje del Araguaney

- **ID**: `23-araguaney-foliage-contrast-and-volume`
- **Fase**: Planificación Técnica (Fase 2 SDD)

## 1. Arquitectura y Archivos Afectados

```
game/
├── assets/
│   └── materials/
│       └── forest/
│           ├── leaves_araguaney_mat.tres       # Actualizado: color oro saturado y light_steps nítido
│           └── leaf_araguaney_particle.tres    # Actualizado: color albedo oro saturado
├── src/
│   └── core/
│       └── forest/
│           └── forest_colorimetry_core.gd      # Actualizado: araguaney_leaves_color en PRESETS
├── levels/
│   └── forest/
│       └── forest_level.tscn                   # Actualizado: ShaderMaterial_ara_particle albedo oro
└── tests/
    └── unit/
        ├── test_forest_colorimetry.gd          # Actualizado: valores esperados de araguaney_leaves_color
        └── test_forest_level.gd                # Actualizado: aserciones de colorimetría para Araguaney
```

---

## 2. Detalle de Cambios Técnicos

### 2.1. `game/src/core/forest/forest_colorimetry_core.gd`
- Reemplazar los valores de `araguaney_leaves_color` en `PRESETS`:
  - `noon`: `Color(0.94, 0.72, 0.05, 1.0)`
  - `afternoon`: `Color(0.92, 0.62, 0.08, 1.0)`
  - `golden_hour`: `Color(0.90, 0.48, 0.06, 1.0)`
  - `sunset`: `Color(0.82, 0.35, 0.10, 1.0)`

### 2.2. Recursos de Material
- En `game/assets/materials/forest/leaves_araguaney_mat.tres`:
  - `shader_parameter/color = Color(0.94, 0.72, 0.05, 1)`
  - `shader_parameter/light_steps = 4.0` (garantiza bandas de sombra de cel-shading más visibles y con volumen)
- En `game/assets/materials/forest/leaf_araguaney_particle.tres`:
  - `albedo_color = Color(0.94, 0.72, 0.05, 1)`
- En `game/levels/forest/forest_level.tscn`:
  - `ShaderMaterial_ara_particle`: `shader_parameter/albedo = Color(0.94, 0.72, 0.05, 1)`

### 2.3. Pruebas Unitarias
- En `game/tests/unit/test_forest_colorimetry.gd`:
  - Actualizar pruebas de interpolación lineal en 50% entre Golden Hour y Afternoon.
- En `game/tests/unit/test_forest_level.gd`:
  - Verificar que en Noon y Golden Hour el Araguaney recibe los nuevos valores exactos.

---

## 3. Estrategia de Verificación
1. Ejecución de `.\test.cmd` para verificar la aprobación de todas las suites de prueba unitarias.
2. Confirmación de que no se introducen regresiones ni dependencias rotas.
