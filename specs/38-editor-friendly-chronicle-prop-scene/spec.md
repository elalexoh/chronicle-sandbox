# Especificación: Escena de Crónica Mística Editor-Friendly (.tscn)

- **ID**: `specs/38-editor-friendly-chronicle-prop-scene`
- **Estado**: Aprobado
- **Fecha**: 2026-11-13

## 1. Objetivo y Resumen
En total cumplimiento con la regla **"Prioridad de Accesibilidad para Game Design en Editor (Editor-First & Designer-Friendly Architecture)"**, la Crónica Mística / Altar de Cristal (`deeply_chronicle.glb`) debe existir como una escena prefabricada `.tscn` reutilizable (`res://src/scenes/props/chronicle_prop.tscn`).

El Game Designer debe poder arrastrarla desde el panel de recursos de Godot a cualquier nivel 3D (`ForestLevel`, mazmorras o aldeas), posicionarla con el gizmo 3D y ajustar todos sus parámetros estéticos (altura, giro, luciérnagas, colores) directamente en el Inspector sin tocar una sola línea de código.

Los controladores de nivel (`forest_level.gd`, `main.gd`) nunca deben instanciar nodos duplicados en código: deben resolver y vincular reactivamente el nodo existente en la escena.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Escena Prefabricada Reutilizable)**: Existirá la escena empaquetada `res://src/scenes/props/chronicle_prop.tscn` cuyo nodo raíz sea `GodotChronicleProp` (`@tool`), conteniendo la jerarquía visual completa del modelo `deeply_chronicle.glb`, pivote de flotación y partículas de luciérnagas.
- **RN-02 (Colocación Visual y Cero Spawns en Código)**: En `forest_level.tscn`, el cristal se colocará como instancia de `chronicle_prop.tscn`. `forest_level.gd` obtendrá la referencia mediante `@export var chronicle_node: GodotChronicleProp` o búsqueda en escena, suprimiendo la creación por código de nodos huérfanos.
- **RN-03 (Live Preview y Tuning en Inspector)**: Todos los parámetros del prop (`hover_height`, `hover_amplitude`, `hover_frequency`, `spin_speed`, `firefly_count`, `firefly_radius`, `current_color`, `emission_energy`) funcionarán en tiempo real en la vista 3D del editor de Godot mediante el modo `@tool`.
- **RN-04 (Interacción de Combate Preservada)**: Al recibir el impacto de un hechizo en gameplay, el prop en escena reaccionará cromáticamente con los 7 elementos arcanos (Pyra, Crio, Fulgor, Céfiro, Vita, Gravitas, Lumen).

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Instancia visual en el mapa del Bosque
- **Dado** que se abre o instancia la escena `ForestLevel`.
- **Cuando** se inspecciona la jerarquía del nodo `World`.
- **Entonces** existe una instancia prefabricada de `GodotChronicleProp` posicionada visualmente en el mapa.

### Escenario 2: Vinculación sin duplicación en tiempo de ejecución
- **Dado** que `ForestLevel` arranca su ciclo de ejecución.
- **Cuando** se inicializa el subsistema de magia.
- **Entonces** `_chronicle_prop` se vincula a la instancia colocada en la escena, y no se crea ningún nodo adicional en memoria.

### Escenario 3: Funcionamiento de la escena aislada
- **Dado** que se carga `res://src/scenes/props/chronicle_prop.tscn`.
- **Cuando** se instancia en memoria o en el editor.
- **Entonces** contiene su pivote, modelo de crónica, emisor de partículas y material reactivo.

## 4. Casos Borde y Manejo de Errores
- Si un diseñador coloca un nivel sin el nodo de crónica, el controlador debe operar con gracia sin fallar (referencia nula tolerada).

## 5. Fuera de Alcance (Out of Scope)
- Animaciones esqueléticas complejas del modelo (la animación es senoidal de nodo y giro continuo).
