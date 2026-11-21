# Especificación: Colisiones Físicas de Obstáculos en el Nivel Bosque (Árboles y Rocas)

- **ID**: `25-forest-obstacles-collision`
- **Estado**: Completado
- **Fecha**: 2026-11-13

## 1. Objetivo y Resumen
Actualmente en el nivel Bosque (`forest_level.tscn`), el jugador (`GodotPlayerController`) puede atravesar todos los árboles y rocas porque estas entidades son mallas visuales (`MeshInstance3D`) sin cuerpos de colisión física (`StaticBody3D`). Esta especificación dota a todos los obstáculos del nivel de cuerpos físicos con formas de colisión estandarizadas para Action-RPG, impidiendo que el personaje los traspase mientras preserva la libertad de movimiento debajo del follaje de las copas.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Colisión de Tronco en Árboles)**:
  - Cada árbol en la escena (`tree`, `tree3`, `tree5`, `tree6`, `tree7`) debe contar con un cuerpo físico `StaticBody3D` y una forma de colisión cilíndrica o de cápsula (`CylinderShape3D`) centrada en el tronco.
  - La altura y radio de la colisión deben cubrir únicamente el tronco sólido (radio aproximado de `0.6` a `0.9` m según la escala del árbol, y altura de `2.5` a `3.5` m).
  - Queda estrictamente prohibido que la colisión del árbol bloquee la copa o follaje alto, permitiendo al personaje y a la cámara desplazarse bajo las ramas sin trabas.
- **RN-02 (Colisión en Rocas)**:
  - Cada roca decorativa (`rock22`, `rock23`, `rock24`) debe incorporar un cuerpo físico `StaticBody3D` con forma de colisión (`CylinderShape3D` o `BoxShape3D`) ajustada a su volumen visible en el suelo.
- **RN-03 (Bordes Abiertos sin Muros Perimetrales)**:
  - Siguiendo la decisión de diseño, no se añadirán muros invisibles en el perímetro del mapa, manteniendo los límites del claro abiertos.
- **RN-04 (Interacción con el Controlador de Personaje)**:
  - La colisión debe interactuar de forma inmediata y suave con el bucle de físicas del jugador (`CharacterBody3D.move_and_slide()` a 60 Hz), deslizando al personaje al empujar oblicuamente contra un tronco o roca sin quedarse atascado.
- **RN-05 (Compatibilidad Editor-First y Live Preview)**:
  - Las colisiones deben ser visibles en el editor de Godot (modo de depuración de formas de colisión) y deben instanciarse limpiamente tanto en modo de juego como en pruebas automatizadas headless.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: El jugador choca contra el tronco de un árbol
- **Dado** que el jugador se encuentra en `ForestLevel` frente a un árbol (roble o araguaney).
- **Cuando** intenta caminar en línea recta hacia el centro del tronco.
- **Entonces** el cuerpo físico `StaticBody3D` del árbol bloquea el avance del personaje, impidiendo que atraviese el tronco.

### Escenario 2: El jugador camina bajo la copa del árbol
- **Dado** que el jugador camina alrededor del árbol por debajo del follaje exterior (fuera del radio del tronco).
- **Cuando** el personaje se desplaza por debajo de las ramas y hojas.
- **Entonces** el jugador avanza sin ser bloqueado por la copa.

### Escenario 3: El jugador choca contra una roca
- **Dado** que el jugador camina hacia una roca (`rock22`, `rock23` o `rock24`).
- **Cuando** entra en contacto con el volumen de la roca.
- **Entonces** la colisión detiene el avance frontal del personaje y permite deslizarse a lo largo de su contorno.

## 4. Casos Borde y Manejo de Errores
- **Escala de Árboles**: Los árboles `tree` (copa simple) y `tree3`/`tree5`/`tree6`/`tree7` (copa múltiple) poseen escalas transformadas en la escena (`Transform3D`). La colisión debe coincidir con la escala real en coordenadas de mundo.
- **Instanciación en Tests Headless**: El árbol y rocas deben tener sus colisiones asociadas sin depender de interacción gráfica ni shaders.

## 5. Fuera de Alcance (Out of Scope)
- Muros invisibles perimetrales (descartados explícitamente por el usuario).
- Destrucción o tala física de árboles.
- Escalar o subirse a la copa de los árboles.
