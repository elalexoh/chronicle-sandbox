# Tareas: 7 Hechizos Arcanos y Altar Oficial de Crónica

- **ID**: `specs/37-seven-arcane-spells-and-chronicle-altar`
- **Estado**: Completado

- [x] **T1: Eliminar nodo estático duplicado en el Bosque**:
  - Remover el nodo `Crystal` instanciado en `game/levels/forest/forest_level.tscn`.
  - Agregar limpieza defensiva en `game/levels/forest/forest_level.gd` para asegurar que solo exista el `_chronicle_prop` dinámico.
- [x] **T2: Definir los 7 elementos y magicites arcanos en Core**:
  - Actualizar `game/src/core/magic/magic_spell_config.gd` con `PYRA`, `CRIO`, `FULGOR`, `CEFIRO`, `VITA`, `GRAVITAS`, `LUMEN` y sus colores/nombres.
  - Actualizar `game/src/core/loot/inventory_core.gd` con soporte para provisionar los 7 magicites en desarrollo.
- [x] **T3: Actualizar resonancia elemental de la Crónica**:
  - Actualizar `game/src/core/props/chronicle_core.gd` con los 7 colores de resonancia y mensajes de estado.
- [x] **T4: Consagrar la Crónica como Altar Oficial en la Arena**:
  - Modificar `game/src/adapters/godot_combat_arena_adapter.gd` para reemplazar la esfera básica por `GodotChronicleProp`.
- [x] **T5: Sincronizar el Tutorial (Main)**:
  - Verificar que `game/src/scenes/main.gd` maneje el Altar de Crónica de forma limpia sin solapamientos.
- [x] **T6: Pruebas unitarias de los 7 hechizos y unicidad del cristal**:
  - Crear `game/tests/unit/test_seven_arcane_spells.gd` y ejecutar `.\test.cmd`.
- [x] **T7: Actualizar documentación del proyecto**:
  - Reflejar la nueva especificación y los 7 elementos en `docs/contexto_proyecto.md`.
