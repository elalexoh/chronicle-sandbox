# Especificación: Herramienta de Pincel Splatmap para Diseño de Mapas (Estilo Tiny Glade)

- **ID**: `103-terrain-splatmap-brush-tool`
- **Estado**: Completado
- **Fecha**: 2026-11-19

## 1. Objetivo y Resumen
Proveer una **herramienta de autoría exclusiva para el Editor de Godot** (`EditorPlugin`) que permita al diseñador de niveles pintar zonas sobre el terreno del mapa en el viewport 3D (como en *Tiny Glade*), diferenciando **Pasto Verde**, **Camino de Tierra**, **Empedrado / Piedra**, **Pasto Seco / Otoñal** y **Arena / Orilla de Agua**.

El sistema utiliza una textura de control 2D (*Splatmap* `RGBA8`) proyectada en coordenadas de mundo (`XZ`) que es leída de forma pasiva en *runtime* tanto por el shader del suelo (`ground_shader.gdshader`) como por el shader del pasto (`grass_billboard.gdshader`). Al pintar caminos, piedra o arena, el pasto cercano al borde reduce su altura y desaparece en el centro de forma automática; al pintar pasto seco, el pasto cambia de tonalidad sin desaparecer; y al pintar con la brocha de pasto verde, se restaura la zona verde original.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Herramienta de Editor, No Mecánica Jugable)**: El pincel, su barra/panel de control y la lógica de trazado existen únicamente en tiempo de diseño dentro del Editor de Godot. En tiempo de ejecución (*runtime*), el juego no expone herramientas de pintura y solo renderiza la textura/recurso Splatmap previamente guardado en la escena.
- **RN-02 (Paleta de 5 Brochas en Splatmap `RGBA8`)**:
  - **Pasto Verde (Base / Restaurar)**: Lleva los canales `R, G, B, A` hacia `0.0`, restaurando el suelo base y la densidad/altura normal del pasto.
  - **Camino de Tierra (`R`)**: Pinta suelo de tierra y suprime el pasto.
  - **Empedrado / Piedra (`G`)**: Pinta suelo de piedra/adoquín y suprime el pasto.
  - **Pasto Seco / Otoñal (`B`)**: Pinta suelo seco y tiñe el pasto 3D sin ocultarlo.
  - **Arena / Orilla (`A`)**: Pinta arena/orilla y suprime el pasto.
- **RN-03 (Reacción Acoplada del Pasto 3D Estilo *Tiny Glade*)**:
  - Donde el peso combinado de supresión (`R + G + A`) supera el umbral de transición, la altura del pasto se reduce progresivamente en el borde y se oculta (`scale = 0` / `discard`) en el interior de la zona pintada.
  - Donde predomina `B` (Pasto Seco), el pasto mantiene su presencia y adopta la colorimetría seca/otoñal configurada.
- **RN-04 (Acabado Visual de Bordes y Tuning Editor-First)**:
  - Por defecto, las transiciones entre zonas usan bordes orgánicos con ruido suave (*noise blending*).
  - El adaptador/material expone en el Inspector (`@export`) los colores de cada superficie, escala de ruido, suavidad del borde y un parámetro/modo opcional para acabado **pixelado / dithered estilo NDS**.
- **RN-05 (Proyección Top-Down `XZ` por Nivel)**:
  - El Splatmap se proyecta sobre el área de mundo configurable (`world_bounds: Rect2` o centro + tamaño en `XZ`), funcionando tanto en terreno plano como en suaves desniveles del suelo principal.
- **RN-06 (Flujo de Pintura en Viewport 3D y Undo/Redo)**:
  - El diseñador selecciona el nodo/recurso del terreno pintable, activa el modo pincel, elige la brocha, ajusta **Radio**, **Intensidad/Opacidad** y **Dureza**, visualiza un anillo/indicador 3D en el cursor sobre el suelo, y pinta mediante clic y arrastre.
  - Cada trazo completo (desde `mouse_down` hasta `mouse_up`) se registra en el historial `EditorUndoRedoManager` de Godot para soportar `Ctrl+Z` / `Ctrl+Y`.
- **RN-07 (Persistencia por Mapa)**:
  - Cada mapa guarda su propia textura Splatmap (`.png` o recurso `.tres` asociado) en disco para que el resultado persista al cerrar/abrir el editor y al ejecutar el juego.
- **RN-08 (Aislamiento Core / Headless)**:
  - La matemática pura de pincel (conversión mundo `XZ` ↔ píxel `UV`, cálculo de falloff radial, mezcla/normalización de canales RGBA y generación de datos de imagen) reside en `game/src/core/` (`RefCounted` puro sin dependencias de `EditorPlugin` ni `SceneTree`) y es validada mediante pruebas unitarias en `.\test.cmd`.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Pintar un camino de tierra y ocultar el pasto automáticamente
- **Dado** un mapa abierto en el editor de Godot con suelo cubierto de pasto verde y el modo pincel activo
- **Cuando** el diseñador selecciona la brocha **Camino de Tierra** y arrastra el cursor sobre una franja del terreno
- **Entonces** el canal `R` del Splatmap se incrementa en esa franja, el shader del suelo muestra el color/textura de camino con bordes orgánicos suaves, y el pasto 3D se achica en el borde y desaparece en el centro del camino en tiempo real.

### Escenario 2: Pintar pasto seco sin eliminar el pasto 3D
- **Dado** una zona con pasto verde en el mapa
- **Cuando** el diseñador pinta con la brocha **Pasto Seco / Otoñal**
- **Entonces** el canal `B` del Splatmap se incrementa, el suelo toma la tonalidad seca y las briznas de pasto permanecen visibles cambiando su color hacia el tono otoñal configurado.

### Escenario 3: Restaurar pasto verde con la brocha de Pasto Verde
- **Dado** un camino de tierra o zona de piedra previamente pintada
- **Cuando** el diseñador selecciona la brocha **Pasto Verde** y pinta sobre una sección del camino
- **Entonces** los canales `R/G/B/A` se reducen hacia `0.0` en el área trazada, devolviendo tanto el color verde del suelo como el pasto 3D en esa sección.

### Escenario 4: Deshacer y Rehacer trazos (`Ctrl+Z`)
- **Dado** que el diseñador acaba de realizar un trazo de pintura en el viewport 3D
- **Cuando** presiona `Ctrl+Z` en el editor de Godot
- **Entonces** el Splatmap revierte exactamente al estado anterior al trazo, actualizando inmediatamente suelo y pasto sin dejar artefactos.

### Escenario 5: Persistencia en Runtime
- **Dado** que el diseñador pintó zonas en el mapa y guardó la escena/textura
- **Cuando** se ejecuta la escena del juego (`Play`)
- **Entonces** el mapa se renderiza con todas las zonas pintadas y sin mostrar ninguna interfaz ni lógica del pincel de edición.

## 4. Casos Borde y Manejo de Errores
- **Cursor fuera de los límites del terreno (`world_bounds`)**: El pincel no falla ni escribe fuera de rango; los píxeles fuera de `[0, width-1] x [0, height-1]` se recortan (*clamp*) de forma segura.
- **Mapa sin textura Splatmap asignada**: Si un nivel tiene el shader activo pero no tiene textura Splatmap asignada aún, el suelo y el pasto deben renderizarse como **Pasto Verde base** sin errores de shader ni pantallas negras.
- **Convivencia con cámara del editor**: Al mantener botones de navegación de cámara del editor (ej. botón derecho / medio o modificadores de órbita), el pincel **no** debe pintar accidentalmente; solo pinta con clic izquierdo cuando el modo pincel está activo y no hay modificador de cámara.
- **Trazo sin cambios**: Si el usuario hace clic fuera del suelo o el pincel no modifica ningún píxel, no se ensucia el historial de `UndoRedo`.

## 5. Fuera de Alcance (Out of Scope)
- Escultura de altura 3D / deformación de vértices del terreno.
- Pintura sobre paredes verticales o caras laterales de bloques.
- Pintura de caminos o terreno por parte del jugador durante el gameplay.
- Generación automática de navegación (`NavigationMesh`) o colisiones distintas según el tipo de suelo pintado en esta primera iteración.
