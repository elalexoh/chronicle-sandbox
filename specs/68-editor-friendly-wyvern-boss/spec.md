# Spec 68: Integración Editor-Friendly del Jefe Wyvern en Bosque Sagrado

## 1. Contexto y Problema
En la integración previa, el modelo del jefe Wyvern (`wyvern.glb`) fue generado mediante código procedural imperativo en `forest_level.gd` (`_setup_wyvern_boss()`).
Esto viola la regla fundamental del proyecto:
**"Regla: Prioridad de Accesibilidad para Game Design en Editor (Editor-First & Designer-Friendly Architecture)"**.

### Problemas Detectados:
1. **Invisibilidad en el Editor**: Al instanciarlo mediante código en `_ready()`, el Level Designer / Game Designer no puede ver al Wyvern en el viewport 3D de Godot al abrir `forest_level.tscn`.
2. **Imposibilidad de Manipulación Espacial**: El diseñador no puede seleccionar al Wyvern con el ratón ni moverlo, rotarlo o escalarlo usando los gizmos 3D nativos del motor.
3. **Falta de Inspección Reactiva**: Las propiedades de colisión, animación, texto de jefe y tamaño no están expuestas en un componente dedicado con `@tool` que responda en tiempo real a los cambios del panel Inspector.

## 2. Requerimientos Funcionales
- **RF-01 (Componente Dedicado `GodotWyvernBoss`)**:
  - Script `@tool class_name GodotWyvernBoss extends Node3D` en `res://src/adapters/boss/godot_wyvern_boss.gd`.
  - Expone grupos organizados en el Inspector:
    - `@export_group("Modelo 3D")`: Ruta del archivo GLB (`wyvern.glb`), escala (`Vector3(1.2, 1.2, 1.2)`), rotación visual.
    - `@export_group("Animación")`: Nombre de animación activa (`Walk`, `Run`, `Death`), velocidad de reproducción (`animation_speed`), toggle para reproducir en editor (`play_in_editor`).
    - `@export_group("Colisión y Físicas")`: Activación de colisión (`enable_collision`), radio de cápsula (`collider_radius`), altura (`collider_height`), offset vertical (`collider_offset_y`).
    - `@export_group("Identidad y UI 3D")`: Visibilidad de cartel (`show_boss_label`), nombre (`boss_name = "JEFE: WYVERN DRAGON"`), color del texto (`label_color`), tamaño de fuente (`label_font_size`), offset de altura (`label_offset_y`).
- **RF-02 (Escena Prefabricada Reutilizable)**:
  - Crear `res://src/scenes/bosses/wyvern_boss.tscn` con nodo raíz `GodotWyvernBoss` en modo `@tool`.
  - La escena tiene preconfigurados los nodos visuales y de colisión para que el diseñador pueda arrastrarla a cualquier nivel (bosque, mazmorra, arena).
- **RF-03 (Instanciación Visual en `forest_level.tscn`)**:
  - Eliminar la generación por código de `_setup_wyvern_boss()` en `forest_level.gd`.
  - Colocar una instancia de `wyvern_boss.tscn` directamente en la jerarquía de `forest_level.tscn` bajo `SubViewportContainer/SubViewport/World/WyvernBoss`.
  - Transform inicial colocado en el claro norte (`position = Vector3(0.0, 0.0, -8.0)`, `scale = Vector3(1.2, 1.2, 1.2)`).
- **RF-04 (Vinculación Reactiva en `forest_level.gd`)**:
  - Exponer `@export var wyvern_boss_node: GodotWyvernBoss`.
  - En `_ready()`, enlazar directamente con `wyvern_boss_node` o fallback a `_world.get_node_or_null("WyvernBoss")`. Cero instanciación procedimental oculta.
- **RF-05 (Live Preview en Editor)**:
  - En modo `@tool`, cualquier cambio en el Inspector (nombre, color de label, radio de colisión, escala, animación) se actualiza de forma inmediata en el visor 3D de Godot.
- **RF-06 (Suite de Pruebas Unitarias)**:
  - Crear `game/tests/unit/test_wyvern_boss.gd` validando instanciación, reactividad en modo tool, jerarquía de nodos, colisión y compatibilidad.

## 3. Criterios de Aceptación
- Al abrir `forest_level.tscn` en Godot, el Wyvern se ve renderizado en el claro 3D con su cartel y collider visible.
- El diseñador puede mover al Wyvern libremente con el gizmo 3D.
- Cero código de spawn procedural en `forest_level.gd`.
- La suite completa de pruebas unitarias pasa al 100% verde (`.\test.cmd`).
