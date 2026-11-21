# Plan 67: Hub como Escena Principal, Portal de Retorno de Cristal y Pulido de Navegación

## Arquitectura y Componentes
1. **Configuración del Motor**:
   - `project.godot`: Modificar `application/run/main_scene` a `"res://levels/hub/hub_level.tscn"`.
2. **Adaptador Reutilizable de Portal**:
   - `src/adapters/level/return_crystal_portal.gd`:
     - Nodo `Node3D` con arco (`TorusMesh`), cristal flotante (`CylinderMesh` / `PrismMesh`), cartel billboard 3D y `Area3D` con `CollisionShape3D`.
     - Señal `return_requested` disparada por proximidad de cuerpo del jugador (`body_entered`).
3. **Integración en Escenas**:
   - `levels/tutorial/tutorial_level.gd`:
     - Instanciar `GodotScreenTransitionAdapter`.
     - Implementar `_setup_hub_return_portal()` en posición sur (`Vector3(0, 0, 7.5)`).
     - Habilitar `player.enable_auto_physics_step(true)`.
     - Animar swaps de stage con `DIAMOND_WIPE`.
   - `levels/forest/forest_level.gd`:
     - Instanciar `ReturnCrystalPortal` en `Vector3(0, 0, 10.0)`.
     - Interacción con cristal activa retorno al Hub con transición `DIAMOND_WIPE`.
   - `levels/inicio/inicio_level.gd`:
     - Renombrar títulos a "ZONA PROTOTIPO".
     - Reemplazar destino de salida de `boot_selector.tscn` a `hub_level.tscn`.
     - Instanciar `ReturnCrystalPortal`.
   - `src/scenes/showroom/animation_showroom_level.gd`:
     - Instanciar `ReturnCrystalPortal` en `Vector3(0, 0, 4.5)`.
     - Conectar salida y tecla Escape a `hub_level.tscn`.
   - `src/scenes/boot_selector.gd`:
     - Cambiar navegación a dinámico por `_nav_buttons.size()`.
4. **Verificación**:
   - Pruebas unitarias en `game/tests/unit/test_return_crystal_portal.gd`.
   - Pruebas existentes en `game/tests/unit/test_boot_selector.gd`.
   - Ejecución de suite de tests headless (`.\test.cmd`).
