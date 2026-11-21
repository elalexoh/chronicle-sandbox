# Especificación: Arquitectura Amigable para Game Design y Exportación en el Inspector

- **ID**: `24-designer-friendly-inspector-exports`
- **Estado**: En Planificación
- **Fecha**: 2026-11-13

## 1. Objetivo y Resumen
Establecer un principio innegociable en el proyecto que garantice la accesibilidad total y autonomía del **Game Designer / Level Designer** que no programa. La prioridad arquitectónica en Godot será habilitar todo ajuste estético, lumínico, de colorimetría, viento, cámara y resolución directamente en el **Inspector de Godot** mediante anotaciones `@export` estructuradas (`@export_group`, `@export_range`, `@export_enum`), complementado con soporte `@tool` para previsualización inmediata en tiempo de diseño (Live Preview) sin requerir ejecución.

---

## 2. Reglas de Negocio y Requerimientos

- **RN-01 (Regla Obligatoria en AGENTS.md y docs/contexto_proyecto.md)**:
  - Se añade la regla institucional: *Prioridad de Accesibilidad para Game Design en Editor (Editor-First & Designer-Friendly Architecture)*.
  - Todo parámetro que regule estética, color, velocidad, umbrales de jugabilidad o presets debe estar expuesto como `@export` tipado en los adaptadores/controladores correspondientes.

- **RN-02 (Propiedades Exportadas en ForestLevel)**:
  En `game/levels/forest/forest_level.gd`, se exponen los siguientes grupos:
  1. **Grupo `Atmósfera y Presets`**:
     - `preset: PresetChoice` (Enum: `NOON = 0`, `AFTERNOON = 1`, `GOLDEN_HOUR = 2`, `SUNSET = 3`, `CUSTOM = 4`).
     - `override_preset_colors: bool = false` (Si es verdadero, respeta los colores manuales del diseñador ignorando la sobreescritura de los presets).
  2. **Grupo `Follaje de Árboles (Especies)`**:
     - `oak_leaves_color: Color = Color(0.365, 0.659, 0.176, 1.0)`
     - `araguaney_leaves_color: Color = Color(0.94, 0.72, 0.05, 1.0)`
     - `araguaney_light_steps: float = 4.0` (`@export_range(1.0, 8.0, 1.0)`)
  3. **Grupo `Vegetación y Suelo`**:
     - `ground_color: Color = Color(0.102, 0.690, 0.212, 1.0)`
     - `grass_color: Color = Color(0.102, 0.690, 0.212, 1.0)`
     - `flower_tint_color: Color = Color(1.0, 1.0, 1.0, 1.0)`
  4. **Grupo `Viento y Clima`**:
     - `wind_level: WindLevelChoice` (Enum: `CALM = 0`, `BREEZE = 1`, `NORMAL = 2`, `STRONG = 3`, `GALE = 4`).
     - `fog_density: float = 0.007` (`@export_range(0.001, 0.05, 0.001)`)
     - `fog_color: Color = Color(0.40, 0.67, 0.85, 1.0)`
  5. **Grupo `Cámara y Pixelado Retro`**:
     - `pixel_scale: PixelScaleChoice` (Enum: `SCALE_1X = 1`, `SCALE_2X = 2`, `SCALE_3X = 3`, `SCALE_4X = 4`, `SCALE_6X = 6`, `SCALE_8X = 8`).
     - `camera_size: float = 12.0` (`@export_range(6.0, 24.0, 0.5)`)

- **RN-03 (Soporte `@tool` y Live Preview)**:
  - `ForestLevel` se marca como `@tool`.
  - La modificación de cualquier propiedad exportada en el Inspector actualiza de forma reactiva y segura los shaders de materiales, luz solar, niebla y contenedor de SubViewport tanto en modo edición como en ejecución.
  - La lógica de inicialización del jugador y dependencias de juego se protege con `if not Engine.is_editor_hint():` para evitar instanciaciones de simulación física en el editor.

- **RN-04 (Compatibilidad y Cero Regresiones)**:
  - Se mantiene la compatibilidad con los controles en caliente durante el juego (teclas numéricas, menú START, gamepad).
  - Todas las pruebas unitarias existentes y nuevas deben pasar al 100% en verde con `.\test.cmd`.

---

## 3. Criterios de Aceptación
1. La regla está documentada en `.agents/AGENTS.md` y `docs/contexto_proyecto.md`.
2. `forest_level.gd` incluye anotaciones `@tool` y los 5 grupos de `@export` estructurados.
3. Modificar un color o preset en el Inspector de Godot actualiza los materiales en tiempo real en la escena.
4. `override_preset_colors = true` permite al diseñador elegir cualquier color personalizado sin que los presets del juego lo sobreescriban.
5. `.\test.cmd` ejecuta exitosamente los 133+ tests sin errores de inicialización por `@tool`.
