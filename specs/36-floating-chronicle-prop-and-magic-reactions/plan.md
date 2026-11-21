# Plan Técnico: Crónica Mística Flotante, Luciérnagas y Reacción Elemental a la Magia

- **Spec**: `specs/36-floating-chronicle-prop-and-magic-reactions/spec.md`
- **Fase**: Fase 2 - SDD Plan

---

## 1. Arquitectura Técnica y Componentes

### 1.1 Núcleo Desacoplado: `ChronicleCore` (`game/src/core/props/chronicle_core.gd`)
- Clase pura `RefCounted` independiente de nodos de Godot:
  - Gestiona el elemento activo actual (por defecto `"NONE"` o `"GOLD"`).
  - Almacena y calcula el tiempo de flotación senoidal y el ángulo de rotación continuo:
    $$\Delta \text{yaw} = \omega \cdot \Delta t$$
    $$Y_{\text{offset}} = A \cdot \sin(\text{accumulator} \cdot f \cdot 2\pi)$$
  - Expone el método `apply_magic_hit(element: String) -> Dictionary`:
    - Cambia el elemento activo.
    - Resuelve el color elemental correspondiente usando la paleta canónica del juego.
    - Genera el nombre del evento de resonancia para retroalimentación visual (ej. *"¡Resonancia Ígnea!"*).

### 1.2 Adaptador de Escena y Vista 3D: `GodotChronicleProp` (`game/src/adapters/props/godot_chronicle_prop.gd`)
- Extiende `Node3D` con modo `@tool`:
  - Carga e instancia `game/assets/models/props/deeply_chronicle.glb`.
  - Agrega un `CPUParticles3D` (compatible 100% con modo headless y renderers de baja gama) simulando las luciérnagas:
    - Forma de emisión esférica (`emission_shape = EMISSION_SHAPE_SPHERE`, radio `1.2m`).
    - Gravedad levemente negativa o turbulencia orbital.
    - Material con `shading_mode = SHADING_MODE_UNSHADED`, `blend_mode = BLEND_MODE_ADD`.
  - Agrega un `Area3D` con `CollisionShape3D` para detectar impactos de proyectiles o detonaciones de área mágica (`CombatTargetCore` o conexión con `CombatResolverCore`).
  - `@export` organizados en el Inspector:
    - `@export_group("Movimiento y Flotación")`: `hover_height` (por defecto `1.2m`), `hover_amplitude` (`0.12m`), `hover_speed` (`2.5 rad/s`), `spin_speed` (`1.5 rad/s`).
    - `@export_group("Luciérnagas")`: `firefly_count` (`16`), `firefly_radius` (`1.2m`), `firefly_size` (`0.06m`).
    - `@export_group("Color Elemental")`: `current_element` (Enum / String), `glow_intensity` (`1.5`).

### 1.3 Integración con el Sistema de Combate y Magia
- En `CombatResolverCore` / `GodotCombatArenaAdapter` / `ForestLevel`:
  - Al detonar un hechizo con `on_spell_cast()`, se evalúan los objetivos dentro del radio del hechizo.
  - Si la Crónica Mística está dentro del radio:
    - Se invoca `chronicle.receive_magic_impact(spell_element)`.
    - La crónica actualiza el color de su material y el color de las partículas de luciérnagas.
    - Genera un `Label3D` flotante con el texto de resonancia.

---

## 2. Archivos Afectados / Creados
1. `game/src/core/props/chronicle_core.gd` (Nuevo - Core puro).
2. `game/src/adapters/props/godot_chronicle_prop.gd` (Nuevo - Adaptador `@tool` con malla `.glb`, luciérnagas `CPUParticles3D` y reactividad).
3. `game/levels/forest/forest_level.gd` (Integración del prop en el claro del bosque).
4. `game/src/scenes/main.gd` (Integración del prop en la sala de magia del tutorial).
5. `game/tests/unit/test_chronicle_prop.gd` (Nueva suite de pruebas unitarias).

---

## 3. Estrategia de Pruebas Automatizadas
- `test_chronicle_core_hover_spin_and_elemental_resonance`:
  - Validar cálculos de oscilación y rotación a 60 Hz.
  - Validar transiciones de color para cada uno de los elementos (`FIRE`, `BLIZZARD`, `THUNDER`, `CURE`, `GRAVITY`, `HOLY`).
- `test_godot_chronicle_prop_instantiates_and_has_visual_nodes`:
  - Validar que carga la malla `deeply_chronicle.glb`, construye las partículas de luciérnagas y el área de colisión.
- `.\test.cmd`:
  - Ejecución completa sin regresiones en modo headless.
