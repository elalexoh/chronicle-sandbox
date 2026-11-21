# Especificación: Unificación del Menú START, Controles y Magia entre Mapas

- **ID**: `20-unified-start-menu-and-controls`
- **Estado**: Completado
- **Fecha**: 2026-11-13

## 1. Objetivo y Resumen
El objetivo de esta especificación es lograr una paridad y homogeneidad funcional total en el control del personaje y la interfaz de usuario en todos los niveles del juego (Nivel Bosque y Mazmorra Tutorial):
1. **Unificación del Menú START y Pausa**: Integrar `StartMenuCore` en el Nivel Bosque (`forest_level.gd`) con las 4 pestañas canónicas de *Ring of Fates* (`[Equipamiento]`, `[Inventario / Magicite]`, `[Estado (Clavat)]` y `[Opciones / Debug]`), deteniendo el paso del mundo al abrirse y centralizando la salida al selector inicial de escenas (`boot_selector.tscn`) como opción de menú, evitando salidas abruptas al presionar `[Start]`.
2. **Opciones Gráficas y Ambientales en el Menú**: Incorporar en la pestaña `[Opciones]` del Menú START los selectores interactivos de **Escala de Pixelado** (1x a 8x), **Preset de Colorimetría** (*Noon, Afternoon, Golden Hour, Sunset*) e **Intensidad de Viento** (*Calma, Brisa, Normal, Fuerte, Vendaval*), manteniendo a la vez el modo híbrido con atajos rápidos opcionales en vivo.
3. **Paridad Total de Acciones del Personaje (Magia en el Bosque)**: Integrar `MagicCasterCore` e `InventoryCore` en el Nivel Bosque para que los 4 botones faciales y los gatillos respondan con exactitud en ambos mapas:
   - `(A)` / `Espacio`: Salto
   - `(B)` / `J`: Ataque melee con combos
   - `(X)` / `Shift`: Magia y canalización de *Target Ring* en el prado
   - `(Y)` / `I`: Interacción / Lift
   - `[RB]` / `E`: Ciclar esfera de *Magicite* activa
   - `[Start]` / `ESC`: Abrir / Cerrar Menú de Pausa START
   - `[Back]` / `TAB`: Alternar telemetría y HUD detallado

---

## 2. Reglas de Negocio / Mecánicas

- **RN-01 (Menú START Modal en el Nivel Bosque)**:
  - `forest_level.gd` instancia y gobierna `StartMenuCore` conectado a `GodotPlayerInputAdapter`.
  - Al pulsar `[Start]` (en gamepad) o `[ESC] / [P]` (en teclado), el juego entra en pausa (se suspende el movimiento y física del jugador y el paso temporal de shaders de viento).
  - La ventana modal presenta las 4 pestañas de *Ring of Fates*, navegables con `[LB]/[RB]` (o `Q/E`), D-Pad/Flechas para mover el cursor, `(A)/Enter` para activar y `(B)/Start` para cerrar.

- **RN-02 (Controles de Entorno en START -> Opciones)**:
  - En la pestaña `[Opciones]`, además de las opciones de depuración y cámara, se muestran elementos interactivos para:
    - **Escala de Resolución**: `◀ 2x (Default) ▶` (ciclo interactivo entre 1x y 8x).
    - **Colorimetría (Hora del Sol)**: `◀ Noon (Sol a 65°) ▶` (ciclo interactivo entre presets 0..3).
    - **Intensidad del Viento**: `◀ Normal (0.40) ▶` (ciclo interactivo entre niveles 0..4).
    - **Volver al Selector de Escenas**: Botón para cambiar de escena a `res://src/scenes/boot_selector.tscn` de forma limpia.
  - Al modificar un valor en el menú, se actualiza inmediatamente el subsistema visual (GPU shader, luz solar o viewport) y se sincroniza el estado.

- **RN-03 (Modo Híbrido: Atajos Rápidos en Gameplay)**:
  - Se mantienen los atajos en caliente durante el juego libre:
    - `[D-Pad ↑/↓]` / `[1-6]`: Pixelado.
    - `[D-Pad ←/→]` / `[G]`: Ciclo de colorimetría.
    - `[R3]` / `[V]`: Ciclo de intensidad de viento.
    - `[Back]` / `[TAB]`: Alternar HUD detallado / compacto.

- **RN-04 (Magia Básica y Target Ring en el Bosque)**:
  - `forest_level.gd` instancia `InventoryCore` provisto de consumibles básicos (`ensure_starter_consumables_for_testing()`) y `MagicCasterCore`.
  - Al mantener pulsado `(X)` (Botón Oeste / Cuadrado / Shift / U), el personaje adopta la postura de casteo y proyecta el *Target Ring* en el terreno del bosque.
  - Al soltar el botón, se libera el proyectil/hechizo elemental correspondiente a la magicite seleccionada.
  - Al pulsar `[RB]` (o tecla `[E]`), se cicla la magicite seleccionada (Fire, Blizzard, Thunder, Cure, Clear).

---

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Apertura y Cierre de Menú START en el Bosque
- **Dado** que el jugador está en `forest_level.tscn` jugando normalmente,
- **Cuando** presiona `JOY_BUTTON_START` o la tecla `[ESC]`,
- **Entonces** se despliega la ventana modal del Menú START y se pausa el movimiento del Clavat,
- **Y** al presionar `JOY_BUTTON_B` o nuevamente `[Start]`, el menú se cierra y se reanuda la partida.

### Escenario 2: Modificación de Opciones Ambientales desde el Menú
- **Dado** que el Menú START está abierto en la pestaña `[Opciones]`,
- **Cuando** el usuario activa la opción de "Colorimetría",
- **Entonces** la luz solar y los shaders del bosque cambian al siguiente preset,
- **Y** la opción refleja el nuevo nombre del preset.

### Escenario 3: Activación de Magia (Target Ring) en el Bosque
- **Dado** que el jugador se encuentra en el Bosque en modo gameplay,
- **Cuando** mantiene presionado el botón de magia `(X)` / `Shift`,
- **Entonces** el jugador entra en estado de casteo y se visualiza el *Target Ring*,
- **Y** al presionar `[RB]` / `[E]`, la esfera activa cicla a la siguiente magicite.

---

## 4. Pruebas y Validación
- Pruebas unitarias de integración en `game/tests/unit/test_forest_level.gd` verificando:
  - Apertura, navegación y cierre del `StartMenuCore`.
  - Modificación de pixelado, color y viento desde la pestaña Opciones.
  - Presencia del sistema de magia (`MagicCasterCore`, `InventoryCore`) y canalización del *Target Ring*.
- Validación headless completa de toda la suite con `.\test.cmd` (125+ tests en verde).
