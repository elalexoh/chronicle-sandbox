# Plan Técnico: Arquitectura Amigable para Game Design y Exportación en el Inspector

- **ID**: `24-designer-friendly-inspector-exports`
- **Fase**: Planificación Técnica (Fase 2 SDD)

## 1. Arquitectura y Archivos Afectados

```
.agents/
└── AGENTS.md                                   # Regla: Editor-First & Designer-Friendly Architecture
docs/
└── contexto_proyecto.md                        # Constitución: Prioridad de accesibilidad para Game Design
game/
├── levels/
│   └── forest/
│       └── forest_level.gd                     # Modo @tool, grupos @export con setters reactivos
└── tests/
    └── unit/
        └── test_forest_level.gd                # Tests unitarios para las propiedades exportadas
```

---

## 2. Detalle de Cambios Técnicos

### 2.1. Actualización de Reglas (`.agents/AGENTS.md` y `docs/contexto_proyecto.md`)
- Incluir la sección formal de la regla institucional para garantizar que todo agente y desarrollador futuro exponga parámetros al Inspector con soporte para Live Preview.

### 2.2. Implementación de `@tool` y `@export` en `game/levels/forest/forest_level.gd`
- Añadir anotación `@tool` al inicio del script.
- Definir Enums:
  - `enum PresetChoice { NOON = 0, AFTERNOON = 1, GOLDEN_HOUR = 2, SUNSET = 3, CUSTOM = 4 }`
  - `enum WindLevelChoice { CALM = 0, BREEZE = 1, NORMAL = 2, STRONG = 3, GALE = 4 }`
  - `enum PixelScaleChoice { SCALE_1X = 1, SCALE_2X = 2, SCALE_3X = 3, SCALE_4X = 4, SCALE_6X = 6, SCALE_8X = 8 }`
- Grupos `@export_group` con setters que disparan `_apply_editor_preview()`:
  - `preset`, `override_preset_colors`
  - `oak_leaves_color`, `araguaney_leaves_color`, `araguaney_light_steps`
  - `ground_color`, `grass_color`, `flower_tint_color`
  - `wind_level`, `fog_density`, `fog_color`
  - `pixel_scale`, `camera_size`
- Guardián en `_ready()`:
  ```gdscript
  if Engine.is_editor_hint():
      _setup_materials()
      _apply_editor_preview()
      return
  ```
  Esto previene que en el editor se instancie el jugador, la cámara o los bucles de física.

### 2.3. Pruebas Automatizadas en `test_forest_level.gd`
- Validar asignación de propiedades exportadas y que `override_preset_colors` preserva los colores manuales seleccionados por el diseñador.

---

## 3. Estrategia de Pruebas
1. Ejecución de `.\test.cmd` para asegurar cero regresiones en los 133 tests actuales y validar los nuevos tests de propiedades exportadas.
