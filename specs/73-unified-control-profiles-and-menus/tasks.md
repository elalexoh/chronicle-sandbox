# Tareas: Unificación de Perfiles de Control y Menús en Todos los Mapas

- **Spec**: `specs/73-unified-control-profiles-and-menus/spec.md`
- **Plan**: `specs/73-unified-control-profiles-and-menus/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

---

## Fase 1: Desacoplamiento de Controles y Soporte en Menú
- [x] **T01**: Desacoplar `KEY_Z` y `KEY_C` en `GodotPlayerInputAdapter`, eliminando `KEY_Z` de ataque melee y reasignando Lift & Carry a la tecla `KEY_F` (junto con Clic Derecho e `I`), reservando `Z` y `C` exclusivamente para presets de cámara.
- [x] **T02**: Incorporar soporte de filas deshabilitadas (`disabled: bool`) en `GodotClassicConfigMenuAdapter` con renderizado de valor `[No disponible]`, atenuación visual y bloqueo reactivo de ajustes con mensaje amigable.
- [x] **T03**: Actualizar leyendas y cadenas formateadas de atajos contextuales en `InputDeviceCore` para reflejar `[F]` Levantar y `[Z/C]` Cámara.

## Fase 2: Unificación del Menú START en Todos los Niveles
- [x] **T04**: Integrar Menú START Modal (`GodotClassicConfigMenuAdapter` + `StartMenuCore`) en `HubLevel`, con apertura mediante `[ESC]` / `[Start]`, detención de físicas del jugador y opción de salida `"Salir al Selector"`.
- [x] **T05**: Integrar Menú START Modal en `HubTownPrototype`, reemplazando la salida abrupta al pulsar `[ESC]` / `[Start]` por la apertura del menú de configuración con la opción `"Volver al Hub"`.
- [x] **T06**: Estandarizar el catálogo de opciones en `TutorialLevel` y `ForestLevel` con soporte de filas deshabilitadas para opciones no compatibles con la escena y la etiqueta exacta `"Volver al Hub"`.
- [x] **T07**: Ajustar `AnimationShowroomLevel` para desacoplar `KEY_C` de "caminar en el sitio" (reasignando a tecla no conflictiva) y abrir menú/pausa ordenadamente con `[ESC]`.

## Fase 3: Pruebas Unitarias, Verificación y Documentación
- [x] **T08**: Crear suite de pruebas unitarias `game/tests/unit/test_unified_control_profiles_and_menus.gd` validando:
  - No colisión de `KEY_Z` (cámara vs ataque) y `KEY_C` (cámara vs lift).
  - Activación de Lift & Carry con `KEY_F`.
  - Bloqueo de mutaciones y renderizado en filas `disabled` del menú.
  - Integración y apertura del menú START en `HubLevel` y `HubTownPrototype`.
  - Paridad de etiqueta `"Volver al Hub"` en niveles secundarios.
- [x] **T09**: Ejecutar la suite completa de pruebas unitarias con `.\test.cmd` en verde y actualizar `docs/contexto_proyecto.md` (Matriz Canónica y registro de Spec 73).
