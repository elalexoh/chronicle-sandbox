# Especificación: Independencia de Escala del HUD respecto al Pixelado 3D

- **ID**: `100-hud-pixel-scale-independence`
- **Estado**: Completado
- **Fecha**: 2026-11-20

## 1. Objetivo y Resumen
Evitar que los HUDs basados en `CanvasLayer` instanciados dinámicamente por entidades 3D (`GodotPlayerHealthHud` en `GodotPlayerController` y `GodotBossHealthBar` / `_reset_debug_layer` en `GodotWyvernBoss`) se escalen y pixelen cuando cambia el factor `stretch_shrink` del `SubViewportContainer` de la escena.

Al adjuntar dichos `CanvasLayer` fuera del `SubViewport` de renderizado 3D (en el nodo anfitrión externo de la escena), la interfaz del jugador y del jefe mantendrá un tamaño constante y nítido en resolución de ventana (`1280×720` con `canvas_items`), consistente con `HubHUD`, `ForestHUD`, `DebugHud` y el menú `START`.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Independencia del `SubViewport`)**: Todo HUD `CanvasLayer` creado por entidades 3D (`GodotPlayerHealthHud`, `GodotBossHealthBar`, `_reset_debug_layer`) debe adjuntarse fuera de cualquier `SubViewport` (y su `SubViewportContainer`) cuando la entidad resida dentro de un viewport de pixelado.
- **RN-02 (Tamaño Constante y Nítido)**: Cambiar `stretch_shrink` (`1x`, `2x`, `3x`, `4x`, `6x`, `8x`) en cualquier escena (`hub_level`, `forest_level`, `tutorial_level`, etc.) no debe alterar el tamaño en pantalla ni la nitidez de las barras VIT/PH del jugador ni de la barra de vida del Wyvern.
- **RN-03 (Fallback sin `SubViewport`)**: Si la entidad 3D no está dentro de un `SubViewport` (por ejemplo, en `hub_town_prototype` o en pruebas unitarias aisladas), el HUD se adjunta normalmente a la entidad sin errores.
- **RN-04 (Limpieza de Ciclo de Vida)**: Cuando la entidad 3D propietaria sale del árbol de escena (`_exit_tree`) o es liberada (`queue_free`), el `CanvasLayer` adjuntado externamente debe desvincularse y liberarse automáticamente sin dejar nodos huérfanos ni fugas de memoria.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Cambio de pixelado en escena con `SubViewportContainer`
- **Dado** un nivel con `SubViewportContainer` y `SubViewport` (ej. `HubLevel`, `ForestLevel` o `TutorialLevel`) que contiene a `PlayerCharacter` y/o `WyvernBoss`
- **Cuando** se cambia `stretch_shrink` entre `1`, `2`, `4` y `8`
- **Entonces** `GodotPlayerHealthHud` y `GodotBossHealthBar` tienen como ancestro un nodo fuera del `SubViewport` (no tienen ningún `SubViewport` intermedio distinto del `Window` raíz) y conservan su tamaño y nitidez en la resolución de ventana.

### Escenario 2: Entidad fuera de `SubViewport` (Fallback)
- **Dado** un `GodotPlayerController` o `GodotWyvernBoss` instanciado en una escena o test sin `SubViewportContainer`
- **Cuando** se inicializa su HUD
- **Entonces** el `CanvasLayer` se adjunta directamente a la entidad sin errores ni referencias nulas.

### Escenario 3: Limpieza al salir de escena
- **Dado** un `GodotPlayerController` o `GodotWyvernBoss` cuyo HUD fue adjuntado al nodo anfitrión externo fuera del `SubViewport`
- **Cuando** la entidad es removida del árbol o liberada
- **Entonces** su `CanvasLayer` asociado también se libera y no quedan nodos huérfanos en el anfitrión externo.

## 4. Casos Borde y Manejo de Errores
- `SubViewport` anidados: debe resolverse hasta salir del `SubViewportContainer` más externo que no sea la ventana raíz (`Window`).
- Entidad fuera del `SceneTree` al momento de `_ensure_*`: si aún no está en el árbol, hacer fallback seguro a `add_child` en la entidad o diferir/re-adjuntar al entrar en el árbol.
- Re-entrada al árbol tras limpieza: si la entidad vuelve a entrar al árbol, debe poder recrear su HUD limpiamente.

## 5. Fuera de Alcance (Out of Scope)
- Escalar dinámicamente elementos 3D en mundo (`Label3D`, números de daño flotantes 3D, etc.), los cuales pertenecen intencionalmente al espacio 3D del `SubViewport`.
- Modificar el diseño visual, colores o proporciones actuales de `GodotPlayerHealthHud` o `GodotBossHealthBar`.
