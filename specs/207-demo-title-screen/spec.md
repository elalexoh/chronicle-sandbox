# Especificación: Pantalla de Título en Modo Demo

- **ID**: `207-demo-title-screen`
- **Estado**: Borrador
- **Fecha**: 2026-12-13

## 1. Objetivo y Resumen
Implementar una **Pantalla de Título** (*Title Screen*) para el arranque del modo **Prod / Demo** (y accesible desde Dev para pruebas), que muestre únicamente el título del juego sobre un fondo oscuro con degradado, una etiqueta discreta de `"Demo técnica"` y versión en una esquina, y tres acciones principales: **Empezar partida**, **Opciones** y **Salir**.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Presentación visual limpia):** Mostrar únicamente el título `CoralBone` centrado sobre un fondo oscuro con degradado vertical/radial estilizado, y en una esquina (ej. inferior derecha o superior derecha) una etiqueta pequeña con `"Demo técnica"` y la versión del proyecto (`config/version`, ej. `v0.1.0`).
- **RN-02 (Acciones principales):** Tres opciones navegables con teclado (`W`/`S`, `Flechas`, `Enter`/`Espacio`), mando (`D-Pad`, `A`) y ratón:
  - **Empezar partida:** Inicia la transición hacia `poc_dungeon_level.tscn`.
  - **Opciones:** Abre el menú de configuración clásico (`GodotClassicConfigMenuAdapter` respaldado por `StartMenuCore` y sincronizado con `PlayerSessionCore`), excluyendo cualquier opción de "Volver al Hub" o "BootSelector".
  - **Salir:** Cierra el juego (`get_tree().quit()`).
- **RN-03 (Audio simple):** Reproducir SFX del catálogo actual al navegar, confirmar y cancelar, y opcionalmente un BGM simple o silencio limpio hasta entrar a la mazmorra (configurable por `@export`).
- **RN-04 (Flujo Prod/Demo vs Dev):**
  - `export_poc_dungeon.cmd` configurará `run/main_scene` apuntando a esta Pantalla de Título para los builds exportados de la demo.
  - En modo **Dev**, `boot_selector.tscn` se mantiene como selector de desarrollo, agregando un acceso directo para abrir la Pantalla de Título y probarla sin exportar.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Arranque de la Pantalla de Título en Modo Demo
- **Dado** que el juego inicia en `demo_title_screen.tscn`
- **Cuando** se muestra la pantalla
- **Entonces** se ve el título `CoralBone`, el degradado oscuro de fondo, la etiqueta pequeña `"Demo técnica · vX.Y.Z"` en una esquina y los botones `Empezar partida`, `Opciones` y `Salir`.

### Escenario 2: Abrir y cerrar Opciones sin regresar al Hub
- **Dado** que el jugador está en la Pantalla de Título
- **Cuando** selecciona `Opciones`
- **Entonces** se abre el menú de configuración clásico con las opciones globales (volumen, 15/60 FPS, cámara, controles), sin opción de volver al Hub, y al cerrar regresa a la Pantalla de Título conservando los cambios en `PlayerSessionCore`.

### Escenario 3: Empezar partida y Salir
- **Dado** que el jugador selecciona `Empezar partida`
- **Cuando** confirma la acción
- **Entonces** transiciona a `poc_dungeon_level.tscn`.
- **Y** si selecciona `Salir`, cierra la aplicación limpiamente.

## 4. Casos Borde y Manejo de Errores
- Si el usuario pulsa `Esc` o `B` en la raíz de la Pantalla de Título, no debe cerrar la aplicación abruptamente ni quedar sin foco; `Esc`/`B` solo cierra el submenú de `Opciones` cuando está abierto.
- El foco de teclado/mando debe mantenerse siempre sobre un botón válido al cerrar `Opciones`.

## 5. Fuera de Alcance (Out of Scope)
- Escena 3D animada de fondo o cinemática de introducción.
- Sistema de ranuras de guardado / continuar partida.
