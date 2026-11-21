# Plan Técnico: Especies de Árboles con Colorimetría Propia y Preset Araguaney

- **ID**: `22-forest-species-colorimetry-araguaney`
- **Fase**: Planificación Técnica (Fase 2 SDD)

## 1. Arquitectura y Componentes Afectados

```
game/
├── assets/
│   └── materials/
│       └── forest/
│           ├── leaves_mat.tres                 # Roble (Verde esmeralda dinámico)
│           ├── leaves_araguaney_mat.tres       # NUEVO: Araguaney (Dorado dinámico)
│           ├── leaf_particle.tres              # Partículas hojas verdes
│           └── leaf_araguaney_particle.tres    # NUEVO: Partículas flores amarillas
├── src/
│   └── core/
│       └── forest/
│           └── forest_colorimetry_core.gd      # Modificado: agrega araguaney_leaves_color
├── levels/
│   └── forest/
│       ├── forest_level.gd                     # Modificado: enlaza y modula leaves_araguaney_mat
│       └── forest_level.tscn                   # Modificado: tree3, tree7 -> araguaney, tree, tree5, tree6 -> oak
└── tests/
    └── unit/
        ├── test_forest_colorimetry.gd          # Actualizado: valida araguaney_leaves_color y blends
        └── test_forest_level.gd                # Actualizado: valida que ambos materiales responden al preset
```

---

## 2. Detalle de Cambios Técnicos

### 2.1. `game/src/core/forest/forest_colorimetry_core.gd`
- Agregar `"araguaney_leaves_color"` en cada preset en `PRESETS`:
  - `noon`: `Color(0.98, 0.86, 0.12, 1.0)`
  - `afternoon`: `Color(0.96, 0.78, 0.14, 1.0)`
  - `golden_hour`: `Color(0.95, 0.62, 0.12, 1.0)`
  - `sunset`: `Color(0.88, 0.44, 0.15, 1.0)`
- Actualizar `blend_preset()` para interpolar linealmente `"araguaney_leaves_color"`.

### 2.2. Recursos de Materiales
- Crear `game/assets/materials/forest/leaves_araguaney_mat.tres`:
  - Utiliza `res://src/shaders/forest/tree_leaves.gdshader`.
  - Color base: `Color(0.98, 0.86, 0.12, 1.0)`.
  - Mismos parámetros de billboard y curvatura de viento.
- Crear `game/assets/materials/forest/leaf_araguaney_particle.tres`:
  - `StandardMaterial3D` con textura de hoja/partícula y `albedo_color` amarillo dorado.

### 2.3. `game/levels/forest/forest_level.gd`
- Cargar `_leaves_araguaney_mat` y `_leaf_araguaney_particle_mat` en `_setup_materials()`.
- En `apply_preset()`:
  - Modificar `_leaves_araguaney_mat.set_shader_parameter("color", p["araguaney_leaves_color"])`.
  - Si existe `_leaf_araguaney_particle_mat`, modular su `albedo_color`.

### 2.4. `game/levels/forest/forest_level.tscn`
- En `tree3` y `tree7`:
  - Sustituir los materiales incrustados por `ExtResource` apuntando a `leaves_araguaney_mat.tres`.
- En `tree5` y `tree6`:
  - Sustituir los materiales incrustados por `ExtResource("3_utir0")` (`leaves_mat.tres`).
- Asociar `GPUParticles3D4` (ubicada cerca de `tree3` / `(3.9, 5.8, 0.3)`) al material de partículas doradas.

---

## 3. Estrategia de Pruebas
1. **Pruebas Core**: En `test_forest_colorimetry.gd`:
   - Verificar presencia de `araguaney_leaves_color` en todos los presets.
   - Probar interpolación lineal de `araguaney_leaves_color` entre Noon y Afternoon, y entre Golden Hour y Sunset.
2. **Pruebas de Nivel**: En `test_forest_level.gd`:
   - Instanciar `ForestLevel` y validar que `apply_preset()` actualiza tanto las hojas de roble como las de araguaney con los colores exactos del preset.
3. **Validación Headless**: Ejecutar `.\test.cmd` para asegurar cero regresiones en los 133 tests actuales y validar los nuevos tests.
