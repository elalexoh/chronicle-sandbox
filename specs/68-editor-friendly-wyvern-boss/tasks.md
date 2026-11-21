# Tasks 68: Integración Editor-Friendly del Jefe Wyvern en Bosque Sagrado

- [x] Crear adaptador `@tool` `res://src/adapters/boss/godot_wyvern_boss.gd` con `@export` estructurados y live preview en editor.
- [x] Crear escena prefabricada `res://src/scenes/bosses/wyvern_boss.tscn`.
- [x] Refactorizar `game/levels/forest/forest_level.gd` para eliminar spawn procedural y exponer `@export var wyvern_boss_node: GodotWyvernBoss`.
- [x] Instanciar `wyvern_boss.tscn` en `game/levels/forest/forest_level.tscn` bajo el nodo `World`.
- [x] Crear suite de pruebas unitarias `game/tests/unit/test_wyvern_boss.gd`.
- [x] Ejecutar `.\test.cmd` y verificar que 100% de pruebas pasen en verde.
- [x] Actualizar `docs/contexto_proyecto.md` con el nuevo componente en la Matriz Canónica.
