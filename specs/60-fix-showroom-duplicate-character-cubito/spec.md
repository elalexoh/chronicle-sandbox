# Especificación: Eliminación del Cubito Duplicado en el Showroom de Animaciones

- **ID**: `60-fix-showroom-duplicate-character-cubito`
- **Estado**: Aprobado
- **Fecha**: 2026-11-15

---

## 1. Problema y Causa Raíz

### Problema
En el Showroom de Animaciones ([animation_showroom_level.tscn](file:///e:/www/Deeply/clone-ffcc/game/src/scenes/showroom/animation_showroom_level.tscn)), al visualizar cualquier modelo (como Durazno o Annia), el "cubito" (`KenneyCharacterGLB` / modelo por defecto) aparece superpuesto en la misma posición `(0, 0, 0)`, renderizándose ambos personajes simultáneamente uno dentro del otro.

### Causa Raíz Identificada
1. **Doble invocación de `setup()` en `GodotPlayerController`**:
   - Cuando la escena `.tscn` se instancia, el nodo hijo `ShowroomPlayer` (`GodotPlayerController`) ejecuta automáticamente su ciclo `_ready()`, el cual ejecuta:
     ```gdscript
     if _locomotion_core == null:
         setup(null, 1.4, 0.35)
     ```
     Esto construye un primer `VisualPivot` con el modelo por defecto de `CharacterVisualConfig` (`kenney_character.glb`, el cubito).
   - Seguidamente, `AnimationShowroomLevel._ready()` llama a `_setup_player()`, el cual volvía a ejecutar:
     ```gdscript
     _player.setup(null, 1.2, 0.35)
     ```
2. **Falta de Idempotencia y Limpieza en `_build_character_nodes`**:
   - `_build_character_nodes()` no verificaba si ya existía un `VisualPivot` o `CollisionShape3D` en `GodotPlayerController`. Creaba ciegamente un segundo `VisualPivot` y lo añadía con `add_child()`.
   - El primer `VisualPivot` quedaba huérfano pero visible con el cubito de Kenney en `(0, 0, 0)`, mientras que el segundo `VisualPivot` recibía a Durazno, generando la superposición visual de dos avatares simultáneos.
3. **Omisión de `character_model_path` en `setup()`**:
   - `setup()` inicializaba `_visual_config = CharacterVisualConfig.new()` con el path hardcodeado a `kenney_character.glb`, sin respetar el `@export var character_model_path` asignado en el Inspector o escena `.tscn`.

---

## 2. Requerimientos Funcionales y Reglas de Negocio

- **RN-01 (Idempotencia Estricta en `GodotPlayerController.setup()`)**:
  - `setup()` debe ser completamente idempotente: si `_visual_pivot` o `CollisionShape3D` ya existen como hijos del controlador, deben reutilizarse o limpiarse explícitamente antes de volver a construirse.
  - No debe crearse más de un `VisualPivot` ni colisionadores duplicados bajo ninguna circunstancia.
- **RN-02 (Respeto de `character_model_path` en `setup()`)**:
  - Al inicializar `_visual_config` en `setup()`, si `character_model_path != ""` y dicho archivo existe en disco, debe asignarse inmediatamente a `_visual_config.model_resource_path`.
- **RN-03 (Protección en `AnimationShowroomLevel._setup_player()`)**:
  - `AnimationShowroomLevel` no debe re-ejecutar `_player.setup()` si el jugador ya está configurado. Solo debe ajustar las banderas de bloqueo (`lock_horizontal_movement = true`) y sincronizar el modelo deseado (`switch_model()`).
- **RN-04 (Cero Superposición Visual en Showroom y Niveles)**:
  - Solo el modelo activo seleccionado en el catálogo de humanoides (índice actual de `HUMANOID_MODELS`) debe estar presente y visible en el árbol de nodos de `VisualPivot`.
  - Al cambiar de modelo con `[TAB]`, el modelo anterior debe eliminarse por completo sin dejar mallas fantasma en el Viewport.

---

## 3. Criterios de Aceptación (BDD)

### Escenario 1: Apertura del Showroom sin Modelos Duplicados
- **Dado** que se carga `res://src/scenes/showroom/animation_showroom_level.tscn`.
- **Cuando** se inspecciona el nodo `ShowroomPlayer`.
- **Entonces** debe existir exactamente UN solo hijo llamado `VisualPivot`.
- **Y** bajo `VisualPivot/ClavatCharacterModel` solo debe existir el modelo configurado (`DuraznoCharacter`), sin presencia de `KenneyCharacterGLB`.

### Escenario 2: Cambio Cíclico de Modelos en Showroom
- **Dado** el Showroom en ejecución con Durazno activo.
- **Cuando** se presiona `[TAB]` para ciclar al siguiente modelo (Kenney, Annia, KayKit Knight, etc.).
- **Entonces** el modelo anterior desaparece y el nuevo modelo se renderiza en solitario en el centro `(0, 0, 0)` sin residuos del modelo anterior.

---

## 4. Fuera de Alcance
- Modificar el sistema de shaders retro o la cinemática de órbita de cámara.
- Cambiar la escala de los modelos ya calibrados.
