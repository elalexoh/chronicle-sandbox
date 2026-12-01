# Especificación: Menú de Pausa Jerárquico Estilo Final Fantasy

- **ID**: `114-ff-hierarchical-pause-menu`
- **Estado**: Aprobado
- **Fecha**: 2026-11-21

## 1. Objetivo y Resumen
Reemplazar la apertura directa del menú de configuración (y las pestañas horizontales) al pulsar `START` por un **Menú Principal de Pausa jerárquico estilo Final Fantasy** ("menús que abren menús"), universal en todas las escenas jugables (`Tutorial`, `Bosque`, `Hub`, `Hub Town Prototype` y `Main`). El Menú Raíz muestra la lista vertical de secciones junto al resumen de grupo (**Durazno** y **El Cruzado**) y abre submenús independientes con retorno mediante `Cancelar` (`[B]`/`Esc`).

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Menú Raíz al Pulsar `START`)**:
  - Al pulsar `START` durante el juego se abre la pantalla **Raíz (`ROOT`)** con las siguientes opciones en orden vertical:
    1. `Equipo`
    2. `Bolsa`
    3. `Habilidades`
    4. `Estado`
    5. `Opciones` (abre el menú clásico de configuración existente `GodotClassicConfigMenuAdapter`)
    6. `Cerrar`
- **RN-02 (Resumen del Grupo en Raíz)**:
  - La pantalla `ROOT` muestra tarjetas de resumen para **Durazno** y **El Cruzado** con: Nombre, Nivel, HP actual/máxima, XP y `SP` disponibles.
- **RN-03 (Navegación Jerárquica "Menús que Abren Menús")**:
  - En `ROOT`: `Confirmar` (`[A]`/`Enter`/clic) abre el submenú seleccionado (o cierra el menú si es `Cerrar`). `Cancelar` (`[B]`/`Esc`) cierra el menú y reanuda el juego.
  - En cualquier submenú (`Equipo`, `Bolsa`, `Habilidades`, `Estado`, `Opciones`): `Cancelar` (`[B]`/`Esc`/botón Volver) **regresa a `ROOT`** sin cerrar la pausa.
- **RN-04 (Estilo Simple Estándar Godot)**:
  - La interfaz usa controles estándar de Godot (`PanelContainer`, `Button`, `Label`, `VBoxContainer`, `HBoxContainer`) limpios y legibles, manteniendo intacto `GodotClassicConfigMenuAdapter` dentro del submenú `Opciones`.
- **RN-05 (Paridad Universal entre Escenas)**:
  - `Tutorial`, `Bosque`, `Hub`, `Hub Town Prototype` y `Main` comparten el mismo adaptador universal de menú de pausa (`GodotFfPauseMenuAdapter`) para garantizar comportamiento 1:1 en todo el juego.

## 3. Escenarios y Criterios de Aceptación (BDD)

### Escenario 1: Apertura en Raíz y Retorno Jerárquico
- **Dado** el jugador en cualquier escena jugable
- **Cuando** pulsa `START`
- **Entonces** se abre la pantalla `ROOT` con las 6 opciones (`Equipo`, `Bolsa`, `Habilidades`, `Estado`, `Opciones`, `Cerrar`) y las tarjetas de **Durazno** y **El Cruzado**.
- **Cuando** selecciona `Opciones` y luego pulsa `Cancelar` (`[B]`/`Esc`)
- **Entonces** vuelve a `ROOT`; si pulsa `Cancelar` nuevamente en `ROOT`, se cierra el menú y se reanuda el juego.

### Escenario 2: Desbloqueo en Submenú `Habilidades` y Reflejo en `ROOT`
- **Dado** el menú en `ROOT` con `1 SP` disponible en Durazno
- **Cuando** entra en `Habilidades`, desbloquea un nodo y regresa a `ROOT`
- **Entonces** la tarjeta de resumen de Durazno en `ROOT` refleja `0 SP` y los nuevos stats.

## 4. Casos Borde y Manejo de Errores
- **Compatibilidad con tests previos**: `StartMenuCore` conserva sus constantes `TAB_*` y métodos existentes para no romper suites previas; el modo jerárquico opera mediante `Screen` (`ROOT`, `EQUIPMENT`, `INVENTORY`, `SKILLS`, `STATUS`, `OPTIONS`).

## 5. Fuera de Alcance (Out of Scope)
- Estilizado artístico final JRPG del menú raíz (se mantiene estilo estándar Godot por decisión explícita).
- Secciones futuras (`Diario / Misiones`, `Party Orden`) que se añadirán en sus specs respectivas.
