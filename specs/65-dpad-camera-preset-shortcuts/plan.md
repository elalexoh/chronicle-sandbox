# Plan Técnico: Atajos de Control D-Pad para Presets de Cámara y Desacoplamiento de Movimiento

- **Spec Asociada**: `specs/65-dpad-camera-preset-shortcuts/spec.md`
- **Fecha**: 2026-11-15

## 1. Arquitectura y Diseño de Solución

La solución sigue la arquitectura limpia del proyecto, desacoplando la lectura de hardware mediante el puerto de entrada (`PlayerInputPort`) y sus adaptadores, protegiendo la navegación en menús e integrando el ciclo de presets en las escenas jugables:

```mermaid
flowchart TD
    subgraph InputLayer["game/src/core/ports/ & src/adapters/"]
        PIP["PlayerInputPort\n- is_camera_preset_next_just_pressed()\n- is_camera_preset_prev_just_pressed()"]
        GPIA["GodotPlayerInputAdapter\n- Stick Izq -> get_movement_vector()\n- D-Pad Der / [C] -> Next Preset\n- D-Pad Izq / [Z] -> Prev Preset\n- D-Pad Arriba/Abajo/Izq/Der -> Menu Navigation (Si menú abierto)"]
        FPI["FakePlayerInput (Tests)"]
    end

    subgraph CoreLayer["game/src/core/"]
        SMC["StartMenuCore\n- cycle_camera_preset(dir)"]
        FCC["FollowCameraCore\n- apply_preset() / step_camera()"]
        IDC["InputDeviceCore\n- Leyendas [D-Pad ◄/►] / [Z/C]"]
    end

    subgraph Scenes["Escenas (levels/ & scenes/)"]
        FL["ForestLevel (forest_level.gd)"]
        IL["InicioLevel (inicio_level.gd)"]
        ML["MainScene (main.gd)"]
    end

    GPIA -->|Implementa| PIP
    FPI -->|Implementa| PIP
    FL -->|Lee input en Gameplay| PIP
    IL -->|Lee input en Gameplay| PIP
    ML -->|Lee input en Gameplay| PIP
    FL -->|Cicla Preset| SMC
    FL -->|Transiciona| FCC
    IL -->|Transiciona| FCC
```

---

## 2. Archivos a Crear / Modificar

| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/ports/player_input_port.gd` | **Modificar** | Añadir firmas para `is_camera_preset_next_just_pressed()` y `is_camera_preset_prev_just_pressed()`. |
| `game/tests/fakes/fake_player_input.gd` | **Modificar** | Implementar las nuevas firmas en el doble de prueba para tests unitarios. |
| `game/src/adapters/godot_player_input_adapter.gd` | **Modificar** | Desacoplar el D-Pad del vector de movimiento del personaje y añadir detección de flanco para `JOY_BUTTON_DPAD_LEFT`/`RIGHT` y `KEY_Z`/`KEY_C`. |
| `game/src/core/input/input_device_core.gd` | **Modificar** | Actualizar leyendas contextuales adaptativas de control (`[D-Pad ◄/►] Cámara` / `[Z/C] Cámara`). |
| `game/levels/forest/forest_level.gd` | **Modificar** | Conectar los flancos de atajo de cámara en gameplay para ciclar presets y sincronizar HUD. |
| `game/levels/inicio/inicio_level.gd` | **Modificar** | Conectar los flancos de atajo de cámara en gameplay. |
| `game/src/scenes/main.gd` | **Modificar** | Conectar los flancos de atajo de cámara en gameplay. |
| `game/tests/unit/test_dpad_camera_shortcuts.gd` | **Crear** | Suite de pruebas unitarias cubriendo desacoplamiento de stick/D-Pad, atajos y preservación de menús. |
| `docs/contexto_proyecto.md` | **Modificar** | Registrar Spec 65 en historial y actualizar la matriz canónica. |

---

## 3. Contratos, Modelos e Interfaces

### 3.1 `PlayerInputPort`
```gdscript
func is_camera_preset_next_just_pressed() -> bool:
	return false

func is_camera_preset_prev_just_pressed() -> bool:
	return false
```

### 3.2 `GodotPlayerInputAdapter`
- En `get_movement_vector()`:
  - Si hay entrada en `JOY_AXIS_LEFT_X` o `JOY_AXIS_LEFT_Y` por encima de la zona muerta (0.15), retornar el vector analógico.
  - En teclado, retornar el vector digital derivado de `KEY_W`, `KEY_A`, `KEY_S`, `KEY_D`.
  - `JOY_BUTTON_DPAD_*` ya no suma al vector de locomoción.
- En `poll_frame()`:
  - `_curr_cam_preset_next_just_pressed = _is_joy_button_just_pressed(JOY_BUTTON_DPAD_RIGHT) or _is_key_just_pressed(KEY_C)`
  - `_curr_cam_preset_prev_just_pressed = _is_joy_button_just_pressed(JOY_BUTTON_DPAD_LEFT) or _is_key_just_pressed(KEY_Z)`

---

## 4. Estrategia de Pruebas y Mocks (Obligatorio)

### Pruebas Unitarias Automatizadas (`game/tests/unit/test_dpad_camera_shortcuts.gd`):
1. **Desacoplamiento de Locomoción**:
   - Simular pulsación de `JOY_BUTTON_DPAD_UP` y comprobar que `get_movement_vector()` permanece en `Vector2.ZERO`.
   - Simular inclinación del stick izquierdo `JOY_AXIS_LEFT_X = 1.0` y comprobar que `get_movement_vector()` retorna `(1.0, 0.0)`.
2. **Detección de Flancos de Atajo de Cámara**:
   - Simular `JOY_BUTTON_DPAD_RIGHT` y validar `is_camera_preset_next_just_pressed() == true`.
   - Simular `KEY_C` y validar `is_camera_preset_next_just_pressed() == true`.
   - Simular `JOY_BUTTON_DPAD_LEFT` y validar `is_camera_preset_prev_just_pressed() == true`.
   - Simular `KEY_Z` y validar `is_camera_preset_prev_just_pressed() == true`.
3. **Preservación de Menús**:
   - Validar que con el menú START abierto, `JOY_BUTTON_DPAD_UP`/`DOWN` siguen activando `is_menu_up_just_pressed()` y `is_menu_down_just_pressed()`.
4. **Ciclo de Cámara en Nivel**:
   - En `ForestLevel` e `InicioLevel`, verificar que al pulsar atajo de siguiente preset, la cámara cambia de `DEFAULT` a `PANORAMIC`.
5. **Regresión Total**:
   - 308 pruebas previas deben mantenerse al 100% en verde con `.\test.cmd`.

---

## 5. Riesgos y Consideraciones Técnicas

- **Consistencia con Tests Existentes**: Revisar si algún test antiguo simulaba movimiento del jugador presionando `JOY_BUTTON_DPAD_UP` en lugar de `KEY_W` o Stick analógico. Si alguno existiera, verificar compatibilidad o actualizar al stick analógico.
