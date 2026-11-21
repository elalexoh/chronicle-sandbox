# Tasks 67: Hub como Escena Principal, Portal de Retorno de Cristal y Pulido de Navegación

- [x] Establecer `hub_level.tscn` como la escena principal (`run/main_scene`) en `project.godot`.
- [x] Refactorizar la navegación por botones en `boot_selector.gd` para ser dinámica en base a `_nav_buttons.size()`.
- [x] Crear el adaptador de portal de retorno `res://src/adapters/level/return_crystal_portal.gd` con arco luminoso, cristal animado y detección `Area3D`.
- [x] Integrar `ReturnCrystalPortal` en `tutorial_level.gd`, habilitar `auto_physics_step` y restaurar transición `DIAMOND_WIPE` entre stages.
- [x] Integrar `ReturnCrystalPortal` en `forest_level.gd` y conectar la interacción del cristal para regresar al Hub.
- [x] Renombrar nivel a "ZONA PROTOTIPO" en `inicio_level.gd` e integrar `ReturnCrystalPortal`.
- [x] Integrar `ReturnCrystalPortal` y retorno al Hub en `animation_showroom_level.gd`.
- [x] Crear suite de pruebas unitarias `game/tests/unit/test_return_crystal_portal.gd`.
- [x] Ejecutar la suite completa de pruebas unitarias (`.\test.cmd`) con resultado 100% verde.
