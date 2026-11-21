# Especificación: Modos de Visibilidad y Anti-Oclusión del Glifo Mágico sobre Vegetación

- **ID**: `32-magic-glyph-visibility-modes`
- **Estado**: Completado
- **Fecha**: 2026-11-13

## 1. Objetivo y Resumen
Resolver el problema de oclusión del glifo mágico (`Target Ring` y `PlayerAuraGlyph`) provocado por la hierba alta en el nivel de bosque (`0.3m - 0.5m` de altura).
Implementar las 4 propuestas de visibilidad (Rayos X / No-Depth-Test, Disco Rúnico Levitante, Haz de Luz Vertical FFCC y Aplastamiento Mágico de Grama), más un modo combinado (`ALL_COMBINED`), permitiendo su selección interactiva y en tiempo real desde la pestaña de **[Opciones]** del Menú Principal `START`.

---

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Modos de Visibilidad Disponibles)**:
  - `0: OVERLAY` ("Rayos X / Encima"): Desactiva prueba de profundidad (`no_depth_test = true`, `render_priority = 10`) para que el glifo se dibuje siempre por encima de cualquier brizna de hierba.
  - `1: LEVITATING` ("Disco Levitante"): Eleva el glifo sobre la punta de la vegetación (`Y = 0.35m`) con una suave pulsación senoidal en el eje Y (`sin(t * 3.0) * 0.04m`).
  - `2: LIGHT_BEAM` ("Haz Vertical FFCC"): Activa una columna cilíndrica de luz translúcida vertical (`height = 2.5m`) que emerge del glifo y atraviesa cualquier densidad de follaje, réplica fiel de FFCC DS.
  - `3: GRASS_FLATTEN` ("Aplastamiento de Grama"): Comunica al shader de hierba (`grass_billboard.gdshader`) la posición y radio del anillo para aplastar y desviar radialmente las briznas hacia afuera donde se pose el glifo.
  - `4: ALL_COMBINED` ("Todo Activado"): Activa de manera conjunta la elevación levitante, el haz de luz vertical, el aplastamiento de grama y el renderizado sin oclusión.
- **RN-02 (Conmutación en el Menú de Configuración)**:
  - La pestaña de `[Opciones]` del Menú START expone la opción interactiva:
    `Visibilidad del Glifo: ◀ [Nombre del Modo] ▶`
  - Permite ciclar cíclicamente entre los 5 modos tanto con teclado (Flechas / Enter) como con mando (D-Pad Izquierda/Derecha y botón A).
- **RN-03 (Desacoplamiento y Compatibilidad Headless)**:
  - El sistema de visibilidad debe estar completamente soportado en `GodotMagicVisualAdapter` y `ForestLevel`.
  - La suite de pruebas debe validar cada modo de forma aislada sin fallos ni leaks.

---

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Conmutación de Modo de Visibilidad
- **Dado** que el jugador está en el nivel de bosque y abre el Menú START en la pestaña [Opciones].
- **Cuando** activa o ajusta la opción "Visibilidad del Glifo".
- **Entonces** el modo cambia inmediatamente entre `OVERLAY`, `LEVITATING`, `LIGHT_BEAM`, `GRASS_FLATTEN` y `ALL_COMBINED`.
- **Y** se actualiza el mensaje de estado en el footer del menú.

### Escenario 2: Modo OVERLAY / Rayos X
- **Dado** que el modo está configurado en `OVERLAY`.
- **Cuando** el jugador canaliza magia.
- **Entonces** el `RetroVFXSprite3D` activa `no_depth_test = true` y `render_priority = 10`.

### Escenario 3: Modo LEVITATING
- **Dado** que el modo está configurado en `LEVITATING`.
- **Cuando** el Target Ring está activo.
- **Entonces** su elevación en Y oscila dinámicamente alrededor de `0.35m`.

### Escenario 4: Modo GRASS_FLATTEN
- **Dado** que el modo está configurado en `GRASS_FLATTEN` o `ALL_COMBINED`.
- **Cuando** el Target Ring se desplaza por el bosque.
- **Entonces** el shader de hierba recibe la posición y radio del anillo, con `u_flatten_strength = 1.0`.

---

## 4. Casos Borde y Manejo de Errores
- Si el Target Ring no está activo o se cancela la magia, `u_flatten_strength` debe restablecerse a `0.0` para que la hierba vuelva a su forma natural.
- En escenas sin shader de hierba (ej. la Mazmorra Tutorial de piedra), el adaptador debe operar sin crashear ignorando los parámetros de vegetación.

---

## 5. Fuera de Alcance
- Deformación física permanente de la malla del terreno.
