# Especificación: HUB Central 3D, Extracción Canónica de Tutorial y Unificación Universal de Cámara

- **ID**: `66-central-hub-and-tutorial-extraction`
- **Estado**: Completado
- **Fecha**: 2026-11-15

## 1. Objetivo y Resumen

Actualmente, el proyecto presenta tres divergencias arquitectónicas clave:
1. La **Mazmorra Tutorial** reside indebidamente en `src/scenes/main.tscn` y `main.gd` en lugar de su carpeta de nivel dedicada `levels/tutorial/`.
2. Las cámaras presentan **tratamientos fragmentados**: el Bosque utilizaba proyección ortogonal fija (`size = 12.0`), el Tutorial usaba perspectiva calculada manualmente sin adaptador, e Inicio usaba adaptador por código. Esto generaba diferencias de zoom y profundidad.
3. El jugador debe navegar menús de configuración aislados en cada nivel para elegir modelos y ajustar parámetros.

El objetivo de esta especificación es:
1. **Crear un HUB Central 3D jugable** estilo plaza/aldea de *Final Fantasy Crystal Chronicles: Ring of Fates* en `levels/hub/hub_level.tscn`.
2. **Implementar Selección de Modelo en Mundo 3D**: En el HUB, un pedestal interactivo permite ciclar y previsualizar modelos de personaje (Durazno, Clavat Knight, etc.) en tiempo real, persistiendo la selección globalmente.
3. **Portales Físicos de Viaje**: Salidas señalizadas en el HUB que permiten viajar a:
   - [1] Mazmorra Tutorial (`levels/tutorial/tutorial_level.tscn`)
   - [2] Nivel Bosque (`levels/forest/forest_level.tscn`)
   - [3] Prototipado Cyclops (`levels/inicio/inicio_level.tscn`)
   - [4] Showroom de Animaciones (`src/scenes/showroom/animation_showroom_level.tscn`)
4. **Extraer la Mazmorra Tutorial**: Migrar el orquestador de 5 stages a `levels/tutorial/tutorial_level.tscn` y `tutorial_level.gd`, preservando `main.tscn` como redirección de compatibilidad.
5. **Estandarizar la Cámara Universal 1:1**: Integrar `GodotFollowCameraAdapter` con proyección perspectiva garantizada (`PROJECTION_PERSPECTIVE`, FOV 32°, distancia 9.8m, preset `DEFAULT` NDS) en **TODAS** las escenas jugables (`Hub`, `Tutorial`, `Forest`, `Inicio`).
6. **Estandarizar la Técnica de Pixelado**: Mantener de forma uniforme la arquitectura de renderizado retro con `SubViewportContainer` y `stretch_shrink` del Bosque.

---

## 2. Reglas de Negocio / Mecánicas

- **RN-01: Extracción Canónica de la Mazmorra Tutorial**:
  - La lógica orquestadora de los 5 stages modulares se traslada limpiamente a `game/levels/tutorial/tutorial_level.tscn` y `tutorial_level.gd`.
  - `game/src/scenes/main.tscn` pasa a ser una escena de compatibilidad delgada que carga `levels/tutorial/tutorial_level.tscn` para no romper referencias ni tests existentes.

- **RN-02: Creación del HUB Central 3D (`levels/hub/hub_level.tscn`)**:
  - Escena 3D con personaje jugable libre, suelo físico, iluminación cálida y estética retro NDS.
  - **Pedestal de Selección de Modelo**: Un prop o altar con área de interacción (`Area3D`) donde el jugador puede pulsar `(A)` / `Espacio` para ciclar el modelo activo en tiempo real.
  - **Portales / Arcos de Viaje**: Áreas de transición física que, al entrar el jugador (o al pulsar acción), ejecutan fade-out con `GodotScreenTransitionAdapter` hacia el nivel correspondiente.
  - Cada nivel jugable dispone de un atajo o portal para regresar inmediatamente al HUB.

- **RN-03: Persistencia Global de Sesión de Jugador (`PlayerSessionCore`)**:
  - Clase pura `RefCounted` en `src/core/player/player_session_core.gd` (o singleton ligero) que almacena:
    - Modelo de personaje seleccionado (ruta de archivo y preset).
    - Escala de pixelado elegida.
    - Preset de cámara favorito.
  - Al iniciar cualquier escena (`Tutorial`, `Forest`, `Inicio`, `Hub`), el nivel consulta `PlayerSessionCore` y carga automáticamente el modelo seleccionado por el usuario.

- **RN-04: Tratamiento Universal de Cámara para TODOS los Niveles (`GodotFollowCameraAdapter`)**:
  - Obligatorio como nodo de cámara en `HubLevel`, `TutorialLevel`, `ForestLevel` e `InicioLevel`.
  - Garantiza `PROJECTION_PERSPECTIVE` forzada, erradicando proyecciones ortogonales accidentales.
  - Configuración idéntica por defecto: FOV 32.0°, Distancia 9.8m, Yaw -35.0°, Pitch 45.0°, Look Offset (0, 0.70, 0) y `Height Lift Ratio` 0.55.
  - El zoom, la escala del personaje en pantalla y la respuesta del D-Pad (`D-Pad ◄/►` y `Z/C`) son estrictamente idénticos 1:1 en todos los niveles.

- **RN-05: Técnica de Pixelado Estandarizada (`SubViewportContainer`)**:
  - Toda escena de nivel renderiza a través de la arquitectura de `SubViewportContainer`, permitiendo regular `stretch_shrink` (1x a 6x) y aplicar los shaders retro de borde y composición de manera homogénea.

---

## 3. Escenarios y Criterios de Aceptación (BDD)

### Escenario 1: Navegación y Viaje desde el HUB Central
- **Dado** el jugador en la escena del HUB Central (`levels/hub/hub_level.tscn`).
- **Cuando** camina hacia el portal de la Mazmorra Tutorial o del Bosque.
- **Entonces** la escena transiciona fluidamente hacia dicho nivel.
- **Y** al pulsar `[ESC]` o regresar por el portal, retorna al HUB Central.

### Escenario 2: Selección y Persistencia de Modelo
- **Dado** el jugador frente al pedestal de modelos en el HUB Central.
- **Cuando** interactúa y selecciona el modelo de `Durazno`.
- **Entonces** el modelo visual del jugador en el HUB cambia a `Durazno`.
- **Y cuando** viaja al Bosque o a la Mazmorra Tutorial, el personaje aparece automáticamente como `Durazno` sin pantallas de configuración adicionales.

### Escenario 3: Paridad Estricta de Zoom y Perspectiva de Cámara
- **Dado** el jugador observando al personaje con preset `DEFAULT` en el Tutorial, Bosque, Inicio y HUB.
- **Entonces** en todas las escenas la cámara es de tipo Perspectiva con FOV 32° y distancia 9.8m.
- **Y** la altura visual y el zoom del personaje son idénticos píxel por píxel entre todas las escenas.
- **Y** pulsar `D-Pad Derecha` / `C` o `D-Pad Izquierda` / `Z` cicla los mismos presets con suavidad inercial.
