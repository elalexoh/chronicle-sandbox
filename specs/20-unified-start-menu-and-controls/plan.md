# Plan Técnico: Unificación del Menú START, Controles y Magia entre Mapas

- **Spec Asociada**: `specs/20-unified-start-menu-and-controls/spec.md`
- **Fecha**: 2026-11-13

---

## 1. Arquitectura y Diseño de Solución

1. **Integración de `StartMenuCore` en `ForestLevel` (`forest_level.gd`)**:
   - Crear e inicializar `StartMenuCore` conectado a `_player.get_input_adapter()`, `_clavat_stats` e `_inventory_core`.
   - Implementar la ventana modal del Menú START (Backdrop oscurecido + Panel estilo Ring of Fates) idéntica a la del Tutorial.
   - En `_physics_process(delta)`:
     - Ejecutar `_player.get_input_adapter().poll_frame()`.
     - Invocar `_start_menu_core.step_menu()`.
     - Si el menú está abierto (`is_open()`), congelar el gameplay (física y movimiento del jugador) y pausar la simulación de tiempo.
   - Reemplazar la salida abrupta con `[Start]` o `[ESC]` en gameplay por la apertura del Menú START modal.

2. **Opciones Gráficas y Ambientales en `StartMenuCore` / Vista de Opciones**:
   - Extender la pestaña `[Opciones]` en `forest_level.gd`:
     - **Escala de Resolución (Pixelado)**: Ciclo de 1x a 8x interactivo.
     - **Colorimetría**: Ciclo entre presets 0 (Noon), 1 (Afternoon), 2 (Golden Hour) y 3 (Sunset).
     - **Intensidad de Viento**: Ciclo entre niveles 0 (Calma) a 4 (Vendaval).
     - **Estilo de Animación**: Toggle 15 FPS (NDS) vs 60 FPS.
     - **Salir al Selector de Escenas**: Carga limpia de `boot_selector.tscn`.
   - Añadir también la opción de "Salir al Selector de Escenas" en la pestaña `[Opciones]` de la Mazmorra Tutorial (`main.gd`), homogeneizando la salida en todo el juego.

3. **Modo Híbrido de Atajos Rápidos en Vivo**:
   - Mantener accesibles durante el gameplay libre en el Bosque:
     - `[Back]` / `[TAB]`: Alternar HUD detallado vs mínimo.
     - `[D-Pad ↑/↓]` / `[1-6]`: Ajuste de pixelado.
     - `[D-Pad ←/→]` / `[G]`: Ciclo de colorimetría.
     - `[R3]` / `[V]`: Ciclo de viento.

4. **Integración de Magia Básica (`MagicCasterCore`) en el Bosque**:
   - Instanciar `InventoryCore` con consumibles y magicites iniciales (`ensure_starter_consumables_for_testing()`).
   - Instanciar `MagicCasterCore` conectado a la entrada del jugador.
   - En `_physics_process`:
     - Invocar `_magic_caster_core.step_magic_system(delta, player_pos, facing_rad, _inventory_core)`.
     - Renderizar el anillo visual del *Target Ring* en el terreno del bosque cuando esté canalizando.
     - Al soltar `(X)` / `Shift`, emitir el feedback y consumir la esfera correspondiente.
     - Con `[RB]` / `[E]`, ciclar la magicite activa.

---

## 2. Archivos a Modificar / Crear

| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/ui/start_menu_core.gd` | **Modificar** | Añadir soporte para selección de opciones con ciclo izquierda/derecha o callbacks ambientales. |
| `game/levels/forest/forest_level.gd` | **Modificar** | Integrar `StartMenuCore`, `MagicCasterCore`, ventana modal START, target ring visual y opciones ambientales. |
| `game/src/scenes/main.gd` | **Modificar** | Añadir botón de "Salir al Selector de Escenas" en la pestaña Opciones del Menú START. |
| `game/tests/unit/test_forest_level.gd` | **Modificar** | Pruebas de integración del Menú START, opciones de entorno y casteo de magia en el bosque. |
| `docs/contexto_proyecto.md` | **Modificar** | Actualizar la base de conocimiento con la unificación de controles. |

---

## 3. Estrategia de Pruebas y Verificación
- Pruebas unitarias de integración en `test_forest_level.gd`:
  1. Apertura con botón Start / tecla ESC y pausa del mundo.
  2. Navegación por las 4 pestañas de Ring of Fates.
  3. Modificación de opciones de pixelado, colorimetría y viento desde el menú.
  4. Canalización de magia con botón (X) y ciclado con RB.
  5. Salida limpia al selector desde el menú.
- Pruebas existentes en `main.gd` y `test_start_menu_and_equipment.gd` conservadas al 100%.
- Validación total con `.\test.cmd` garantizando 0 errores y 125+ tests en verde.
