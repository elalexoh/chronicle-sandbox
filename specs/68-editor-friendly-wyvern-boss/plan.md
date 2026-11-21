# Plan 68: Integración Editor-Friendly del Jefe Wyvern en Bosque Sagrado

## Arquitectura y Componentes
1. **Adaptador `GodotWyvernBoss` (`@tool`)**:
   - Ubicación: `res://src/adapters/boss/godot_wyvern_boss.gd`
   - Responsabilidades:
     - Renderizar la malla GLB de Wyvern bajo un pivote visual.
     - Gestionar el `AnimationPlayer` interno (con setters reactivos para previsualizar animaciones en editor).
     - Configurar `StaticBody3D` y `CollisionShape3D` (`CapsuleShape3D`) reactivo a los parámetros de radio/altura.
     - Configurar `Label3D` billboard 3D con nombre de jefe, color y tipografía.
2. **Escena Prefabricada `wyvern_boss.tscn`**:
   - Ubicación: `res://src/scenes/bosses/wyvern_boss.tscn`
   - Nodo raíz `GodotWyvernBoss` que autoconfigura la estructura visual y de físicas.
3. **Refactorización de `forest_level.gd`**:
   - Eliminar método procedural `_setup_wyvern_boss()`.
   - Exponer `@export var wyvern_boss_node: GodotWyvernBoss`.
   - Limpiar variables obsoletas de spawn procedural en `forest_level.gd`.
4. **Instanciación en `forest_level.tscn`**:
   - Agregar `[ext_resource type="PackedScene" path="res://src/scenes/bosses/wyvern_boss.tscn" id="wyvern_boss_scene"]`.
   - Instanciar el nodo `WyvernBoss` bajo `SubViewportContainer/SubViewport/World`.
   - Posición inicial: `(0.0, 0.0, -8.0)`, escala: `(1.2, 1.2, 1.2)`.
5. **Pruebas y Verificación**:
   - Crear `game/tests/unit/test_wyvern_boss.gd`.
   - Correr suite unificada `.\test.cmd`.
