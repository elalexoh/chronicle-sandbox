# Tareas: Integración de Gitflow Workflow en el Proceso SDD

- **Spec**: `specs/132-gitflow-workflow-integration/spec.md`
- **Plan**: `specs/132-gitflow-workflow-integration/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Consolidación Inicial de `development`
- [x] **T01**: Verificar suite actual (`.\test.cmd`) y consolidar en `development` los cambios pendientes previos (specs 100-131 y código) con commit limpio.

## Fase 2: Implementación de Gitflow Clean CLI
- [x] **T02**: Crear `scripts/gitflow.ps1` con comandos `status`, `feature|release|hotfix start|finish`, validaciones de working tree limpio y gate `.\test.cmd`.
- [x] **T03**: Crear wrapper `gitflow.cmd` en la raíz del proyecto.

## Fase 3: Pruebas Automatizadas con Repo Sandbox y Fakes
- [x] **T04**: Crear `scripts/test_gitflow.ps1` con repositorio temporal aislado y fake `test.cmd` (pass/fail) cubriendo `feature`, `release`, `hotfix` y casos borde.
- [x] **T05**: Ejecutar `scripts/test_gitflow.ps1` y verificar todos los escenarios en verde.

## Fase 4: Integración en Reglas, Skills SDD y Documentación
- [x] **T06**: Actualizar `.agents/AGENTS.md`, `.agents/skills/sdd-specify/SKILL.md` y `.agents/skills/sdd-implement/SKILL.md` para exigir y guiar el flujo Gitflow.
- [x] **T07**: Actualizar `docs/contexto_proyecto.md` con la documentación de `.\gitflow.cmd` y el flujo Gitflow + SDD.
- [x] **T08**: Ejecutar `.\test.cmd` y cerrar la rama `feature/132-gitflow-workflow-integration` usando `.\gitflow.cmd feature finish`.
