# Plan Técnico: Integración de Gitflow Workflow en el Proceso SDD

- **Spec Asociada**: `specs/132-gitflow-workflow-integration/spec.md`
- **Fecha**: 2026-12-01

## 1. Arquitectura y Diseño de Solución
Se implementará un flujo Gitflow 100% basado en **Git estándar** encapsulado en un wrapper Clean CLI (`gitflow.cmd` + lógica estructurada en `scripts/gitflow.ps1`), evitando dependencias externas y manteniendo comandos de una sola línea auditable.
Para garantizar verificabilidad sin mutar el repositorio real durante pruebas automatizadas, `scripts/gitflow.ps1` encapsulará las validaciones de estado, parseo de argumentos y reglas de transición en funciones puras/testables mediante Pester o un runner de pruebas temporal sobre un repositorio Git aislado en `%TEMP%` (o flag `-DryRun` / repo sandbox).

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `gitflow.cmd` | Crear | Punto de entrada Clean CLI en Windows (`.\gitflow.cmd <subcomando>`). |
| `scripts/gitflow.ps1` | Crear | Lógica Gitflow (`status`, `feature/release/hotfix start|finish`), validaciones y gate `.\test.cmd`. |
| `scripts/test_gitflow.ps1` | Crear | Pruebas automatizadas en repo Git temporal aislado con fake de `test.cmd` (éxito y fallo). |
| `.agents/AGENTS.md` | Modificar | Añadir regla obligatoria de Gitflow Workflow integrado con SDD. |
| `.agents/skills/sdd-specify/SKILL.md` | Modificar | Indicar creación/uso de rama `feature/<NN-feature>` al iniciar spec. |
| `.agents/skills/sdd-implement/SKILL.md` | Modificar | Exigir rama `feature/<NN-feature>` y cierre vía `.\gitflow.cmd feature finish`. |
| `docs/contexto_proyecto.md` | Modificar | Documentar `.\gitflow.cmd` y la política Gitflow en el stack/flujo. |

## 3. Contratos e Interfaz CLI
- `.\gitflow.cmd status` — Muestra rama actual, tipo Gitflow y estado del working tree.
- `.\gitflow.cmd feature start <NN-feature>` — Crea `feature/<NN-feature>` desde `development`.
- `.\gitflow.cmd feature finish [<NN-feature>]` — Ejecuta `.\test.cmd`, merge `--no-ff` a `development` y borra rama local.
- `.\gitflow.cmd release start <version>` — Crea `release/<version>` desde `development`.
- `.\gitflow.cmd release finish [<version>]` — Ejecuta `.\test.cmd`, merge `--no-ff` a `main`, tag `v<version>`, back-merge `--no-ff` a `development` y borra rama local.
- `.\gitflow.cmd hotfix start <slug>` — Crea `hotfix/<slug>` desde `main`.
- `.\gitflow.cmd hotfix finish [<slug>]` — Ejecuta `.\test.cmd`, merge `--no-ff` a `main`, back-merge `--no-ff` a `development` y borra rama local.

## 4. Estrategia de Pruebas y Mocks (Obligatorio)
- **Mocks / Fakes requeridos**:
  - Repositorio Git bare + clone temporal en `%TEMP%` para aislar completamente el repo real.
  - Scripts `test.cmd` simulados (uno que retorna `0` y otro que retorna `1`) para validar el gate de pruebas en `finish`.
- **Casos de prueba automatizados (`scripts/test_gitflow.ps1`)**:
  1. `feature start` desde `development` crea `feature/<slug>`.
  2. `feature finish` con fake `test.cmd` exitoso realiza merge `--no-ff` en `development` y borra la rama `feature/`.
  3. `feature finish` con fake `test.cmd` fallido aborta sin hacer merge a `development`.
  4. `start` o `finish` con working tree sucio aborta con código de error `1`.
  5. `release start` / `release finish` actualiza `main` (con tag) y hace back-merge a `development`.
  6. `hotfix start` / `hotfix finish` parte de `main`, mergea a `main` y hace back-merge a `development`.
- **Verificación de integración**:
  - Ejecutar `.\test.cmd` del proyecto Godot para confirmar cero regresiones.
  - Usar el propio `.\gitflow.cmd feature finish 132-gitflow-workflow-integration` para cerrar esta spec.

## 5. Riesgos y Consideraciones Técnicas
- **Working tree actual sucio**: Se consolidarán primero los cambios pendientes en `development` antes de abrir `feature/132-gitflow-workflow-integration`.
- **PowerShell ExecutionPolicy**: `gitflow.cmd` invocará `powershell.exe -NoProfile -ExecutionPolicy Bypass -File ...` para funcionar sin fricción en cualquier máquina Windows.
