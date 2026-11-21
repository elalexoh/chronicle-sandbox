# Plan Técnico: Eliminación del Cubito Duplicado en el Showroom de Animaciones

- **ID**: `60-fix-showroom-duplicate-character-cubito`
- **Fase SDD**: Plan (Fase 2)
- **Fecha**: 2026-11-15

---

## 1. Arquitectura Técnica y Estrategia de Solución

Para erradicar la superposición de avatares en `ShowroomPlayer`:

```mermaid
flowchart TD
    subgraph Controller ["GodotPlayerController"]
        Ready["_ready()"] --> CheckSetup{"¿_locomotion_core == null?"}
        CheckSetup -->|Sí| Setup["setup(null, 1.4, 0.35)"]
        CheckSetup -->|No| SkipSetup["Omitir setup"]

        Setup --> CheckPivot{"¿_visual_pivot existe?"}
        CheckPivot -->|Sí| ReusePivot["Reutilizar y vaciar hijos viejos"]
        CheckPivot -->|No| CreatePivot["Crear nuevo VisualPivot"]

        Setup --> PropagateModel["_visual_config.model_resource_path = character_model_path"]
    end

    subgraph Showroom ["AnimationShowroomLevel"]
        ShowroomReady["_setup_player()"] --> CheckPlayerConfigured{"¿_player ya configurado?"}
        CheckPlayerConfigured -->|Sí| AdjustFlags["Ajustar lock_horizontal y switch_model"]
        CheckPlayerConfigured -->|No (Fallback)| FallbackSetup["_player.setup(null, 1.2, 0.35)"]
    end
```

---

## 2. Modificaciones Específicas en Archivos

### 2.1 [game/src/adapters/godot_player_controller.gd](file:///e:/www/Deeply/clone-ffcc/game/src/adapters/godot_player_controller.gd)
1. **Idempotencia de `_build_character_nodes(height, radius)`**:
   - Verificar si `get_node_or_null("CollisionShape3D")` ya existe. Si existe, actualizar su `shape.height` y `shape.radius` en lugar de agregar otro nodo.
   - Verificar si `_visual_pivot` o `get_node_or_null("VisualPivot")` ya existe. Si existe, reutilizarlo y liberar cualquier nodo hijo huérfano (`child.queue_free()`).
2. **Prioridad de `character_model_path` en `setup()`**:
   - Tras crear `_visual_config = CharacterVisualConfig.new()`, verificar:
     ```gdscript
     if character_model_path != "" and ResourceLoader.exists(character_model_path):
         _visual_config.model_resource_path = character_model_path
     ```
   - De este modo, desde la primera inicialización se instancia el modelo correcto sin requerir instanciar el cubito por defecto.
3. **Idempotencia en llamadas repetidas a `setup()`**:
   - Si `_visual_adapter != null`, liberar o reconfigurar limpiamente para evitar fugas o rigs superpuestos.

### 2.2 [game/src/scenes/showroom/animation_showroom_level.gd](file:///e:/www/Deeply/clone-ffcc/game/src/scenes/showroom/animation_showroom_level.gd)
1. **Evitar doble `setup()` innecesario**:
   - En `_setup_player()`:
     ```gdscript
     if _player.get_locomotion_core() == null:
         _player.setup(null, 1.2, 0.35)
     ```
   - Solo invocar `setup()` si el jugador fue creado dinámicamente con `GodotPlayerController.new()` sin haber pasado por el árbol de la escena.
   - Establecer `_player.set_lock_horizontal_movement(true)`.

### 2.3 [game/tests/unit/test_animation_showroom.gd](file:///e:/www/Deeply/clone-ffcc/game/tests/unit/test_animation_showroom.gd)
- Añadir test unitario que verifique que bajo `ShowroomPlayer` existe un único `VisualPivot` y que no hay múltiples mallas de personaje (`KenneyCharacterGLB` y `DuraznoCharacter`) coexistiendo simultáneamente.

---

## 3. Plan de Pruebas y Verificación

1. `.\test.cmd` para ejecutar la suite completa de pruebas automatizadas.
2. Comprobar que todos los 284+ tests pasen en verde.
3. Actualizar la base de conocimiento en `docs/contexto_proyecto.md`.
