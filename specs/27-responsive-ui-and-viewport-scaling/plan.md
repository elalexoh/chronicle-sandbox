# Plan Técnico: Sistema Global de UI Responsive y Escalado de Viewport

- **ID**: `27-responsive-ui-and-viewport-scaling`
- **Fase**: Planificación Técnica (Fase 2 SDD)

## 1. Arquitectura Técnica

### 1.1 Configuración de Viewport (`project.godot`)
```ini
[display]
window/size/viewport_width=1280
window/size/viewport_height=720
window/size/resizable=true
window/stretch/mode="canvas_items"
window/stretch/aspect="expand"
```
- `mode="canvas_items"`: El SceneTree escala los elementos 2D/CanvasItem proporcionalmente según la densidad de la ventana, manteniendo vectores y textos nítidos.
- `aspect="expand"`: Si la relación de aspecto cambia (por ejemplo 16:10, 21:9 o ventanas verticales de depuración), el viewport no agrega barras negras innecesarias sino que expande el área de pantalla disponible para los controles anclados.

### 1.2 Jerarquía de Contenedores y Anclas (`SandboxTransitions`)
```
SandboxTransitions (Control, PRESET_FULL_RECT)
├── TransitionAdapter (CanvasLayer)
├── PreviewCanvas (Control, PRESET_FULL_RECT)
│   ├── BgStageA (ColorRect)
│   └── BgStageB (ColorRect)
└── MarginContainer (PRESET_FULL_RECT, margin_left=24, margin_right=24, margin_top=20)
    └── PanelContainer (PRESET_TOP_WIDE, size_flags_h=FILL)
        └── VBoxContainer
            ├── TitleLabel (autowrap=OFF, align=CENTER)
            ├── StatusLabel (autowrap=WORD_SMART, align=CENTER)
            ├── DurationLabel (align=CENTER)
            ├── HFlowContainer (alignment=CENTER, separation=8)  <-- Permite que los 6 botones bajen de fila si la pantalla es estrecha
            │   ├── [1] Fade
            │   ├── [2] Wipe Horiz
            │   ├── [3] Wipe Diag
            │   ├── [4] Iris Radial
            │   ├── [5] Rombo DS
            │   └── [6] Disolver Ruido
            └── ReturnButton (align=CENTER)
```

### 1.3 HUD del Bosque (`forest_level.gd`)
Sustituir:
```gdscript
margin.offset_left = 20.0
margin.offset_top = 20.0
margin.offset_right = 780.0
margin.offset_bottom = 160.0
```
Por anclas relativas con `set_anchors_preset(Control.PRESET_TOP_WIDE)` y márgenes dinámicos:
```gdscript
margin.set_anchors_preset(Control.PRESET_TOP_WIDE)
margin.offset_left = 20.0
margin.offset_top = 20.0
margin.offset_right = -20.0
```
Y activar `autowrap_mode = TextServer.AUTOWRAP_WORD_SMART` en `_hud_label`.

### 1.4 Banner de Mazmorra Tutorial (`main.gd`)
Sustituir:
```gdscript
rof_panel.offset_left = 14.0
rof_panel.offset_top = 10.0
rof_panel.offset_right = 880.0
```
Por:
```gdscript
rof_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
rof_panel.offset_left = 16.0
rof_panel.offset_top = 10.0
rof_panel.offset_right = -16.0
```
Con `autowrap_mode = TextServer.AUTOWRAP_WORD_SMART` en `_rof_hud_label`.

---

## 2. Estrategia de Pruebas
1. `test_responsive_ui.gd`:
   - Validar configuración de `project.godot` para tamaño de viewport (1280x720) y stretch mode.
   - Instanciar `SandboxTransitions` y verificar que su contenedor de botones es un `HFlowContainer` con alineación centrada.
   - Verificar que los labels críticos poseen `AUTOWRAP_WORD_SMART`.
2. Ejecutar suite global con `.\test.cmd` garantizando que no haya regresiones en los 142 tests existentes.
