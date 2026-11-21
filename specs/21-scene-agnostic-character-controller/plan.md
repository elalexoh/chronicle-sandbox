# Plan Técnico: Controlador de Personaje y Magia Agnósticos a la Escena

- **Spec**: `specs/21-scene-agnostic-character-controller/spec.md`
- **Fecha**: 2026-11-13

## 1. Arquitectura Técnica y Responsabilidades

```mermaid
flowchart TD
    subgraph INPUT["Capa de Entrada Universal"]
        PIA["GodotPlayerInputAdapter"]
        PIA -->|Único poll_frame a 60Hz| PLC["PlayerLocomotionCore (Salto Space/JoyA)"]
        PIA -->|Confirmar A / Cancelar B| SMC["StartMenuCore (Menú Modal)"]
    end

    subgraph ACTOR["Actor / Jugador (GodotPlayerController)"]
        GPC["GodotPlayerController"]
        GPC --> PLC
        GPC --> MCC["MeleeCombatCore"]
        GPC --> CVC["CharacterVisualCore (Animación Stepped 15FPS)"]
    end

    subgraph MAGIC["Sistema de Magia Reutilizable"]
        MCORE["MagicCasterCore"]
        MVA["GodotMagicVisualAdapter (MagicFeedbackPort)"]
        MCORE -->|Posición y Elemento| MVA
        MVA -->|Haz de Luz + Anillo Giratorio| RING3D["Visual 3D (Cilindro + Torus)"]
        MVA -->|Soltar Hechizo| BURST3D["SpellBurstEffect (Pilar Elemental)"]
    end

    subgraph SCENES["Escenas Agnósticas"]
        MAIN["Tutorial (main.tscn)"]
        FOREST["Bosque (forest_level.tscn)"]
        FUTURE["Aldea / Mazmorras Futuras"]
        MAIN --> GPC
        MAIN --> MVA
        FOREST --> GPC
        FOREST --> MVA
        FUTURE --> GPC
        FUTURE --> MVA
    end
```

---

## 2. Archivos Afectados y Modificaciones

### 2.1 Adaptador de Entrada (`game/src/adapters/godot_player_input_adapter.gd`)
- **Restricción de Salto**: En `_read_button_b_down()`, eliminar `KEY_X` y conservar estrictamente `KEY_SPACE` y `JOY_BUTTON_A`.
- **Navegación de Menú Canónica**:
  - Separar explícitamente confirmación de menú (`JOY_BUTTON_A`, `KEY_ENTER`, `KEY_J`) de cancelación de menú (`JOY_BUTTON_B`, `KEY_ESCAPE`).
  - Agregar métodos en `PlayerInputPort`:
    - `is_menu_confirm_just_pressed() -> bool`
    - `is_menu_cancel_just_pressed() -> bool`
  - En `StartMenuCore`, actualizar `step_menu()` para usar `is_menu_cancel_just_pressed()` para cerrar y `is_menu_confirm_just_pressed()` para activar.

### 2.2 Adaptador Visual Universal de Magia (`game/src/adapters/godot_magic_visual_adapter.gd`)
- Nueva clase reusable que implementa `MagicFeedbackPort`.
- Construye y administra:
  - `active_ring`: Malla toroidal + cilindro translúcido vertical + `Label3D` informativo.
  - `locked_rings`: Hasta 3 anillos fijados para combinaciones de hechizos (*Spell Stacking*).
  - `spell_bursts`: Pilares de energía elemental temporales con desvanecimiento alfa al soltar el conjuro.
  - Función de actualización continua `sync_visuals(delta: float)` con rotación a 2.8 rad/s y sincronización de color elemental.

### 2.3 Nivel Bosque (`game/levels/forest/forest_level.gd`)
- Eliminar la llamada directa a `_player.get_input_adapter().poll_frame()` en `_physics_process` para erradicar el doble poll y desbloquear el salto inmediato.
- Conectar `GodotMagicVisualAdapter` como puerto de feedback de `_magic_caster_core` y vincularlo al mundo 3D del bosque.
- Pasar parámetros de cámara (`camera_relative_axes = true`, `camera_yaw_offset_rad`) a `_magic_caster_core.step_magic(...)`.

### 2.4 Mazmorra Tutorial (`game/src/scenes/main.gd`)
- Adaptar `GodotCombatArenaAdapter` para delegar o compartir la lógica de `GodotMagicVisualAdapter`, asegurando paridad visual y operativa 1:1.

---

## 3. Estrategia de Pruebas y Validación
1. **Pruebas Unitarias de Entrada y Menú**:
   - Probar que `KEY_SPACE` activa el salto y `KEY_X` ya no dispara salto.
   - Probar que `JOY_BUTTON_B` cierra el menú START sin activar opciones de resolución.
2. **Pruebas Unitarias de `GodotMagicVisualAdapter`**:
   - Validar instanciación limpia, render del haz de luz, rotación continua y ciclo de vida de los pilares de explosión mágica en modo headless.
3. **Pruebas de Integración en el Bosque (`test_forest_level.gd`)**:
   - Salto con `KEY_SPACE` produce elevación vertical inmediata (`velocity.y > 0`).
   - Canalización de magia genera haz y rotación de anillo en la orientación de la cámara.
   - Cierre de menú con `JOY_BUTTON_B` o `ESC` no altera pixelado.
4. **Validación Global**:
   - Ejecución de `.\test.cmd`: 100% de pruebas en verde (0 fallos).
