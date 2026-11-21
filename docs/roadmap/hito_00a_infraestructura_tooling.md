# Hito 0A: Infraestructura, UI Responsive, Showroom y Tooling

- **Milestone**: `Hito 0A: Infraestructura, UI y Tooling`
- **Objetivo**: Base transversal de arquitectura Clean Core, runner headless, UI responsive, transiciones, telemetría, Showroom de inspección y planificación en GitHub.

## [H0A-F01] Arquitectura Clean Core, Arranque y UI Responsive
- **Labels**: `sdd:feature`, `area:core`
- **Descripción**: Estructura hexagonal (`RefCounted` + Puertos + Adaptadores), runner `GutTestLite` (`.\test.cmd`), selector de arranque, transiciones y escalado responsive.
  - [x] `[H0A-F01-T01]` Runner headless `GutTestLite` (`.\test.cmd`) con suite unitaria e integración sin dependencia de SceneTree en `src/core/` | `area:tooling` | Archivo: `test.cmd` | Verificar: `.\test.cmd` (458/458)
  - [x] `[H0A-F01-T02]` `BootSelector`, `ScreenTransitionCore`, `HudViewportHostHelper` (UI responsive) y `PerformanceMonitorCore` | `area:adapters` | Archivo: `game/src/scenes/boot_selector.gd` | Verificar: `test_boot_selector.gd`, `test_screen_transition.gd`, `test_responsive_ui.gd`, `test_performance_monitor.gd`

## [H0A-F02] Showroom de Animaciones y Planificación GitHub SDD
- **Labels**: `sdd:feature`, `area:tooling`
- **Descripción**: Escena de inspección `AnimationShowroomLevel` (`OrbitInspectionCameraCore`) y sincronización multi-hito con GitHub Issues/Milestones (`.\sync-tasks.cmd`).
  - [x] `[H0A-F02-T01]` `AnimationShowroomLevel` + `OrbitInspectionCameraCore` (`@tool`, selector de modelos/animaciones y paridad de controles) | `area:scenes` | Archivo: `game/src/scenes/showroom/animation_showroom_level.gd` | Verificar: `test_animation_showroom.gd`, `test_orbit_inspection_camera.gd`
  - [x] `[H0A-F02-T02]` Sincronizador Clean CLI `sync-tasks.cmd` (`tools/github_sync.ps1`) con pruebas unitarias y `FakeGhExecutor` | `area:tooling` | Archivo: `tools/github_sync.ps1` | Verificar: `tools/tests/test_github_sync.ps1`
