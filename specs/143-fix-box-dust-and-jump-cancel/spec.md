# Especificación: Corrección de Polvo Continuo en Caja Empujable y `jump_velocity_fx32` en `GodotPlayerController`

- **ID**: `143-fix-box-dust-and-jump-cancel`
- **Estado**: Completado
- **Fecha**: 2026-12-02

## 1. Objetivo y Resumen
1. Corregir el bug por el cual `GodotPushableBox` continúa emitiendo `DustParticles` indefinidamente después de detener el empuje/jale o al aterrizar:
   - `PushableBoxCore` debe exponer `clear_moving()` para limpiar `_is_moving = false` cuando la caja no está siendo movida activamente en el tick.
   - `GodotPushBoxOrchestrator` debe invocar `core.clear_moving()` cuando la caja no está activa en `STATE_PUSHING` / `STATE_PULLING` en ese frame.
   - `GodotPushableBox.trigger_land_feedback()` debe usar un temporizador breve (`_land_dust_timer_sec`) evaluado en `sync_from_core()` / `_process()` en lugar de dejar `_dust_particles.emitting = true` permanentemente.
2. Corregir el error en `GodotPlayerController.step_physics()` (línea 1345) donde se intentaba acceder a `_locomotion_config.jump_velocity_fx32` (propiedad inexistente tras la migración métrica) durante el *jump-cancel* de `ATTACK_3`, reemplazándolo por `_locomotion_config.jump_velocity`.

## 2. Criterios de Aceptación
- Cuando el jugador deja de empujar o jalar una `GodotPushableBox`, `_core.is_moving()` pasa a `false` y `_dust_particles.emitting` se apaga.
- Al aterrizar, `trigger_land_feedback()` emite polvo solo durante el breve intervalo configurado y luego se apaga.
- Al ejecutar `GodotPlayerController.step_physics()` con `jump_cancelled == true` en el suelo, no se produce error de propiedad inexistente y `velocity.y` toma `_locomotion_config.jump_velocity`.
- `.\test.cmd` pasa al 100% sin errores ni regresiones.
