# Especificación: Entorno de Pruebas 3D (Test Arena Sandbox)

- **ID**: `02-test-arena-environment`
- **Estado**: Completado
- **Fecha**: 2026-10-25

## 1. Objetivo y Resumen
Construir un entorno de pruebas 3D pequeño y autocontenido (*Test Arena Sandbox*) en Godot 4 donde podamos visualizar la escena al ejecutar el proyecto y probar en siguientes iteraciones la cámara, el movimiento del personaje, saltos y mecánicas de elevación/apilamiento de *Final Fantasy Crystal Chronicles*. Incluye suelo con referencia visual tipo grilla y colisión física, bloques/escalones de distintas alturas, iluminación, cámara 3D fija en ángulo elevado estilo FFCC, cápsula placeholder en el punto de spawn y un HUD mínimo de depuración.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Geometría y Colisiones de la Arena)**: La arena de pruebas debe contar con un suelo principal con colisión estática (`StaticBody3D` + `BoxShape3D`) de `20m x 20m` con acabado visual de grilla/contraste para percibir escala y profundidad.
- **RN-02 (Escalones de Prueba de Elevación)**: Deben generarse al menos 3 bloques/plataformas con colisión física de distintas alturas progresivas (`0.5m`, `1.0m` y `1.5m`) dentro de la arena para servir como banco de pruebas de salto y apilamiento (*Lift & Stack*).
- **RN-03 (Punto de Spawn y Límites de Arena)**: El punto de aparición (*Spawn Point*) debe ubicarse dentro de los límites válidos del suelo y representarse visualmente mediante una cápsula placeholder (`1.6m` de alto) sobre la superficie. Toda coordenada fuera del área útil del suelo debe ser detectada como fuera de límites (`is_within_bounds`).
- **RN-04 (Cámara 3D Estilo FFCC e Iluminación)**: La escena debe incluir iluminación (`DirectionalLight3D` con sombras + `WorldEnvironment`) y una `Camera3D` posicionada en ángulo elevado/isométrico apuntando al centro de la arena.
- **RN-05 (HUD de Depuración y Desacoplamiento Core/Motor)**: Un HUD en pantalla (`CanvasLayer` + `Label`) debe mostrar el estado de la arena (nombre del entorno, dimensiones, cantidad de bloques de colisión, coordenadas de spawn, FPS y tiempo activo). Toda la configuración espacial y generación de estado debe residir en `game/src/core/arena/` y comunicarse con Godot mediante un puerto (`ArenaBuilderPort`) testeable con `FakeArenaBuilder`.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Construcción completa de la arena a través del puerto
- **Dado** una configuración por defecto `ArenaLayoutConfig` y un `ArenaDirector` conectado a un `ArenaBuilderPort`
- **Cuando** se invoca `build_arena()`
- **Entonces** se construye el suelo de `20x20`, los 3 bloques de elevación (`0.5m`, `1.0m`, `1.5m`), el marcador/cápsula en el punto de spawn y se posiciona la cámara 3D apuntando al centro.

### Escenario 2: Validación de límites espaciales y reajuste de spawn fuera de rango
- **Dado** una configuración de arena con suelo de `20m x 20m` (rango `X` y `Z` entre `-10.0` y `10.0`)
- **Cuando** se consulta `is_within_bounds()` con una posición dentro del rango vs una posición fuera del perímetro (ej. `(25.0, 0.0, -15.0)`)
- **Entonces** retorna `true` para posiciones internas, `false` para posiciones externas, y `clamp_to_bounds()` restringe cualquier coordenada al área segura del suelo.

### Escenario 3: Formateo determinista del HUD de depuración
- **Dado** el `ArenaDirector` inicializado con `FakeClock` y `FakeArenaBuilder`
- **Cuando** avanza el reloj y se invoca `refresh_debug_hud(fps)`
- **Entonces** el HUD recibe un texto formateado con el estado de la arena, dimensiones (`20x20`), número de plataformas (`3`), FPS y tiempo de ejecución en segundos.

### Escenario 4: Visualización en Godot 4 y pruebas headless
- **Dado** el proyecto abierto en Godot 4 o ejecutado mediante `.\test.cmd`
- **Cuando** se inicia la escena principal o se corre la suite de pruebas
- **Entonces** la escena renderiza el suelo con grilla, los 3 escalones, la cápsula de spawn, la iluminación y el HUD sin errores, y `.\test.cmd` pasa el 100% de los tests unitarios.

## 4. Casos Borde y Manejo de Errores
- **Dependencias nulas en `ArenaDirector`**: Si `ArenaDirector` se instancia con `config`, `builder` o `clock` nulos, `build_arena()` debe retornar `false` sin lanzar excepciones.
- **Coordenadas de spawn fuera del suelo**: Si se configura un punto de spawn fuera del área del suelo, `ArenaDirector` debe aplicar `clamp_to_bounds()` antes de solicitar al `ArenaBuilderPort` la creación de la cápsula placeholder.

## 5. Fuera de Alcance (Out of Scope)
- Control de movimiento del jugador con teclado/gamepad o físicas de `CharacterBody3D` (se implementará en la siguiente especificación).
- Extracción de modelos desde el archivo `.nds` (se abordará en la especificación `03`).
