# Especificación: Anillo Procedural en Shader de Pasto y Texto de Hechizo Nítido en Pantalla

## 1. Contexto y Problema
1. **Artefacto Visual del Sprite VFX**: El Target Ring proyectaba un sprite secuencial plano en el suelo (`RetroVFXSprite3D`) que resultaba redundante con la hierba y causaba conflictos de superposición con modelos 3D elevados. El usuario solicita retirar este sprite VFX y hacer que el anillo de delimitación y el área de ataque se manifiesten directamente a través del pasto, intensificando el cambio cromático.
2. **Degradación del Texto por Pixelado**: La etiqueta del hechizo (`TARGET RING: [ELEMENT] (Stack Nx)`) utilizaba un nodo `Label3D` situado dentro del `SubViewport` 3D. Debido al efecto de pixelado retro (`stretch_shrink = 2x, 3x, 4x...`), el texto se vuelve borroso, pixelado y difícil de leer a distancia o en resoluciones bajas.

## 2. Requerimientos Funcionales
- **RF-01: Retiro del Sprite VFX del Anillo**:
  - Eliminar la instancia y dibujado del sprite `RetroVFXSprite3D` plano en el suelo para el Target Ring activo y los anillos fijados (*Ring Lock*).
  - Conservar el sistema de posicionamiento y lógica de canalización de `MagicCasterCore` y `GodotMagicVisualAdapter`.
- **RF-02: Anillo Procedural e Intensificación Cromática en Shader (`grass_billboard.gdshader`)**:
  - **Circunferencia del Anillo (Perímetro)**: Dibujar una banda perimetral brillante en el radio del área mágica ($r \approx radius \pm width$), haciendo que las briznas de hierba en dicho borde resplandezcan intensamente con el color elemental activo.
  - **Coloración Interna Intensa**: La hierba dentro del área del hechizo debe transformar visiblemente su albedo y emisión hacia el color elemental del hechizo (Pyra, Crio, Fulgor, etc.), manteniendo la variación de ruido natural pero con saturación y presencia marcadas.
  - **Compatibilidad con Terreno (`ground_shader.gdshader`)**: Opcionalmente extender o sincronizar el parámetro al suelo si corresponde, para que el pasto y la base compartan la resonancia circular.
- **RF-03: Texto de Hechizo 2D Nítido Inmune a la Escala de Pixelado**:
  - Implementar un sistema de renderizado de texto mediante `CanvasLayer` (resolución nativa de pantalla 1280x720 / viewport nativo sin downsampling).
  - El texto debe proyectar en tiempo real la posición 3D del anillo (`camera.unproject_position(ring_pos + Vector3(0, 1.8, 0))`), flotando exactamente en el mismo lugar donde aparecía antes en el mundo tridimensional.
  - El texto debe ser 100% nítido, con tipografía vectorial legible, contorno negro de alto contraste, tamaño constante independiente de la distancia y coloreado según el elemento activo.
  - Soporte tanto para el anillo activo como para los anillos fijados en el suelo.

## 3. Criterios de Aceptación
1. No se renderiza ningún quad de sprite plano en el suelo para el Target Ring.
2. La hierba muestra una circunferencia luminosa nítida que delimita el radio del hechizo.
3. El color de la hierba dentro del círculo cambia drásticamente hacia el tono elemental (naranja para Pyra, celeste para Crio, amarillo para Fulgor, etc.) con emisión brillante.
4. El texto del hechizo flota sobre el anillo en la misma posición relativa, pero permanece completamente nítido y legible en cualquier escala de pixelado (1x, 2x, 3x, 4x, 6x, 8x).
5. Las pruebas automatizadas pasan al 100% con `.\test.cmd`.
