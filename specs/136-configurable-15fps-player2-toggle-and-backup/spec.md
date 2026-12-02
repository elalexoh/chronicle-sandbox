# Especificación: 15 FPS Stepped Configurable, Toggle de Player 2 y Backup de Durazno

- **ID**: `136-configurable-15fps-player2-toggle-and-backup`
- **Estado**: Completado
- **Fecha**: 2026-12-01

## 1. Objetivo y Resumen
1. Activar la cuantización real a **15 FPS (stepped)** en runtime dentro de `GodotCharacterVisualAdapter`, controlada desde la opción existente `"Animación Clásica DS (15 FPS / 60 FPS)"` del menú in-game.
2. Añadir la opción **"Aliado IA (Player 2)"** en el menú de Configuración in-game (`StartMenuCore` + `PlayerSessionCore` + `GodotPauseMenuHost` + `GodotPartyOrchestrator`), **desactivada por defecto**, permitiendo activar o desactivar al segundo personaje en tiempo real y entre escenas.
3. Realizar un backup completo de los modelos y animaciones actuales de Durazno (`game/assets/models/characters/durazno/`) en `archive/backup_durazno/` antes de futuras modificaciones en Blender.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Stepped 15 FPS Configurable en Runtime)**:
  - Cuando `CharacterVisualConfig.animation_fps <= 15.5`, `GodotCharacterVisualAdapter._apply_gltf_animation()` aplica `seek(quantized_time, true)` también en runtime dentro del `SceneTree` para locomoción (`WALK`, `RUN`, `LANDING`, `Durazno_Charge_Walk`), y el *bobbing* vertical de Durazno usa el tiempo cuantizado `stepped_time`.
  - Cuando `animation_fps > 15.5` (`60 FPS`), el `AnimationPlayer` reproduce de forma continua sin `seek` forzado.
- **RN-02 (Toggle de Player 2 / Aliado IA)**:
  - `PlayerSessionCore.is_ally_enabled()` y `StartMenuCore.is_ally_enabled()` inician en `false` por defecto.
  - `GodotPauseMenuHost` incluye la fila `"Aliado IA (Player 2)"` (`"Activo"` / `"Desactivado"`) sin alterar los índices `0..10` existentes de la tabla JRPG.
  - `GodotPartyOrchestrator.set_ally_enabled(false)` deshabilita al aliado (`visible = false`, `PROCESS_MODE_DISABLED`, `enable_auto_physics_step(false)`), fuerza a `Durazno` como líder activo si el líder era `Cruzado`, y actualiza `has_active_party = false` en el jugador.
  - `GodotPartyOrchestrator.set_ally_enabled(true)` habilita/instancia al aliado en escena y restaura `has_active_party = true`.
- **RN-03 (Backup de Durazno)**: Respaldar `game/assets/models/characters/durazno/*` en `archive/backup_durazno/` antes de cualquier intervención en Blender.

## 3. Escenarios y Criterios de Aceptación
- **Escenario 1**: Cambiar `Animación Clásica DS` entre `15 FPS` y `60 FPS` actualiza `CharacterVisualConfig.animation_fps` y activa/desactiva el `seek` cuantizado en `GodotCharacterVisualAdapter`.
- **Escenario 2**: Al iniciar un nivel con `PlayerSessionCore` por defecto, el Aliado IA (Player 2) está desactivado; al activarlo desde Opciones in-game, aparece y se reactiva en el nivel.
- **Escenario 3**: Existe copia íntegra de los assets actuales de Durazno en `archive/backup_durazno/`.
