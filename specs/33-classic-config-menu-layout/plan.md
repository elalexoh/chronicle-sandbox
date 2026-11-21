# Plan Técnico 33: Maquetación Clásica del Menú de Configuración (Classic Config Menu Layout)

## 1. Arquitectura y Enfoque Técnico
Para garantizar la regla de **Comportamiento y Mecánicas Agnósticas a la Escena**, encapsularemos la construcción, maquetación, estilizado visual retro e interacción de la tabla en un adaptador reusable de UI:
`game/src/adapters/ui/godot_classic_config_menu_adapter.gd`.

Este adaptador:
1. Conecta con `StartMenuCore` y `InputDeviceCore` de forma desacoplada.
2. Construye programáticamente el árbol visual con controles de Godot 4:
   - `PanelContainer` con `StyleBoxFlat` (fondo gris/azul pizarra, bordes redondeados y doble borde perimetral).
   - Cabecera con `HBoxContainer` conteniendo la línea decorativa `— CONFIG ——————` y la píldora/badge `[ Config ]`.
   - Área central con `VBoxContainer` de filas reticulares. Cada fila consta de un `PanelContainer` o `HBoxContainer` con dos columnas:
     - Columna Izquierda: `Label` con el nombre de la opción (ancho fijo, ej. 280px).
     - Separador Vertical: `VSeparator` estilizado en gris claro/metálico.
     - Columna Derecha: `HBoxContainer` de carrusel con botón izquierdo `◀`, `Label` de valor centrado (ancho fijo para alineación precisa) y botón derecho `▶`.
     - Separador Horizontal: `HSeparator` sutil entre filas.
   - Resaltado reactivo: La fila seleccionada recibe un fondo `StyleBoxFlat` translúcido con borde sutil y texto en amarillo/dorado o blanco de alto contraste; las filas inactivas muestran fondo transparente y texto gris plata suave.
3. Permite navegación intuitiva por teclado, gamepad y ratón sin puntero de mano.

---

## 2. Archivos Afectados

### 2.1 Componentes Nuevos
- `game/src/adapters/ui/godot_classic_config_menu_adapter.gd`: Adaptador UI del Menú de Configuración Clásico JRPG.
- `game/tests/unit/test_classic_config_menu_adapter.gd`: Suite de pruebas unitarias verificando inicialización, recuento de filas, navegación, resaltado de fila y emisión de eventos.

### 2.2 Componentes Modificados
- `game/src/core/ui/start_menu_core.gd`:
  - Asegurar que la pestaña activa por defecto al abrir el menú sea `TAB_OPTIONS`.
  - Soportar ajuste horizontal en todas las opciones configurables mediante `custom_option_adjusted`.
- `game/levels/forest/forest_level.gd`:
  - Sustituir la antigua construcción manual de pestañas y botones por una instancia de `GodotClassicConfigMenuAdapter`.
  - Conectar los eventos de ajuste y activación a los métodos de nivel existentes.
- `game/src/scenes/main.gd`:
  - Adoptar `GodotClassicConfigMenuAdapter` garantizando paridad entre niveles.
- `game/tests/unit/test_forest_level.gd`:
  - Actualizar o verificar compatibilidad de tests de Start Menu existentes.
- `docs/contexto_proyecto.md`:
  - Actualizar la Matriz Canónica y Grafo de Módulos con la nueva ruta de UI.

---

## 3. Estrategia de Pruebas y Verificación
1. **Pruebas Unitarias (`test_classic_config_menu_adapter.gd`)**:
   - Verificar que el adaptador instancia correctamente los 10 elementos configurables.
   - Verificar la estructura de 2 columnas con separador vertical por cada fila.
   - Probar que `set_cursor_index` actualiza el estilo visual de la fila seleccionada.
   - Probar que las señales `option_adjusted` y `option_activated` se emiten al accionar las flechas o presionar confirmar.
   - Probar que no existen sprites ni nodos de puntero de mano.
2. **Pruebas de Integración con Niveles (`test_forest_level.gd`)**:
   - Verificar que al pulsar `ESC`/`Start`, el menú modal se abre directamente en la configuración clásica.
   - Comprobar que los ajustes de pixelado, colorimetría, viento y glifo responden perfectamente.
3. **Validación Headless (`.\test.cmd`)**:
   - 100% de la suite de pruebas pasando sin fallos ni regresiones.
