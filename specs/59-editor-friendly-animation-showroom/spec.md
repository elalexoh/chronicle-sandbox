# Especificación: Showroom de Animaciones Editable en Editor (Editor-First & Designer-Friendly)

- **ID**: `59-editor-friendly-animation-showroom`
- **Estado**: Aprobado
- **Fecha**: 2026-11-15

## 1. Objetivo y Resumen
Convertir el Showroom de Animaciones ([animation_showroom_level.tscn](file:///e:/www/Deeply/clone-ffcc/game/src/scenes/showroom/animation_showroom_level.tscn)) de una escena vacía generada por código en tiempo de ejecución (`_ready()`) a una **escena 100% visual, explícita y editable en el Editor 3D de Godot**, cumpliendo la regla fundamental de **Editor-First & Designer-Friendly Architecture** de [AGENTS.md](file:///e:/www/Deeply/clone-ffcc/.agents/AGENTS.md).

Al abrir la escena en Godot, el diseñador debe ver inmediatamente en el viewport 3D la plataforma circular de pradera, la iluminación solar, el entorno y el avatar de Durazno en tiempo de diseño (`@tool` / Live Preview), pudiendo ajustar parámetros estéticos en el Inspector sin tocar código fuente.

---

## 2. Reglas de Negocio y Requerimientos

- **RN-01 (Escena .tscn Explícita con Árbol de Nodos 3D)**:
  - Eliminar la creación imperativa de nodos en `_setup_environment()`, `_setup_player()` y `_setup_camera()` dentro de `_ready()`.
  - La escena `.tscn` debe declarar explícitamente sus nodos hijos:
    - `WorldEnvironment`: Entorno con ProceduralSkyMaterial.
    - `DirectionalLight3D` (`ShowroomSun`): Sol con rotación y sombras activas.
    - `MeshInstance3D` (`ShowroomPlatform`): Malla cilíndrica de radio 6.0m y altura 0.4m con material verde pradera.
    - `StaticBody3D` (`PlatformStaticBody`): Colisionador cilíndrico en $Y = 0.0$.
    - `ShowroomPlayer` (`GodotPlayerController`): Instancia del personaje configurada con `Durazno_Walking.fbx` y anclada al centro.
    - `Camera3D` (`ShowroomOrbitCamera`): Cámara 3D con pivote orbital.
    - `ShowroomHUD` (`CanvasLayer`): Controles de inspección (botones, slow-mo, pausa, walk).

- **RN-02 (Soporte @tool y Live Preview Reactivo)**:
  - El script `AnimationShowroomLevel` debe operar en modo `@tool`.
  - Los ciclos de física (`_process`, `_handle_gamepad_camera_input`, `move_and_slide`) deben protegerse con `if not Engine.is_editor_hint():` para evitar que la física se ejecute en el editor.
  - El modelo 3D de Durazno y la iluminación deben renderizarse visiblemente en el editor 3D de Godot sin necesidad de presionar Play.

- **RN-03 (Parámetros Expuestos en el Inspector `@export`)**:
  - Exponer propiedades organizadas en `@export_group`:
    - `@export_group("Platform")`: radio de plataforma (`platform_radius`), altura (`platform_height`), color de pradera (`platform_color`).
    - `@export_group("Lighting & Environment")`: energía de sol (`sun_energy`), color de sol (`sun_color`), energía ambiental (`ambient_energy`).
    - `@export_group("Player Model")`: modelo activo por defecto en showroom (`default_model_index`).
  - Setters reactivos que actualicen la malla y materiales inmediatamente en el viewport del editor.

- **RN-04 (Paridad Funcional 1:1 en Tiempo de Ejecución)**:
  - El showroom mantiene todas sus capacidades de prueba existentes:
    - Órbita 360° con ratón (clic derecho/izquierdo) y stick derecho.
    - Zoom con rueda de ratón y gatillos.
    - Ciclo de modelos humanoides con `[TAB]` / botón.
    - Botón y atajo `[W]` para alternar caminata continua con rebote armónico.
    - Tecla `[M]` para desbloquear/anclar traslación.
    - Control de tiempo (`[SPACE]` pausa, cámara lenta `0.25x`, retorno con `[ESC]`).

---

## 3. Escenarios y Criterios de Aceptación (BDD)

### Escenario 1: Apertura de Escena en el Editor de Godot
- **Dado** que se abre `res://src/scenes/showroom/animation_showroom_level.tscn` en Godot Engine.
- **Cuando** el usuario inspecciona el Viewport 3D en tiempo de diseño.
- **Entonces** debe visualizar la plataforma verde circular, la iluminación solar y el modelo de Durazno en el centro, sin requerir ejecutar el juego.

### Escenario 2: Ajuste Reactivo desde el Inspector
- **Dado** el nodo raíz `AnimationShowroomLevel` seleccionado en el editor.
- **Cuando** el diseñador modifica `platform_color` o `sun_energy` en el panel Inspector.
- **Entonces** el material de la plataforma o la intensidad del sol cambian inmediatamente en la vista 3D sin arrojar errores en la consola.

### Escenario 3: Ejecución y Pruebas en Runtime
- **Dado** que se inicia el Showroom en juego (`Play Scene` o selector de arranque `[3]`).
- **Cuando** se interactúa con la cámara orbital, el botón `[W]` de caminar o `[TAB]` de cambio de modelo.
- **Entonces** todos los sistemas responden de forma idéntica a la especificación previa con 100% de paridad funcional.

---

## 4. Casos Borde y Manejo de Errores
- **Protección contra ejecuciones en Editor (`Engine.is_editor_hint()`)**: Evitar que el polling de input, creación duplicada de HUD o transformaciones orbitales alteren la escena guardada en disco mientras se diseña.
- **Referencias seguras a nodos hijos (`@onready` / `get_node_or_null`)**: Si un nodo hijo es renombrado o modificado, el script debe verificar nulidad con gracia para evitar cuelgues.

---

## 5. Fuera de Alcance
- Modificar el sistema de marcadores de mazmorras (`StageMapRoot`).
- Alterar la lógica del núcleo de combate o locomoción física.
