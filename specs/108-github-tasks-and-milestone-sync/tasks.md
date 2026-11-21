# Tareas: Gestión de Planificación y Avances con GitHub Issues/Projects (SDD)

- **Spec**: `specs/108-github-tasks-and-milestone-sync/spec.md`
- **Plan**: `specs/108-github-tasks-and-milestone-sync/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Documentación del Primer Hito (Mazmorra Tutorial) y Contratos
- [x] **T01**: Crear `docs/roadmap/hito_01_mazmorra_tutorial.md` documentando el **Hito 1: Mazmorra Tutorial** (`stage_01_movement` a `stage_05_magic`, flujo completo, transición a Hub/Salida y verificación) desglosado en Features (`[H1-F01]`..`[H1-Fxx]`) y **tareas atómicas** (`[H1-Fxx-Tyy]`) con archivo objetivo y criterio de verificación.
- [x] **T02**: Crear etiquetas estándar en el contrato y el Fake de pruebas (`tools/tests/test_github_sync.ps1` con `FakeGhExecutor`) para validar parseo, idempotencia y manejo de errores sin red.

## Fase 2: Implementación de Herramientas Clean CLI
- [x] **T03**: Implementar `tools/github_sync.ps1` con parseo del roadmap, soporte `-Status`, `-DryRun`, `-Sync`, idempotencia por prefijo `[ID]` y detección de `gh` no instalado / sin autenticar.
- [x] **T04**: Crear wrapper Clean CLI `sync-tasks.cmd` en la raíz del proyecto para ejecutar consulta/sincronización en una sola línea legible.

## Fase 3: Pruebas Unitarias, Prueba Real en GitHub y Documentación
- [x] **T05**: Ejecutar `tools/tests/test_github_sync.ps1` verificando 100% de los casos de prueba con `FakeGhExecutor` y validar `-DryRun` sobre `docs/roadmap/hito_01_mazmorra_tutorial.md`.
- [x] **T06**: Verificar/instalar y autenticar `gh` CLI en el entorno (`gh auth status`), ejecutar la prueba real `.\sync-tasks.cmd -Sync` contra `elalexoh/chronicle-sandbox` para crear el Milestone `Hito 1: Mazmorra Tutorial` con sus Features y Tareas Atómicas.
- [x] **T07**: Ejecutar `.\test.cmd` para confirmar sin regresiones (458/458) y actualizar `docs/contexto_proyecto.md` (Matriz Canónica y sección de Planificación).
