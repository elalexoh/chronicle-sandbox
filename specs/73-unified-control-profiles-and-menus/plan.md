# Plan Técnico: Unificación de Perfiles de Control y Menús en Todos los Mapas

- **Spec Asociada**: `specs/73-unified-control-profiles-and-menus/spec.md`
- **Fecha**: 2026-11-16

## 1. Arquitectura y Diseño de Solución

La arquitectura sigue el principio de **Scene-Agnostic Gameplay Architecture** y **Clean Core**:
1. **Desacoplamiento de Input en Capa Adaptadora (`GodotPlayerInputAdapter`)**:
   - Se erradica la duplicidad de funciones en las teclas `Z` y `C`.
   - `KEY_Z` se retira de `_read_button_a_down()` (ataque melee), reservándose únicamente para `cam_preset_prev_down`.
   - `KEY_C` se retira de `_read_button_x_down()` (lift/carry), reservándose únicamente para `cam_preset_next_down`.
   - `KEY_F` se incorpora a `_read_button_x_down()` junto con `KEY_I`, `MOUSE_BUTTON_RIGHT` y `JOY_BUTTON_Y`.
2. **Soporte de Opciones Deshabilitadas en `GodotClassicConfigMenuAdapter`**:
   - Se enriquece el modelo de datos de cada fila con el flag booleano `disabled: bool` (o `is_disabled`).
   - Cuando una fila tiene `disabled == true`, el adaptador renderiza el valor con texto `[No disponible]` y color atenuado (ej. gris suave `Color(0.5, 0.5, 0.5)`).
   - Al pulsar izquierda/derecha o activar sobre una opción deshabilitada, se emite un mensaje amigable en el pie de feedback (`"Opción no disponible en este entorno"`) y no se ejecutan mutaciones ni llamadas a handlers de ajuste.
3. **Estandarización del Menú START Modal en los 5 Niveles**:
   - `HubLevel` y `HubTownPrototype` incorporan la infraestructura de `StartMenuCore` y `GodotClassicConfigMenuAdapter`, con detención de físicas del jugador (`enable_auto_physics_step(false)`).
   - En todos los niveles secundarios, la opción de salida se estandariza con el título exacto `"Volver al Hub"`.
   - En `HubLevel`, la opción de salida se titula `"Salir al Selector"`.
4. **Actualización de Leyendas en `InputDeviceCore`**:
   - Se actualizan los textos de ayuda contextual para reflejar `[F] Levantar` y `[Z/C] Cámara` en teclado, y `Stick L / [D-Pad ◄/►] Cámara` en mando.

---

## 2. Archivos a Crear / Modificar

| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/adapters/godot_player_input_adapter.gd` | Modificar | Reasignar `KEY_F` a Lift & Carry, remover `KEY_Z` de ataque y `KEY_C` de interacción de carga. |
| `game/src/adapters/ui/godot_classic_config_menu_adapter.gd` | Modificar | Implementar renderizado de filas deshabilitadas (`disabled = true`) y bloqueo reactivo de ajustes. |
| `game/src/core/input/input_device_core.gd` | Modificar | Actualizar atajos para Teclado reflejando `[F]` Lift & Carry y `[Z/C]` Cámara. |
| `game/levels/hub/hub_level.gd` | Modificar | Integrar `StartMenuCore`, `GodotClassicConfigMenuAdapter`, `[ESC]`/`[Start]` y opción "Salir al Selector". |
| `game/levels/hub_town_prototype/hub_town_prototype.gd` | Modificar | Reemplazar salida abrupta de `[ESC]`/`[Start]` por apertura del Menú START y opción "Volver al Hub". |
| `game/levels/tutorial/tutorial_level.gd` | Modificar | Añadir opciones deshabilitadas de Colorimetría/Viento para mantener paridad de 10 filas, y texto "Volver al Hub". |
| `game/levels/forest/forest_level.gd` | Modificar | Asegurar texto exacto "Volver al Hub" y actualización de atajos en HUD. |
| `game/src/scenes/showroom/animation_showroom_level.gd` | Modificar | Reasignar atajo de caminar en el sitio para no colisionar con `KEY_C` (cámara). |
| `game/tests/unit/test_unified_control_profiles_and_menus.gd` | Crear | Suite de pruebas unitarias automatizadas para validar el perfil unificado y menús. |

---

## 3. Contratos, Modelos e Interfaces

### Estructura de Diccionario en `GodotClassicConfigMenuAdapter`
```gdscript
{
    "title": String,          # Nombre mostrado a la izquierda
    "value": String,          # Valor formateado a la derecha
    "is_action": bool,        # True si es botón ejecutable (ej. Volver al Hub)
    "disabled": bool          # True si la opción no aplica a la escena activa
}
```

### Contrato de `GodotPlayerInputAdapter`
- `_read_button_a_down()`: `KEY_J`, `KEY_K`, `KEY_ENTER`, `MOUSE_BUTTON_LEFT`, `JOY_BUTTON_B`. (Sin `KEY_Z`).
- `_read_button_x_down()`: `KEY_F`, `KEY_I`, `MOUSE_BUTTON_RIGHT`, `JOY_BUTTON_Y`. (Sin `KEY_C`).
- `cam_preset_prev_down`: `KEY_Z`, `JOY_BUTTON_DPAD_LEFT`.
- `cam_preset_next_down`: `KEY_C`, `JOY_BUTTON_DPAD_RIGHT`.

---

## 4. Estrategia de Pruebas y Mocks (Obligatorio)

### Pruebas Unitarias Automatizadas (`game/tests/unit/test_unified_control_profiles_and_menus.gd`)
1. **`test_input_adapter_key_mappings_no_collision`**:
   - Simular `KEY_Z`: verificar que activa `cam_preset_prev` y NO activa `button_a`.
   - Simular `KEY_C`: verificar que activa `cam_preset_next` y NO activa `button_x`.
   - Simular `KEY_F`: verificar que activa `button_x` (Lift & Carry) y NO altera presets de cámara.
2. **`test_config_menu_adapter_disabled_rows`**:
   - Proveer filas con `disabled = true`: verificar que no mutan al emitir señales de ajuste y muestran estado visual apropiado.
3. **`test_hub_level_start_menu_integration`**:
   - Instanciar `HubLevel`: verificar existencia de `StartMenuCore`, apertura con `[ESC]` / `[Start]`, detención de auto physics step y texto de salida.
4. **`test_hub_town_prototype_start_menu_integration`**:
   - Instanciar `HubTownPrototype`: verificar que `[ESC]` no llama directamente a `change_scene` sino que abre el menú modal de configuración con texto `"Volver al Hub"`.
5. **`test_levels_return_to_hub_label_consistency`**:
   - Verificar que `TutorialLevel`, `ForestLevel` y `HubTownPrototype` contienen la opción con texto `"Volver al Hub"`.

---

## 5. Riesgos y Consideraciones Técnicas
- **Consumo de eventos de entrada**: Los métodos `_unhandled_input` deben asegurar que mientras el menú está abierto, los eventos de teclado y gamepad se consumen para evitar que el personaje salte o ataque de fondo.
- **Modo Editor `@tool`**: Proteger cualquier inicialización visual de menús con `if Engine.is_editor_hint(): return` para que no afecte la vista de diseño en el editor.
