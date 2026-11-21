# Plan Técnico: Orquestación Universal de Magia, VFX Idénticos entre Escenas, Orientación Dinámica al Glifo y Tutorial Infinito

- **Spec**: `specs/35-scene-agnostic-magic-vfx-and-targeting/spec.md`
- **Fase**: Fase 2 - SDD Plan

---

## 1. Arquitectura Técnica y Componentes Afectados

### 1.1 Centralización de `GodotMagicVisualAdapter`
- **Ubicación**: `game/src/adapters/godot_magic_visual_adapter.gd`.
- Actualmente, `GodotMagicVisualAdapter` extiende `RefCounted` y recibe un nodo padre (`Node3D`) para colgar los anillos, haces de luz y partículas.
- **Acción**:
  - En `main.gd` (`game/src/scenes/main.gd`):
    - Instanciar `_magic_visual_adapter = GodotMagicVisualAdapter.new(_arena_root if _arena_root != null else self)`.
    - Conectar los eventos de `MagicCasterCore` (`_magic_caster_core.magic_feedback_port` o delegar directamente en `_magic_visual_adapter`).
    - En `_physics_process()`, sincronizar `_magic_visual_adapter.sync_active_ring()` pasándole la posición del anillo, radio y estado de canalización.
    - Cuando se cambian escenarios con `_stage_loader`, limpiar anillos residuales con `_magic_visual_adapter.clear_all_visuals()`.

### 1.2 Encarado Corporal hacia el Glifo (`Face Target Ring`)
- **Ubicación**: `game/src/adapters/godot_player_controller.gd` y `game/src/core/locomotion/player_locomotion_core.gd`.
- **Lógica**:
  - En `godot_player_controller.gd`:
    - Si el personaje está canalizando magia (`holding_y` / `is_target_ring_stance` o `_magic_caster_core.is_channeling()`):
      - Si `_magic_caster_core.has_active_ring()`:
        - Obtener la posición del anillo: `var ring_pos: Vector3 = _magic_caster_core.get_active_ring_position()`.
        - Calcular el ángulo horizontal hacia el anillo:
          ```gdscript
          var diff: Vector3 = ring_pos - global_position
          var target_angle: float = atan2(diff.x, diff.z)
          _locomotion_core.set_facing_angle_rad(target_angle)
          ```
        - Aplicar la rotación al `_visual_pivot` (con giro instantáneo o suavizado según la configuración).
  - De esta forma, sin importar si el jugador juega en Teclado o Gamepad, y sin importar en qué escena se encuentre, el personaje siempre sigue visualmente el glifo.

### 1.3 Diferenciación Notoria de Modos de Visibilidad
- **Ubicación**: `game/src/adapters/godot_magic_visual_adapter.gd`.
- **Ajustes de Impacto Visual**:
  - **`OVERLAY`**: Decal y Torus con `no_depth_test = true`, `render_priority = 12`, color más saturado.
  - **`LEVITATING`**: Elevar la altura de flotación a `0.45m` (actualmente 0.35m) y aumentar la amplitud senoidal a `0.08m` para que el efecto de flotación sea inequívoco tanto en césped como en suelo de piedra.
  - **`LIGHT_BEAM`**: Aumentar la altura del cilindro de haz a `3.2m`, radio `1.1m`, con material luminoso aditivo (`emission_enabled = true`, `emission = Color(0.4, 0.7, 1.0)`, `emission_energy = 2.0`) para que la columna sea deslumbrante y visible desde cualquier ángulo de cámara.
  - **`ALL_COMBINED`**: Levita a 0.45m + haz luminoso de 3.2m + overlay sin oclusión.
- **Sincronización en Menú de Configuración de `main.gd`**:
  - Agregar la fila de `Visibilidad de Glifo` al menú clásico de `main.gd` conectado a `_magic_visual_adapter.cycle_visibility_mode()`.

### 1.4 Magia Infinita (`Infinite Magicite`)
- **Ubicación**: `game/src/core/magic/magic_caster_core.gd` e `game/src/core/combat/inventory_core.gd`.
- **Lógica**:
  - En `InventoryCore`:
    - Agregar propiedad `infinite_magicite: bool = true` (por defecto activado para el entorno de desarrollo y pruebas).
    - En `consume_magicite()`, si `infinite_magicite == true`, retornar `true` sin decrementar la cantidad del inventario (o asegurar que el conteo no baje de 99 / valor inicial).
  - En `main.gd` y `forest_level.gd`, configurar `_inventory_core.infinite_magicite = true`.

### 1.5 Bucle Infinito del Tutorial
- **Ubicación**: `game/src/scenes/main.gd`.
- **Lógica**:
  - En el método de transición de puertas de `main.gd`:
    - Cuando el jugador cruza la `NorthGate` del Stage 5 (`_tutorial_director.get_current_stage() == 5` o `is_last_stage()`):
      - En lugar de detenerse, reiniciar el director al Stage 1:
        ```gdscript
        _tutorial_director.jump_to_stage(1)
        _load_current_stage_geometry()
        ```
      - Ejecutar la transición de pantalla (`_screen_transition.transition(...)`) para una experiencia limpia y pulida.

---

## 2. Estrategia de Pruebas Automatizadas
- **Suite unitaria de Magia y Encarado**: `game/tests/unit/test_magic_target_ring.gd`:
  - Validar que al cambiar la posición del anillo durante la canalización, el ángulo de encarado del personaje apunta al centro del anillo.
  - Validar que con `infinite_magicite = true`, las llamadas a `consume_magicite` no reducen el total de esferas a cero.
- **Suite unitaria del Tutorial**: `game/tests/unit/test_tutorial_main_scene.gd`:
  - Validar que `main.gd` tiene `GodotMagicVisualAdapter` activo y el menú incluye la opción de visibilidad del glifo.
  - Validar que al completar el último stage, se reinicia el bucle al Stage 1.
- **Suite completa**: Ejecución de `.\test.cmd` (184+ tests pasando en verde).
