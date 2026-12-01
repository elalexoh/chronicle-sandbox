# Especificación: Integración de Gitflow Workflow en el Proceso SDD

- **ID**: `132-gitflow-workflow-integration`
- **Estado**: Completado
- **Fecha**: 2026-12-01

## 1. Objetivo y Resumen
Integrar formalmente **Gitflow Workflow** en el proceso de desarrollo Spec-Driven Development (SDD) de `clone-ffcc`, utilizando Git estándar mediante un script Clean CLI propio (`.\gitflow.cmd`), sin dependencias externas (`git-flow` AVH), junto con la actualización de las reglas del agente (`.agents/AGENTS.md`), las skills SDD (`.agents/skills/sdd-*`) y la base de conocimiento (`docs/contexto_proyecto.md`). Incluye la consolidación previa de los cambios pendientes en `development` antes de operar bajo ramas `feature/<NN-feature>`.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Ramas Permanentes)**: `main` (estado estable de hitos/releases) y `development` (integración continua). Queda prohibido implementar features directamente sobre `main` o `development`.
- **RN-02 (1 Rama `feature/` por Spec SDD)**: Cada especificación `specs/<NN-feature>/` se desarrolla en una rama `feature/<NN-feature>` creada desde `development`, y se integra de vuelta a `development` mediante `git merge --no-ff` al completar `sdd-implement`.
- **RN-03 (Ramas `release/<nombre>`)**: Se crean desde `development` para estabilizar un hito. Al finalizar, se ejecutan `.\test.cmd`, merge `--no-ff` hacia `main`, tag anotado opcional/automático `v<nombre>` y back-merge `--no-ff` hacia `development`.
- **RN-04 (Ramas `hotfix/<slug>`)**: Se crean desde `main` para correcciones urgentes. Al finalizar, se ejecutan `.\test.cmd`, merge `--no-ff` hacia `main` y back-merge `--no-ff` hacia `development`.
- **RN-05 (Interfaz Clean CLI `.\gitflow.cmd`)**: Script autocontenido en raíz del repositorio con subcomandos simples:
  - `.\gitflow.cmd status`
  - `.\gitflow.cmd feature start <NN-feature>`
  - `.\gitflow.cmd feature finish [<NN-feature>]`
  - `.\gitflow.cmd release start <nombre>`
  - `.\gitflow.cmd release finish [<nombre>]`
  - `.\gitflow.cmd hotfix start <slug>`
  - `.\gitflow.cmd hotfix finish [<slug>]`
- **RN-06 (Compuerta de Calidad y Seguridad)**:
  - Todo `start` verifica que el árbol de trabajo esté limpio (`git status --porcelain` vacío) y actualiza/parte desde la rama base correcta (`development` o `main`).
  - Todo `finish` ejecuta `.\test.cmd` antes de realizar cualquier merge; si las pruebas fallan, aborta sin alterar las ramas base y devuelve código de salida distinto de `0`.
  - Tras un `finish` exitoso, elimina la rama temporal local (`git branch -d`).
- **RN-07 (Integración en Reglas y Skills SDD)**:
  - `.agents/AGENTS.md` documenta la regla obligatoria de Gitflow + SDD.
  - `.agents/skills/sdd-specify/SKILL.md` indica crear/cambiar a `feature/<NN-feature>` al iniciar la spec.
  - `.agents/skills/sdd-implement/SKILL.md` exige trabajar en `feature/<NN-feature>` y cerrar la rama con `.\gitflow.cmd feature finish` tras pasar `.\test.cmd`.
  - `docs/contexto_proyecto.md` documenta el flujo Gitflow y los comandos Clean CLI de `.\gitflow.cmd`.
- **RN-08 (Consolidación Inicial en `development`)**: Antes de abrir `feature/132-gitflow-workflow-integration`, consolidar en `development` los cambios pendientes actuales del repositorio (specs 100-131 y código asociado) verificando `.\test.cmd`.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Iniciar una rama feature desde development
- **Dado** que el repositorio está en `development` (o en otra rama con working tree limpio)
- **Cuando** se ejecuta `.\gitflow.cmd feature start 132-gitflow-workflow-integration`
- **Entonces** el script verifica working tree limpio, cambia a `development` y crea `feature/132-gitflow-workflow-integration`.

### Escenario 2: Finalizar una rama feature con pruebas en verde
- **Dado** que estoy en `feature/<NN-feature>` con todos los cambios commiteados
- **Cuando** se ejecuta `.\gitflow.cmd feature finish`
- **Entonces** el script ejecuta `.\test.cmd`, al pasar hace `checkout development` y `merge --no-ff feature/<NN-feature>`, y elimina la rama local `feature/<NN-feature>`.

### Escenario 3: Bloqueo de finish cuando fallan las pruebas o hay cambios sin commitear
- **Dado** que estoy en `feature/<NN-feature>` con cambios sin commitear o con `.\test.cmd` fallando
- **Cuando** se ejecuta `.\gitflow.cmd feature finish`
- **Entonces** el script aborta con mensaje claro y código de salida `1` sin tocar `development`.

## 4. Casos Borde y Manejo de Errores
- Rama destino ya existente al hacer `start`: abortar con error claro (o indicar usar `git checkout`).
- Ejecutar `finish` sin estar en una rama `feature/`, `release/` o `hotfix/` (y sin pasar argumento): abortar con error claro.
- Conflictos de merge durante `finish`: detener el proceso indicando al usuario resolver conflictos manualmente antes de continuar.

## 5. Fuera de Alcance (Out of Scope)
- Push automático obligatorio a `origin` en `finish` (el push queda bajo decisión explícita o comando separado).
- Instalación de herramientas externas como `git-flow` AVH o Husky/Node.
