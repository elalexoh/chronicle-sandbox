# Especificación: Unificación de Perfiles de Control (Teclado + Ratón) y Menús en Todos los Mapas

- **ID**: `73-unified-control-profiles-and-menus`
- **Estado**: Completado
- **Fecha**: 2026-11-16

## 1. Objetivo y Resumen
Resolver la fragmentación y conflictos de controles entre niveles (`hub_level`, `forest_level`, `tutorial_level`, `hub_town_prototype`, `animation_showroom_level`) y estandarizar la experiencia de entrada unificada tanto en Gamepad como en Teclado + Ratón:
1. Reasignar **Lift & Carry a la tecla `[F]`** (y Clic Derecho), erradicando las colisiones de `KEY_Z` (antes ataque y cámara) y `KEY_C` (antes lift y cámara).
2. Unificar los atajos de cámara libre/presets en `[Z]` y `[C]` para teclado y `[D-Pad ◄/►]` para gamepad sin solapamientos.
3. Integrar el **Menú START Modal (`GodotClassicConfigMenuAdapter`)** en **todos los mapas** al presionar `[ESC]` o `[Start]` de mando, pausando al jugador de forma consistente.
4. Mostrar todas las opciones del menú de forma estandarizada en todos los mapas, pero renderizar como **deshabilitadas / no aplicables** aquellas que no correspondan a la escena (ej. Colorimetría o Viento en la Mazmorra Tutorial o Hub).
5. Estandarizar la opción de salida del menú con la etiqueta exacta: **"Volver al Hub"** (y en el Hub Central, "Salir al Selector").

---

## 2. Reglas de Negocio / Mecánicas

### RN-01: Mapeo Canónico de Teclado + Ratón
- **Movimiento**: `WASD` y Flechas de dirección.
- **Salto**: Tecla `[Espacio]`.
- **Ataque Melee**: `Clic Izquierdo`, `[J]`, `[K]`, `[Enter]`. Se remueve estrictamente `KEY_Z` de ataque para evitar colisiones.
- **Lift & Carry / Lanzar**: Tecla `[F]`, `Clic Derecho`, `[I]`. Se remueve estrictamente `KEY_C` de interacción de carga.
- **Canalización Mágica (Target Ring Hold)**: `[Shift]`, `[U]`.
- **Ciclo de Magicite / Hechizos**: Teclas `[E]`, `[R]` y rueda del ratón (`WHEEL_UP` / `WHEEL_DOWN`).
- **Anclaje de Anillo (Ring Lock)**: Teclas `[Q]`, `[Tab]`.
- **Interacción de Entorno (Pedestales / Portales / Altares / Diálogos)**: Tecla `[E]` y `[Enter]`.
- **Presets de Cámara Isométrica**: Tecla `[Z]` (Preset Anterior) y Tecla `[C]` (Preset Siguiente). En Showroom, la función de "caminar en el sitio" se migra a tecla no conflictiva (`[W]` o `[X]`).

### RN-02: Mapeo Canónico de Mando (Gamepad)
- **Movimiento**: Stick Izquierdo analógico con deadzone (0.15).
- **Salto**: Botón Sur (`(A)` en Xbox / Cruz en PS).
- **Ataque Melee**: Botón Este (`(B)` en Xbox / Círculo en PS).
- **Lift & Carry / Lanzar**: Botón Norte (`(Y)` en Xbox / Triángulo en PS).
- **Canalización Mágica (Target Ring Hold)**: Botón Oeste (`(X)` en Xbox / Cuadrado en PS).
- **Ciclo de Magicite**: Gatillo Superior Derecho `[RB]`.
- **Anclaje de Anillo (Ring Lock)**: Gatillo Superior Izquierdo `[LB]`.
- **Presets de Cámara**: `[D-Pad Izquierda]` (Preset Anterior) y `[D-Pad Derecha]` (Preset Siguiente) fuera de menús.
- **Interacción de Entorno**: Botones `(B)` y `(X)`.
- **Menú de Pausa / Configuración**: Botón `[Start]`.

### RN-03: Menú START Universal en Todos los Mapas
- El Menú Clásico de Configuración (`GodotClassicConfigMenuAdapter`) debe existir y responder a `[ESC]` / `[Start]` en:
  1. `HubLevel` (`res://levels/hub/hub_level.tscn`)
  2. `TutorialLevel` (`res://levels/tutorial/tutorial_level.tscn`)
  3. `ForestLevel` (`res://levels/forest/forest_level.tscn`)
  4. `HubTownPrototype` (`res://levels/hub_town_prototype/hub_town_prototype.tscn`)
  5. `AnimationShowroomLevel` (`res://src/scenes/showroom/animation_showroom_level.tscn`)
- Al abrirse el menú:
  - Se detiene el avance de físicas del jugador (`enable_auto_physics_step(false)` y `velocity = Vector3.ZERO`).
  - El D-Pad y Stick navegan exclusivamente por las filas del menú (arriba/abajo) y ajustan valores (izquierda/derecha).
  - El botón `(A)` / `[Enter]` activa/ajusta la opción.
  - El botón `(B)` / `[ESC]` cierra el menú y reanuda el control del jugador.

### RN-04: Opciones Deshabilitadas pero Visibles
- Si una opción de configuración no aplica a la escena activa (por ejemplo, *Colorimetría* o *Intensidad de Viento* en la Mazmorra Tutorial, Hub o Showroom):
  - La fila debe mostrarse visible en la tabla para mantener la estructura unificada 1:1.
  - Su estado visual debe reflejar deshabilitado (ej. texto de valor `[No disponible]` o `[No aplicable]` y color atenuado).
  - Al presionar izquierda/derecha o activar en dicha fila, el adaptador no muta nada y reporta un mensaje informativo amigable (ej. *"Esta opción solo está disponible en exteriores"*).

### RN-05: Acción de Salida "Volver al Hub"
- La última fila del Menú Clásico de Configuración debe presentar:
  - En niveles secundarios (`Tutorial`, `Forest`, `HubTownPrototype`, `Showroom`): **"Volver al Hub"** (activar ejecuta la transición segura hacia `hub_level.tscn`).
  - En el propio `HubLevel`: **"Salir al Título"** o **"Salir al Selector"** (activar ejecuta la transición hacia `boot_selector.tscn`).

---

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Lift & Carry exclusivo en Tecla F sin conflicto con Cámara C
- **Dado** que el jugador está en Teclado y frente a un objeto levantable (barril, llave de cristal)
- **Cuando** presiona la tecla `[F]` o `Clic Derecho`
- **Entonces** el personaje ejecuta la acción de levantar (Lift & Carry)
- **Y** cuando presiona la tecla `[C]`, la cámara cicla al siguiente preset sin intentar levantar ni atacar.

### Escenario 2: Separación de Ataque y Ciclo de Cámara en Tecla Z
- **Dado** que el jugador está en Teclado en cualquier mapa con combate activo
- **Cuando** presiona la tecla `[Z]`
- **Entonces** la cámara cicla al preset anterior y el personaje NO ejecuta ataque con espada.
- **Y** cuando presiona `Clic Izquierdo` o `[J]`, el personaje ejecuta el combo melee sin alterar la cámara.

### Escenario 3: Acceso al Menú START en Hub Central y Hub Town Prototype
- **Dado** que el jugador está en `HubLevel` o en `HubTownPrototype`
- **Cuando** presiona la tecla `[ESC]` o el botón `[Start]` del gamepad
- **Entonces** se despliega el menú modal de configuración con fondo oscurecido
- **Y** el jugador no puede moverse mientras el menú está abierto
- **Y** al presionar `[ESC]` o `(B)` de gamepad, el menú se cierra y el jugador recupera la movilidad.

### Escenario 4: Opciones Deshabilitadas en Escenas No Compatibles
- **Dado** que el jugador abre el menú de configuración en la Mazmorra Tutorial o en el Hub Central
- **Cuando** navega hasta la fila de "Colorimetría (Hora del Sol)" o "Intensidad del Viento"
- **Entonces** el valor se muestra como `[No disponible]`
- **Y** presionar izquierda/derecha no altera ningún valor ni produce errores.

### Escenario 5: Acción "Volver al Hub"
- **Dado** que el jugador está en el menú de configuración de `ForestLevel`, `TutorialLevel` o `HubTownPrototype`
- **Cuando** selecciona y activa la fila "Volver al Hub"
- **Entonces** se ejecuta la transición visual de pantalla (`ScreenTransitionCore`) y se carga la escena `hub_level.tscn`.

---

## 4. Casos Borde y Manejo de Errores
1. **Doble procesamiento de input**: Verificar que al abrir el menú START con `[Start]` o `[ESC]` no se propague la tecla como cancelación inmediata en el mismo frame.
2. **Detección en Caliente de Dispositivo**: Al cambiar entre teclado/ratón y mando, los footers y tooltips de todos los mapas deben actualizar sus leyendas inmediatamente vía `InputDeviceCore`.
3. **Escenas sin combate habilitado (Hub / Prototype)**: Si el jugador presiona botones de ataque o magia en zonas seguras, las entradas no deben generar excepciones ni estados rotos.

---

## 5. Fuera de Alcance (Out of Scope)
- Remapeo dinámico de teclas en tiempo de ejecución (custom keybindings remapping UI).
- Nuevos niveles o rediseño de arte de mapas existentes.
