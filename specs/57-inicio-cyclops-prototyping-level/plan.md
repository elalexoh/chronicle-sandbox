# Plan Técnico: Nivel de Prototipado 'Inicio' con Cyclops Level Builder

- **Spec**: `specs/57-inicio-cyclops-prototyping-level/spec.md`
- **ID de Spec**: `57-inicio-cyclops-prototyping-level`

---

## 1. Arquitectura Técnica

### 1.1 Jerarquía de la Escena `res://levels/inicio/inicio_level.tscn`
```text
InicioLevel (Node3D, script: res://levels/inicio/inicio_level.gd)
├── Environment
│   ├── DirectionalLight3D (SunLight, rotation: (-48°, -35°, 0), shadow_enabled: true)
│   └── WorldEnvironment (Environment: background_color, ambient_light_color, procedural_sky)
├── CyclopsGeometry (Node3D)
│   ├── Block_NW (CyclopsBlock / StaticBody3D fallback) [x=-10, z=-10]
│   ├── Block_NE (CyclopsBlock / StaticBody3D fallback) [x=10, z=-10]
│   ├── Block_SW (CyclopsBlock / StaticBody3D fallback) [x=-10, z=10]
│   └── Block_SE (CyclopsBlock / StaticBody3D fallback) [x=10, z=10]
├── PlayerSpawn (Marker3D, position: (-10, 0.5, 10))
├── GodotPlayerController (instancia dinámica o hijo en Player)
├── CameraRig (Node3D)
│   └── Camera3D (pitch: -38°, offset isométrico)
└── UI
    ├── HUD (Control)
    │   ├── PerformanceLabel
    │   └── FooterHelpLabel
    └── ScreenTransition (GodotScreenTransitionAdapter)
```

### 1.2 Geometría Cyclops 2x2
- Los bloques de Cyclops (`CyclopsBlock` / `CyclopsBlocks`) utilizan una estructura de datos convexos/mallas editables.
- Cada cuadrante tendrá un tamaño de $20\text{m} \times 20\text{m}$ (o $10\text{m} \times 10\text{m}$ según la grilla), formando un área global de $40\text{m} \times 40\text{m}$.
- Generación con colisión habilitada para que el `GodotPlayerController` pueda interactuar inmediatamente.

### 1.3 Controlador `inicio_level.gd`
- Mantiene el bucle `_physics_process(delta)` limpio y agnóstico:
  - Invoca `_player_controller.step_physics(delta)` (evitando dobles llamadas de input).
  - Actualiza el seguimiento de cámara con `FollowCameraCore`.
  - Procesa la tecla `[ESCAPE]` o `[Start]` para volver al menú de selección con `GodotScreenTransitionAdapter`.
  - Muestra telemetría retro en el HUD mediante `PerformanceMonitorCore`.

### 1.4 Modificación en `BootSelector`
- En `game/src/scenes/boot_selector.gd`:
  - Registrar constante `PATH_INICIO_LEVEL: String = "res://levels/inicio/inicio_level.tscn"`.
  - Agregar botón `_btn_inicio: Button` con etiqueta `"[3] Nivel Inicio (Prototipado Cyclops)"`.
  - Conectar navegación en teclado (`tecla 3`, flechas D-Pad) y gamepad.

---

## 2. Archivos Afectados

| Archivo | Acción | Propósito |
|---|---|---|
| `game/levels/inicio/inicio_level.tscn` | Crear | Escena principal del nivel de prototipado 2x2 |
| `game/levels/inicio/inicio_level.gd` | Crear | Script controlador del nivel |
| `game/src/scenes/boot_selector.gd` | Modificar | Agregar acceso al nivel Inicio |
| `game/src/scenes/boot_selector.tscn` | Modificar | Agregar botón en la UI |
| `game/tests/unit/test_inicio_level.gd` | Crear | Pruebas unitarias de instanciación, colisiones, jugador y cámara |
| `docs/contexto_proyecto.md` | Modificar | Registrar spec 57 y nuevo nivel en la Matriz Canónica |

---

## 3. Estrategia de Verificación y Pruebas

1. **Prueba Unitaria Headless (`test_inicio_level.gd`)**:
   - `test_inicio_level_instantiates`: Verifica que la escena carga e inicializa sin errores.
   - `test_inicio_level_contains_2x2_cyclops_blocks`: Verifica la existencia de los 4 cuadrantes modulares.
   - `test_inicio_level_has_player_and_camera`: Comprueba que `GodotPlayerController` y `Camera3D` están presentes y configurados.
   - `test_boot_selector_includes_inicio_level`: Comprueba que `BootSelector` expone la ruta y botón hacia el nivel `Inicio`.
2. **Suite Global**: Ejecución con `.\test.cmd` para verificar 273+ pruebas en verde sin regresiones.
