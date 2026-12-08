# Especificación: Color Elemental del Magic Ring, Toggle de Empuje de Cajas y Baldosas Interactuables

- **ID**: `188-magic-ring-color-push-toggle-and-tiles`
- **Estado**: Completado
- **Fecha**: 2026-12-08

## 1. Objetivo y Resumen
Mejorar la claridad visual, ergonomía de controles y diferenciación espacial de los elementos interactivos en mazmorras (`poc_dungeon` y cualquier nivel que use los adaptadores universales):
1. **Color Elemental en Magia + Aura Simplificada + Widget HUD**: El Target Ring móvil, los anillos fijados (Ring Lock), el aura bajo los pies de Durazno y el texto del widget HUD de magias reflejarán el color del elemento seleccionado (o un color especial cuando hay *Spell Stacking*), simplificando además el aura bajo los pies de Durazno.
2. **Empujar/Jalar Cajas en Modo Toggle (`E` / `Y`)**: Probar una interacción ergonómica en teclado y mando donde pulsar `E` (o botón equivalente en mando) bloquea/engancha al jugador con la caja para empujarla o jalarla al moverse, y volver a pulsar `E` lo libera.
3. **Fuentes de Nácar como Baldosa + Interacción `E`**: Transformar `GodotNacarFountain` en una baldosa plana rasante al suelo (distinguible de los receptores mágicos) que recarga al estar encima y pulsar `E`.
4. **Objeto de Reinicio de Cajas como Baldosa + Interacción `E`**: Transformar `ResetBoxesPoint` (actualmente solo texto flotante) en una baldosa física rasante al suelo que reinicia las cajas al estar encima y pulsar `E`.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Color Elemental y Fusión en Anillos y Aura)**:
  - El Target Ring móvil, los anillos fijados (Ring Lock) y el aura bajo los pies del jugador deben pintarse con el color del elemento del hechizo/magicite activo (`PYRA`, `CRIO`, `FULGOR`, `CEFIRO`, `VITA`, `GRAVITAS`, `LUMEN`), incluso cuando `explosion_style == PROTOTYPE_WHITE_AURA`.
  - Cuando existe *Spell Stacking* (1 o más anillos fijados combinados con el anillo activo), el anillo activo/fusión y la detonación usan un **color especial de fusión** (ej. violeta/magenta arcano `Color(0.88, 0.42, 1.0, 1.0)` o color específico del hechizo fusionado).
- **RN-02 (Simplificación del Aura Bajo los Pies)**:
  - Reemplazar o simplificar la animación ruidosa de 60 frames bajo los pies del jugador durante la canalización por un indicador limpio y legible (anillo/glifo simple en el suelo con rotación/pulso sutil) modulado por el color elemental/fusión activo.
- **RN-03 (Color en el Widget de Magias HUD)**:
  - El texto del widget de magias (`MagicHudLabel` en `PocDungeonLevel` / HUD equivalente) debe aplicar el color correspondiente al hechizo/magicite seleccionado actualmente.
- **RN-04 (Toggle de Empujar/Jalar Cajas - Prueba Ergonómica)**:
  - Al estar junto a una caja empujable y pulsar `E` (o botón Norte `Y` en mando, flanco de subida *just_pressed*), el jugador entra en estado enganchado (`ENGAGED` / `is_grabbing = true`) sin necesidad de mantener la tecla pulsada.
  - Mientras está enganchado, moverse (`WASD` / Stick) empuja o jala la caja a lo largo del eje de la cara de contacto; el ataque, salto y lanzamiento de magia quedan bloqueados.
  - El jugador sale del enganche al volver a pulsar `E` (flanco de subida), o automáticamente si recibe daño, cambia de miembro de party (`C`), abre pausa, o si la caja cae o se encaja en un *WeightSwitch*.
  - La arquitectura debe mantener un parámetro/flag configurable (`toggle_grab_mode: bool = true`) en `PushBoxInteractionCore` para poder revertir fácilmente al modo *hold* si la prueba no convence.
- **RN-05 (Fuente de Nácar como Baldosa + `E`)**:
  - `GodotNacarFountain` debe renderizarse como una baldosa plana rasante al suelo (sin cilindro elevado), conservando su color elemental y etiqueta/prompt contextual `[E] Recargar <Elemento>`.
  - La recarga de magicite NO ocurre automáticamente por proximidad; requiere que el jugador esté sobre la baldosa y pulse `E` (`interact`).
- **RN-06 (Reiniciador de Cajas como Baldosa + `E`)**:
  - El punto de reinicio de cajas (`ResetBoxesPoint` / `GodotBoxResetTile`) debe tener geometría física de baldosa plana en el suelo con color distintivo y prompt contextual `[E] Reiniciar cajas`.
  - El reinicio ocurre únicamente cuando el jugador está sobre la baldosa y pulsa `E` (`interact`).

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Color del Magic Ring, Aura y Widget HUD
- **Dado** que el jugador tiene equipado `Crio` (azul/cian) y canaliza magia
- **Cuando** aparece el Target Ring en el suelo y el aura bajo los pies de Durazno
- **Entonces** ambos muestran el color azul/cian de `Crio` y el texto del widget HUD de magias tiene color azul/cian.
- **Cuando** fija un anillo con `Shift` (Ring Lock) y canaliza un segundo anillo formando un *Spell Stack*
- **Entonces** el anillo activo muestra el color especial de fusión.

### Escenario 2: Toggle de Empuje/Jale de Cajas con `E`
- **Dado** que el jugador está frente a una caja empujable en estado `IDLE`
- **Cuando** pulsa y suelta `E` una vez
- **Entonces** queda enganchado a la caja (`is_grabbing == true`), y al pulsar `W`/`S` sin mantener `E` empuja o jala la caja, con ataque/salto/magia bloqueados.
- **Cuando** vuelve a pulsar `E` una vez
- **Entonces** se desengancha (`IDLE`) y recupera el movimiento libre, ataque, salto y magia.

### Escenario 3: Baldosa de Fuente de Nácar con `E`
- **Dado** que el jugador camina sobre una baldosa de Fuente de Nácar (`PYRA`) con menos de `min_charges`
- **Cuando** solo camina encima sin pulsar `E`
- **Entonces** no se recarga la magia y se muestra el prompt contextual `[E] Recargar Pyra`.
- **Cuando** pulsa `E` estando encima de la baldosa
- **Entonces** su inventario se recarga hasta `min_charges`.

### Escenario 4: Baldosa de Reinicio de Cajas con `E`
- **Dado** que una o más cajas han sido movidas de su posición inicial
- **Cuando** el jugador se para sobre la baldosa de reinicio de cajas y pulsa `E`
- **Entonces** todas las cajas regresan a su posición de spawn.

## 4. Casos Borde y Manejo de Errores
- **Doble activación con `E` en un mismo frame**: Si el jugador está enganchado a una caja y pulsa `E` para soltarla estando cerca de una baldosa, la prioridad es soltar la caja primero sin disparar accidentalmente la baldosa en el mismo frame.
- **Cajas en caída o encajadas**: Si la caja enganchada entra en estado `falling` o hace *snap* a un `WeightSwitch`, `PushBoxInteractionCore` libera automáticamente el toggle para evitar *softlocks*.
- **Cambios de escena / Party Switch**: `rebind_active_player` y `reset_all_boxes` limpian el estado del toggle.

## 5. Fuera de Alcance (Out of Scope)
- Rediseño artístico completo de modelos 3D en Blender para las baldosas (se usan maquetas limpias en Godot `@tool` con `BoxMesh`/`CylinderMesh` rasantes).
- Cambios en la tabla canónica de teclas (se mantiene `E` / `JOY_BUTTON_Y` para interactuar y `WASD` para moverse).
