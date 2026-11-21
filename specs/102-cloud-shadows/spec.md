# Especificación: Sombras de Nubes en Movimiento sobre el Bosque

- **ID**: `102-cloud-shadows`
- **Estado**: Completado
- **Fecha**: 2026-11-19

## 1. Objetivo y Resumen
Añadir formas elevadas invisibles (`SHADOW_CASTING_SETTING_SHADOWS_ONLY`) sobre `forest_level` que proyecten sombras reales de la `DirectionalLight3D` imitando nubes a contraluz desplazándose suavemente por el plano horizontal (`XZ`).

Al usar proyectores reales de sombra (`Shadows-Only`), las nubes oscurecen de manera natural y unificada el suelo, las briznas de pasto, los árboles, las rocas y al personaje jugable, manteniendo el estilo retro NDS sin modificar los shaders existentes.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Proyección Real `Shadows-Only`)**:
  - Cada nube es un nodo 3D elevado (`GodotCloudShadowCaster`, `@tool`) con geometría orgánica/suavizada (ej. silueta lobulada o disco/elipsoide compuesto) configurada con `cast_shadow = SHADOW_CASTING_SETTING_SHADOWS_ONLY` para que sea completamente invisible a la cámara pero proyecte sombra real desde la `DirectionalLight3D`.
  - En el editor (`Engine.is_editor_hint()`), debe poder mostrar un *gizmo* wireframe/translúcido opcional para ubicar y escalar la nube fácilmente sin afectar el juego.
- **RN-02 (Deriva Continua y Envoltura / Wrap en el Plano)**:
  - Las nubes se desplazan suavemente en el plano `XZ` a velocidad configurable (`cloud_speed`).
  - Pueden seguir automáticamente la dirección del viento (`follow_wind_direction = true` usando `WindControllerCore` / `wind_direction`) o usar un ángulo manual (`cloud_direction_degrees`).
  - Al cruzar el límite del área del bosque (`cloud_wrap_extent`), la nube reaparece de forma continua por el lado opuesto (*toroidal wrap*) sin saltos bruscos visibles dentro del área jugable.
- **RN-03 (Núcleo Puro Testeable en Headless)**:
  - La matemática de movimiento, dirección (viento vs manual) y *wrap* toroidal en el plano `XZ` vive en `game/src/core/environment/cloud_shadow_core.gd` (`RefCounted`, 100% libre de `SceneTree` y `Node3D`).
- **RN-04 (Editor-First & Live Preview en `ForestLevel`)**:
  - `ForestLevel` expone `@export_group("Sombras de Nubes")` con:
    - `cloud_shadows_enabled: bool`
    - `cloud_speed: float`
    - `cloud_follow_wind: bool`
    - `cloud_direction_degrees: float`
    - `cloud_altitude_y: float`
    - `cloud_wrap_extent: float`
    - `cloud_global_scale: float`
  - Cada `GodotCloudShadowCaster` expone su forma/tamaño (`cloud_shape`: círculo, elipse, nube lobulada), `size_xz`, `speed_multiplier` y `show_editor_gizmo`.
- **RN-05 (Cero Interferencia con Gameplay y Colisiones)**:
  - Las mallas de nubes no tienen colisión física (`StaticBody3D` / `CollisionShape3D`) ni bloquean cámara, proyectiles o raycasts del jugador.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Proyección de sombra invisible sobre todo el bosque
- **Dado** `forest_level.tscn` con al menos un `GodotCloudShadowCaster` activo y `cloud_shadows_enabled = true`
- **Cuando** la `DirectionalLight3D` ilumina la escena
- **Entonces** la malla de la nube no es visible directamente en pantalla (`SHADOW_CASTING_SETTING_SHADOWS_ONLY`), pero proyecta su sombra sobre el suelo, pasto, árboles y personaje.

### Escenario 2: Deriva continua y wrap toroidal en el plano XZ
- **Dado** una nube en `(x, z)` dentro de `[-cloud_wrap_extent, +cloud_wrap_extent]` con velocidad `cloud_speed > 0`
- **Cuando** avanza el tiempo de simulación (`_process(delta)`)
- **Entonces** la nube se desplaza suavemente en la dirección activa y, al superar `+cloud_wrap_extent`, envuelve su posición hacia `-cloud_wrap_extent` de forma determinista.

### Escenario 3: Dirección acoplada al viento o manual
- **Dado** `cloud_follow_wind = true` en `ForestLevel`
- **Cuando** cambia la dirección del viento global
- **Entonces** las nubes actualizan su vector de desplazamiento para coincidir con el viento; si `cloud_follow_wind = false`, usan `cloud_direction_degrees`.

### Escenario 4: Desactivación y control en Editor (`@tool`)
- **Dado** el nivel abierto en el editor de Godot
- **Cuando** el diseñador desactiva `cloud_shadows_enabled` o cambia `cloud_altitude_y` / `cloud_global_scale`
- **Entonces** todas las nubes actualizan su visibilidad, altura y escala inmediatamente en el visor 3D.

## 4. Casos Borde y Manejo de Errores
- **`cloud_wrap_extent <= 0.0`**: `CloudShadowCore` debe proteger contra módulo/división por cero (mínimo seguro o retorno sin wrap).
- **`cloud_speed == 0.0`**: Las nubes permanecen estáticas en su posición sin generar `NaN`.
- **Vector de dirección nulo**: Si la dirección de viento es `Vector2.ZERO`, hacer fallback seguro a `Vector2(1.0, 0.0)`.
- **Cero nubes en escena**: `ForestLevel` no debe fallar si no hay nodos `GodotCloudShadowCaster`.

## 5. Fuera de Alcance (Out of Scope)
- Nubes visibles en el cielo (ya cubiertas por `anime_sky_2d` / `ghibli_cloud_mesh`).
- Atenuación por opacidad variable mediante shader custom en las mallas (la intensidad de la sombra la gobierna `DirectionalLight3D` / luz ambiental del nivel).
- Extensión automática a otros niveles fuera de `forest_level`.
