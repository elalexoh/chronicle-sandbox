# Tareas 33: Maquetación Clásica del Menú de Configuración (Classic Config Menu Layout)

- [x] Tarea 1: Ajustar `StartMenuCore` para modo de configuración directa sin pestañas
  - Abrir por defecto en `TAB_OPTIONS`.
  - Asegurar que `is_menu_left_just_pressed()` y `is_menu_right_just_pressed()` emitan `custom_option_adjusted` para cualquier opción seleccionada.

- [x] Tarea 2: Implementar el adaptador UI `GodotClassicConfigMenuAdapter`
  - Crear `game/src/adapters/ui/godot_classic_config_menu_adapter.gd`.
  - Maquetar el marco retro de alta fidelidad: bordes redondeados, fondo pizarra, cabecera con línea `— CONFIG —————` y badge superior derecho `[ Config ]`.
  - Construir la tabla de 2 columnas con divisores verticales y horizontales.
  - Implementar carrusel `◀  Valor  ▶` alineado en la columna derecha.
  - Implementar resaltado de fila seleccionada sin puntero visual (no hand cursor).
  - Integrar footer dinámico con mensajes de acción y atajos de teclado/gamepad.

- [x] Tarea 3: Integrar `GodotClassicConfigMenuAdapter` en `forest_level.gd`
  - Reemplazar la construcción multipestaña por el adaptador de configuración clásico.
  - Conectar opciones con las funciones de ajuste en vivo (pixelado, presets de sol, viento, modos de glifo, etc.).
  - Mantener pausa de físicas del jugador mientras el menú está abierto.

- [x] Tarea 4: Integrar `GodotClassicConfigMenuAdapter` en `main.gd`
  - Reemplazar el menú modal legacy en la arena sandbox por el adaptador clásico unificado.

- [x] Tarea 5: Desarrollar pruebas unitarias y verificar regresiones
  - Crear `game/tests/unit/test_classic_config_menu_adapter.gd`.
  - Ejecutar la suite completa mediante `.\test.cmd` y validar 100% de tests pasando en verde.

- [x] Tarea 6: Actualizar `docs/contexto_proyecto.md` y documentar cambios
  - Registrar el nuevo adaptador en la Matriz Canónica.
  - Marcar las tareas como completadas.
