# Plan Técnico: HUB Central 3D, Extracción Canónica de Tutorial y Unificación Universal de Cámara

- **Spec**: `specs/66-central-hub-and-tutorial-extraction/spec.md`
- **Estado**: Pendiente de Aprobación
- **Fecha**: 2026-11-15

---

## 1. Arquitectura de Módulos y Responsabilidades

```mermaid
flowchart TD
    subgraph SESSION["Sesión Global"]
        PSC["PlayerSessionCore (src/core/player/player_session_core.gd)"]
    end

    subgraph HUB["HUB Central 3D (levels/hub/)"]
        HL["HubLevel (hub_level.gd + hub_level.tscn)"]
        PED["Pedestal de Modelos 3D (Área de Interacción)"]
        PORT["Portales Físicos (Tutorial, Bosque, Inicio, Showroom)"]
        CAM_HUB["GodotFollowCameraAdapter (Perspectiva 32° FOV)"]
    end

    subgraph NIVELES["Niveles Jugables Canónicos (levels/)"]
        TL["TutorialLevel (levels/tutorial/tutorial_level.tscn)"]
        FL["ForestLevel (levels/forest/forest_level.tscn)"]
        IL["InicioLevel (levels/inicio/inicio_level.tscn)"]
        SL["AnimationShowroom (src/scenes/showroom/animation_showroom_level.tscn)"]
    end

    subgraph COMPAT["Capa de Compatibilidad"]
        MAIN["src/scenes/main.tscn (Redirect / Wrapper a TutorialLevel)"]
        BOOT["src/scenes/boot_selector.tscn (Opción 1: Entrar al HUB)"]
    end

    BOOT --> HL
    HL -->|Sincroniza Modelo| PSC
    PSC -->|Aplica Modelo Automático| TL
    PSC -->|Aplica Modelo Automático| FL
    PSC -->|Aplica Modelo Automático| IL
    HL -->|Viaje por Portales| TL
    HL -->|Viaje por Portales| FL
    HL -->|Viaje por Portales| IL
    HL -->|Viaje por Portales| SL
    TL -->|Regreso [ESC]| HL
    FL -->|Regreso [ESC]| HL
    IL -->|Regreso [ESC]| HL
    MAIN -.->|Carga Transparente| TL
```

---

## 2. Archivos Afectados y Nuevos

### Nuevos Archivos
1. `game/src/core/player/player_session_core.gd`:
   - Lógica pura `RefCounted` con persistencia en memoria del modelo seleccionado (`model_path`, `model_name`), escala de pixelado y preset de cámara.
   - Lista canónica de modelos disponibles: Durazno, Clavat Knight, Kenney Cubito, Annia Mixamo, Skeleton Warrior, Orc.
2. `game/levels/hub/hub_level.gd` y `game/levels/hub/hub_level.tscn`:
   - Escena 3D del HUB con suelo, iluminación cálida, shader retro NDS, pedestal interactivo con previsualización 3D y portales hacia los niveles.
3. `game/levels/tutorial/tutorial_level.gd` y `game/levels/tutorial/tutorial_level.tscn`:
   - Escena canónica que orquesta los 5 stages modulares con `SubViewportContainer` y `GodotFollowCameraAdapter`.
4. `game/tests/unit/test_player_session_core.gd`:
   - Pruebas unitarias de persistencia, ciclado de modelos y valores por defecto.
5. `game/tests/unit/test_central_hub_level.gd`:
   - Pruebas unitarias del HUB, interacción con el pedestal y portales de salida.

### Archivos Modificados
1. `game/src/adapters/camera/godot_follow_camera_adapter.gd`:
   - Forzar `camera_node.projection = Camera3D.PROJECTION_PERSPECTIVE` de forma inmutable para erradicar cualquier cámara ortogonal residual.
2. `game/levels/forest/forest_level.tscn` y `forest_level.gd`:
   - Eliminar `projection = 1` y `size = 12.0` de su `Camera3D` interna.
   - Integrar consulta inicial a `PlayerSessionCore.get_selected_model_path()` en `_ready()`.
3. `game/levels/inicio/inicio_level.gd`:
   - Consultar `PlayerSessionCore.get_selected_model_path()` en `_ready()`.
4. `game/src/scenes/main.tscn` y `main.gd`:
   - Convertir en escena puente que delega o carga `TutorialLevel` para preservar compatibilidad con toda la suite existente.
5. `game/src/scenes/boot_selector.gd` y `boot_selector.tscn`:
   - Añadir acceso al HUB Central como opción principal destacada.

---

## 3. Estrategia de Pruebas y Verificación

- **Headless Unit Tests con `.\test.cmd`**:
  - `test_player_session_core.gd`: Validar selección, ciclo de modelos y persistencia en memoria.
  - `test_central_hub_level.gd`: Validar instanciación, nodos de portales, interacción con pedestal y cámara universal.
  - `test_dpad_camera_shortcuts.gd`, `test_forest_level.gd`, `test_inicio_level.gd`: Asegurar que todas las pruebas existentes de cámara y niveles sigan pasando al 100% en verde (mínimo 315 pruebas).
- **Clean CLI**: Únicamente ejecutar `.\test.cmd` y scripts de estado simples.
