# Especificación: Oclusión 3D del Anillo de Apuntado e Interacción Sutil con el Pasto

## 1. Contexto y Problema
En la escena del bosque (`forest_level`), el glifo animado del Target Ring (`RetroVFXSprite3D`) renderizaba con `no_depth_test = true` por defecto (modo *OVERLAY* o *Rayos X*). Como consecuencia:
1. El glifo se dibuja por encima del cristal flotante (`ChronicleProp`) y cualquier geometría sólida en primer plano, rompiendo la coherencia espacial 3D.
2. El glifo no interactúa visualmente con la vegetación: las briznas de hierba no reaccionan a la presencia del círculo mágico y carecen de iluminación reactiva, sintiéndose desvinculados del escenario.

## 2. Requerimientos Funcionales
- **RF-01: Oclusión 3D Realista del Glifo (Depth Testing)**:
  - El glifo del Target Ring (activo y fijados) debe renderizarse con `no_depth_test = false` y orden de render estándar.
  - Los modelos sólidos tridimensionales (el cristal de la crónica mística, el personaje Clavat, rocas, troncos de árboles) deben ocluir correctamente el glifo cuando se ubiquen entre la cámara y la posición del anillo.
  - La altura del glifo sobre el suelo debe mantenerse en un rango fino ($Y \approx 0.05$) sin presentar *Z-fighting* con la malla del terreno.
- **RF-02: Interacción Física Sutil con el Pasto (Vertex Displacement)**:
  - La hierba dentro del radio del Target Ring activo (y de los anillos fijados / *Ring Lock*) debe presentar un desplazamiento sutil de vértices en el shader `grass_billboard.gdshader`.
  - El efecto consiste en una inclinación y aplastamiento suave hacia afuera desde el centro del anillo, despejando ligeramente el círculo interior sin deformaciones exageradas.
- **RF-03: Iluminación y Resonancia Elemental en la Hierba (Fragment Emission/Tint)**:
  - Las briznas de hierba ubicadas dentro del área de influencia de un anillo mágico deben teñirse e iluminarse en sus puntas con el color elemental del hechizo seleccionado (Pyra = naranja fuego, Crio = azul escarcha, Fulgor = amarillo eléctrico, Céfiro = verde esmeralda, Vita = verde menta, Gravitas = púrpura oscuro, Lumen = blanco dorado).
- **RF-04: Soporte Multianillo (Anillo Activo + Anillos Fijados)**:
  - La interacción de aplastamiento y resplandor debe soportar tanto el anillo activo que se mueve como los anillos fijados en el suelo (hasta 3 anillos apilados).
- **RF-05: Modos de Visibilidad y Compatibilidad**:
  - El modo de visualización por defecto de `GodotMagicVisualAdapter` debe ser un modo estándar con profundidad 3D y reacción de pasto activa (`STANDARD` / `DEPTH_AWARE`), manteniendo los modos alternativos accesibles desde el menú de opciones si el jugador los requiere.

## 3. Criterios de Aceptación
1. Al canalizar magia y mover el Target Ring detrás o alrededor del cristal flotante, el cuerpo del cristal tapa visualmente el glifo.
2. El glifo permanece nítido sobre el suelo sin parpadeos de profundidad con la tierra.
3. El pasto bajo el anillo activo se inclina sutilmente hacia el perímetro exterior.
4. El pasto bajo el anillo toma un resplandor emisivo suave con el color del elemento activo.
5. Al fijar un anillo con *Ring Lock*, la zona fijada conserva su iluminación y desplazamiento sutil.
6. La suite completa de pruebas unitarias pasa al 100% con `.\test.cmd`.
