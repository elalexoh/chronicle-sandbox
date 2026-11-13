# Especificación: Menú Principal `START`, Equipamiento Visual 3D, Estadísticas Clavat y HUD Limpio (`09-visual-equipment-and-clavat-stats`)

- **ID**: `09-visual-equipment-and-clavat-stats`
- **Estado**: Completado
- **Fecha**: 2026-11-07

## 1. Objetivo y Resumen
Implementar el **HUD Limpio en Juego**, el **Menú Principal `START` con Pausa** y el **Sistema de Estadísticas y Equipamiento Visual Dinámico de la Tribu Clavat** siguiendo fielmente el formato de *Final Fantasy Crystal Chronicles: Ring of Fates* (Nintendo DS):

1. **HUD Limpio en Gameplay (Sin Debug invasivo por defecto)**:
   - Durante la partida, la pantalla muestra únicamente el **HUD compacto de *Ring of Fates*** en la esquina superior izquierda: Retrato/Tribu (`Clavat Lv.1`), barra de `HP` (`120 / 120`), barra de `SP` (`100 / 100`), ranura activa de *Magicite* (`[R] Fire x2`) y contador de `Gil`.
   - Todo el bloque de telemetría/debug, los letreros gigantes de los cuartos y el hitbox quedan **ocultos por defecto** y ya no flotan encima de la pantalla de juego; se activan o desactivan exclusivamente entrando a **`START -> Opciones / Debug`**.
2. **Menú Principal `START` con Pausa y 4 Pestañas Clásicas (`[L]` / `[R]`)**:
   - Al presionar **`START`** en el mando (`JOY_BUTTON_START`) o **`Escape` / `Tab` / `P`** en teclado, la simulación física del mundo se **pausa** y se abre la ventana estilizada de *Ring of Fates* navegable con Cruceta/Stick o Ratón y pestañas con `LB`/`RB` (`Q`/`E`):
     1. **`[Equipamiento]`**: Selección de **Arma (Mano Derecha)**, **Escudo (Mano Izquierda)** y **Casco/Armadura**, actualizando **en tiempo real el modelo 3D del Clavat** (color/tamaño de la hoja de la espada, escudo y yelmo) y recalculando sus estadísticas (`ATK`, `DEF`, `MAG`, `MAX HP`).
     2. **`[Inventario / Magicite]`**: Visualización de la Bolsa de *Magicite* y uso de consumibles (`Potion` `+45 HP`, `Hi-Potion` `+100 HP`) sobre el Clavat.
     3. **`[Estado (Tribu Clavat)]`**: Ficha RPG completa del personaje (`Nivel`, `HP`, `SP`, `ATK`, `DEF`, `MAG`, bonificadores de equipo y pasiva de tribu Clavat).
     4. **`[Opciones / Debug]`**: Interruptores para activar/desactivar cuando se desee: `Mostrar Telemetría Debug`, `Mostrar Etiquetas 3D y Letreros de Cuartos`, `Mostrar Hitbox de Ataque` y `Animación Stepped 15 FPS NDS`.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Estadísticas Base Clavat y Cálculo con Equipamiento)**:
  - `ClavatStatsCore` mantiene las estadísticas base del héroe Clavat (`Lv. 1`, `Base Max HP = 120`, `Base Max SP = 100`, `Base ATK = 14`, `Base DEF = 8`, `Base MAG = 12`) y el `current_hp` / `current_sp`.
  - Equipar un ítem en las 3 ranuras (`SLOT_WEAPON`, `SLOT_SHIELD`, `SLOT_ARMOR`) suma sus bonificadores (`atk_bonus`, `def_bonus`, `mag_bonus`, `hp_bonus`) y modifica el daño real de los ataques cuerpo a cuerpo (`MeleeCombatCore` / `CombatResolverCore`) y de los hechizos (`MagicCasterCore`).
- **RN-02 (Catálogo de Equipamiento y Cambio Visual 3D en Tiempo Real)**:
  - **Armas (`SLOT_WEAPON`)**:
    - `bronze_sword` (*Bronze Sword*): `+0 ATK`, hoja de bronce clásica.
    - `iron_gladius` (*Iron Gladius*): `+8 ATK`, hoja de acero plateado más ancha y larga.
    - `crimson_brand` (*Crimson Brand*): `+16 ATK, +6 MAG`, hoja carmesí brillante más grande.
  - **Escudos (`SLOT_SHIELD`)**:
    - `wooden_buckler` (*Wooden Buckler*): `+0 DEF`, escudo redondo azul/madera inicial.
    - `mythril_shield` (*Mythril Shield*): `+7 DEF, +3 MAG`, escudo de mitrilo celeste/plateado de mayor radio.
  - **Armadura / Casco (`SLOT_ARMOR`)**:
    - `traveler_tunic` (*Traveler Tunic*): `+0 DEF, +0 HP` (sin yelmo adicional).
    - `knight_helm` (*Clavatband / Knight Crest*): `+6 DEF, +30 MAX HP`, añade una diadema/cresta metálica de caballero sobre la cabeza del Clavat en 3D.
- **RN-03 (Uso de Pociones y Daño/Curación del Jugador)**:
  - Desde la pestaña `[Inventario / Magicite]`, seleccionar y usar una `Potion` consume `1` unidad de `InventoryCore` y restaura `+45 HP` en `ClavatStatsCore` (sin exceder `get_max_hp()`).
  - Asimismo, cuando el Clavat lanza `Cure` / `Cura` / `Curaga` / `Holy` con el *Target Ring* dentro de su propio radio, `ClavatStatsCore` recibe la curación correspondiente.
- **RN-04 (Menú `START` con Pausa y Navegación con Mando/Teclado)**:
  - Presionar `START` (`JOY_BUTTON_START` / `Escape` / `P`) alterna `StartMenuCore.is_open()`.
  - Mientras `is_open() == true`:
    - El bucle de física del mundo (`step_physics`, enemigos, proyectiles, *Target Ring*) queda en pausa.
    - `L` / `R` (`LB` / `RB` o `Q` / `E`) cambian entre las 4 pestañas (`TAB_EQUIPMENT`, `TAB_INVENTORY`, `TAB_STATUS`, `TAB_OPTIONS`).
    - La Cruceta (`Arriba` / `Abajo`) mueve el cursor dentro de la pestaña activa, `[A]` (`Botón B en Xbox` / `Enter` / `J` / `Clic`) equipa el objeto, usa la poción o alterna la opción de Debug seleccionada, y `[B]` (`Botón A en Xbox` / `Espacio`) o `START` cierra el menú y reanuda la partida.
- **RN-05 (HUD Limpio por Defecto)**:
  - Al iniciar el juego, `show_debug_telemetry = false`, `show_world_labels = false` y `show_debug_hitbox = false`.
  - No existe ningún panel de debug flotando permanentemente en la esquina superior derecha durante el gameplay; todas las opciones de depuración viven dentro de la pestaña `START -> [Opciones / Debug]`.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Abrir el Menú `START` pausa el mundo y permite cambiar de pestaña con `L`/`R`
- **Dado** que el jugador está en medio del *Test Arena* con el HUD limpio
- **Cuando** presiona `START` en el mando (o `Escape` / `P`)
- **Entonces** el menú principal se abre en la pestaña `[Equipamiento]`, las físicas del mundo se detienen, y al pulsar `[R]` cambia a `[Inventario] -> [Estado] -> [Opciones / Debug]`.

### Escenario 2: Equipar `Crimson Brand` y `Mythril Shield` actualiza ATK/DEF y el modelo 3D
- **Dado** que el menú `START` está abierto en la pestaña `[Equipamiento]`
- **Cuando** el jugador selecciona `Crimson Brand` y presiona `[A]`
- **Entonces** el `ATK` total del Clavat sube de `14` a `30` (`+16`), los golpes de espada infligen `+16` de daño adicional a los enemigos, y la malla 3D de la espada en `RightHandSocket` cambia a color carmesí y mayor escala.

### Escenario 3: Usar una `Potion` desde la pestaña `[Inventario]` restaura HP
- **Dado** que el Clavat tiene `70 / 120 HP` y `1 Potion` en `InventoryCore`
- **Cuando** abre `START -> [Inventario]` y presiona `[A]` sobre `Potion`
- **Entonces** se descuenta `1 Potion` del inventario y el `HP` del Clavat sube a `115 / 120 HP`.

### Escenario 4: Activar/Desactivar opciones de Debug desde `START -> [Opciones / Debug]`
- **Dado** que por defecto los letreros 3D, el hitbox y la telemetría están apagados durante el juego
- **Cuando** el jugador entra a `START -> [Opciones / Debug]` y activa `Mostrar Etiquetas 3D` o `Mostrar Hitbox`
- **Entonces** la preferencia se aplica inmediatamente al mundo 3D y se conserva al cerrar el menú `START`.

## 4. Casos Borde y Manejo de Errores
- **Intentar usar una `Potion` con `0` unidades**: `StartMenuCore` no consume nada y devuelve mensaje de estado `"No tienes Pociones disponibles"`.
- **Cambiar a una armadura con menor bono de `MAX HP`**: Si el `current_hp` supera el nuevo `max_hp`, se ajusta automáticamente al nuevo tope (`clampi`).

## 5. Fuera de Alcance (Out of Scope)
- Compra/venta de equipos en tienda o creación de armas por recetas con materiales de forja (corresponde a la Aldea en `specs/11-vertical-slice-village-dungeon-boss`).
