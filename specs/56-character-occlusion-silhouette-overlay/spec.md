# Especificación: Shader y Pase de Oclusión / Silueta X-Ray del Personaje

- **ID**: `56-character-occlusion-silhouette-overlay`
- **Estado**: Completado
- **Fecha**: 2026-11-13

## 1. Objetivo y Resumen
En juegos de perspectiva isométrica / cenital en tercera persona como *Final Fantasy Crystal Chronicles*, los elementos del escenario (árboles frondosos, peñascos, muros, pilares y ruinas) pueden interponerse entre la cámara fija/seguimiento y el personaje jugador, obstruyendo completamente la visión.

El objetivo de esta especificación es implementar un pase de renderizado de oclusión (*Silhouette / X-Ray Overlay*) que proyecte una silueta tintada translúcida (cian/azul pastel retro) cuando el personaje o su arma equipada queden total o parcialmente ocultos tras la geometría del escenario, manteniendo la legibilidad del avatar y del combate sin requerir trucos invasivos en los modelos del nivel.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Detección Condicional por Raycast Físico de Obstáculos)**: La activación del pase de silueta se orquesta desde el personaje (`GodotPlayerController`) mediante raycasts físicos hacia la cámara activa. Solo se activa si la línea de visión está bloqueada por objetos con físicas/colisiones reales (`StaticBody3D` de árboles, rocas, muros o columnas), ignorando por completo el pasto (que carece de colisión física) y el suelo.
- **RN-02 (Estética de Silueta Blanca Pura y Plana)**:
  - Cuando el fragmento del personaje tiene una profundidad mayor que la superficie del obstáculo que lo tapa (`FRAGCOORD.z > scene_depth` o `depth_test_disabled` en pase secundario de oclusión), se dibuja una silueta unicolor blanca plana.
  - Tinte predeterminado: Blanco puro (`Color(1.0, 1.0, 1.0, 1.0)` configurable vía `@export` para Game Designers), generando una silueta exterior limpia sin mostrar contenido interno ni costuras de mallas.
  - Comportamiento *unshaded*: La silueta ocluida no se ve afectada por luces ni sombras para mantener contraste y máxima legibilidad detrás de árboles oscuros o muros.
  - Sesgo calibrado anti-auto-oclusión: `occlusion_bias = 0.60m` para garantizar que partes internas o traseras del propio personaje nunca dibujen silueta en espacio abierto.
- **RN-03 (Cobertura Integral Avatar + Arma Equipada)**:
  - El pase de silueta debe cubrir coherentemente la malla del personaje activo (Kenney, KayKit, Annia, etc.) y cualquier arma/accesorio equipado en sockets (como la espada *Executioner*).
  - Cuando el personaje está parcialmente oculto (ej. solo el torso o la punta de la espada detrás de un tronco), solo los fragmentos realmente ocluidos dibujan la silueta; las partes a la vista conservan su renderizado normal con `retro_nds.gdshader`.
- **RN-04 (Configurabilidad y Arquitectura Editor-First)**:
  - Parámetros expuestos en `GodotCharacterVisualAdapter` y `GodotPlayerController` con `@export_group("Occlusion Silhouette")`:
    - `silhouette_enabled: bool` (activar/desactivar el efecto).
    - `silhouette_color: Color` (tinte y opacidad alfa del overlay).
    - `silhouette_occlusion_bias: float` (tolerancia de profundidad contra auto-oclusión).
  - Desacoplado como material/pase reutilizable (`res://game/assets/shaders/occlusion_silhouette.gdshader` o material configurado) listo para integrarse en futuros NPCs, aliados de la Party o monstruos.
- **RN-05 (Cero Ruptura en Modos Existentes)**:
  - El efecto debe funcionar de forma homogénea e idéntica en el Bosque (`ForestLevel`), Showroom de Animación y Mazmorra Tutorial.
  - La suite de pruebas debe mantenerse en 100% verde (`.\test.cmd`).

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Personaje a cielo abierto sin obstáculos
- **Dado** que el jugador se encuentra en una zona despejada del Bosque o Mazmorra sin obstáculos entre la cámara y él.
- **Cuando** la cámara enfoca al jugador.
- **Entonces** el modelo del personaje y su espada se renderizan normalmente con su shader retro NDS habitual, sin dibujar silueta ni tintes sobre las partes visibles.

### Escenario 2: Oclusión total detrás de un árbol o muro
- **Dado** que el jugador camina detrás del tronco de un árbol grande, un pilar o un muro de mazmorra.
- **Cuando** la geometría opaca del obstáculo bloquea la línea de visión directa de la cámara hacia el personaje.
- **Entonces** se dibuja la silueta tintada translúcida (cian/azul pastel) correspondiente a la proyección exacta del cuerpo y del arma del personaje en las áreas ocluidas.

### Escenario 3: Oclusión parcial (asomándose tras una roca o follaje)
- **Dado** que el jugador se posiciona de modo que solo la mitad de su cuerpo o la espada queda detrás de una roca o ramas bajas.
- **Cuando** se renderiza la escena.
- **Entonces** la porción visible del personaje se renderiza normalmente con sus texturas y colores originales, y únicamente la porción bloqueada por la roca muestra la silueta translúcida.

### Escenario 4: Personalización estética desde el Inspector
- **Dado** que un Game Designer ajusta en el Inspector `silhouette_color` a un tono amarillo/dorado o desactiva `silhouette_enabled = false`.
- **Cuando** el personaje pasa detrás de un obstáculo.
- **Entonces** el efecto refleja inmediatamente el nuevo color configurado o no se renderiza si fue desactivado.

## 4. Casos Borde y Manejo de Errores
- **Intercambio dinámico de modelo en Showroom ([TAB])**: Al cambiar entre los 6 modelos humanoides (Kenney, KayKit, Annia, Orc, etc.), el pase de silueta debe asignarse correctamente al nuevo rig/malla cargado.
- **Armas intercambiables o desenfundadas**: Si el arma se oculta o se actualiza, la silueta debe actualizar su referencia para evitar renders flotantes o mallas huérfanas.
- **Compatibilidad con partículas y efectos transparentes**: El shader de oclusión debe interactuar adecuadamente con la cola de renderizado (render priority / pass) para no bloquear ni ensuciar partículas aditivas como las chispas o ráfagas de pasto.

## 5. Fuera de Alcance (Out of Scope)
- Siluetas para enemigos o aliados IA (se reserva para las specs 31 de Party System y 32 de Bestiario).
- Dither retro o patrones de escaneo de rejilla (se priorizó la silueta translúcida continua).
- Shaders de disolución / fade en los objetos del nivel (árboles/rocas mantienen su opacidad).
