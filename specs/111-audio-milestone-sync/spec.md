# Especificación: Hito 6 — Audio, SFX y Música Estilo NDS

- **ID**: `111-audio-milestone-sync`
- **Estado**: Completado
- **Fecha**: 2026-11-21

## 1. Objetivo y Resumen
Documentar el **Hito 6: Audio, SFX y Música NDS** en `docs/roadmap/hito_06_audio_sfx_bgm.md` hasta nivel de tareas atómicas y sincronizarlo en `elalexoh/chronicle-sandbox` antes de iniciar el ordenamiento del versionado Git en `development`.

## 2. Reglas de Negocio / Mecánicas
- **RN-01**: Seguir la arquitectura Clean Core (`AudioPort` + `FakeAudioPort` en `src/core/` y `GodotAudioAdapter` en `src/adapters/`).
- **RN-02**: Sincronización idempotente vía `.\sync-tasks.cmd -Sync` sin duplicar los 8 hitos previos.
