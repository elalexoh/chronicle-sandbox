# Plan Técnico: Gestión de Planificación y Avances con GitHub Issues/Projects (SDD)

- **Spec Asociada**: `specs/108-github-tasks-and-milestone-sync/spec.md`
- **Fecha**: 2026-11-21

## 1. Arquitectura y Diseño de Solución

La solución adopta una arquitectura desacoplada **Roadmap-as-Code + GitHub CLI (`gh`)** para que los agentes de IA operen con mínimo consumo de tokens y sin dependencias de terceros de pago:

1. **Documento Canónico del Hito (`docs/roadmap/hito_01_mazmorra_tutorial.md`)**:
   - Define el Milestone (`Hito 1: Mazmorra Tutorial`), las Features/Specs que lo componen y la lista de **tareas atómicas** con ID único (`[H1-Fxx-Tyy]`), etiquetas (`sdd:task`, `area:...`), archivo objetivo y criterio de verificación.
2. **Motor de Sincronización Desacoplado (`tools/github_sync.ps1`) + Wrapper Clean CLI (`sync-tasks.cmd`)**:
   - Parsea el documento del hito (o un `specs/<NN-feature>/tasks.md`) en un modelo estructurado (`MilestoneSpec`, `FeatureSpec`, `AtomicTask`).
   - Invoca un adaptador de salida (`Invoke-GhCommand` inyectable) para consultar estado existente en GitHub e implementar **idempotencia** (RN-04): si el Milestone o el Issue con el prefijo `[ID]` ya existen, actualiza en lugar de duplicar.
   - Expone modos:
     - `.\sync-tasks.cmd -Status`: Consulta rápida de hitos e ítems abiertos (Austeridad de Tokens).
     - `.\sync-tasks.cmd -DryRun`: Simula las operaciones sin mutar GitHub.
     - `.\sync-tasks.cmd -Sync`: Crea/actualiza Milestones, Issues padre (`sdd:feature`) e Issues de tareas atómicas (`sdd:task`) en `elalexoh/chronicle-sandbox`.
3. **Integración SDD**:
   - Al completar una tarea en `sdd-implement` (tras pasar `.\test.cmd`), el agente marca `[x]` en `tasks.md` y cierra el Issue correspondiente en GitHub.

## 2. Archivos a Crear / Modificar

| Archivo | Acción (Crear/Modificar) | Responsabilidad |
| :--- | :--- | :--- |
| `docs/roadmap/hito_01_mazmorra_tutorial.md` | Crear | Definición del Primer Hito (Mazmorra Tutorial) desglosado en Features y Tareas Atómicas |
| `tools/github_sync.ps1` | Crear | Lógica de parseo, idempotencia, formateo Clean CLI e invocación inyectable a `gh` |
| `sync-tasks.cmd` | Crear | Script corto Clean CLI para ejecutar sincronización y consulta de estado |
| `tools/tests/test_github_sync.ps1` | Crear | Suite de pruebas unitarias con Fake/Mock de `gh` CLI |
| `docs/contexto_proyecto.md` | Modificar | Registrar el flujo de planificación en GitHub y añadir la entrada en la Matriz Canónica |

## 3. Contratos, Modelos e Interfaces

### Formato de Identificación Idempotente en GitHub
- **Milestone**: `<Nombre del Hito>` (ej. `Hito 1: Mazmorra Tutorial`)
- **Issue Padre (Feature)**: `[H1-F01] <Título de la Feature>` con etiqueta `sdd:feature` y cuerpo enlazando la lista de tareas atómicas.
- **Issue Hijo (Tarea Atómica)**: `[H1-F01-T01] <Descripción breve>` con etiquetas `sdd:task` + `area:<capa>`, asignado al mismo Milestone, con cuerpo:
  - `Parent Feature`: `#<numero_issue_padre>`
  - `Archivo objetivo`: `<ruta>`
  - `Criterio de verificación`: `<comando/prueba>`

### Contrato de Inyección para Pruebas (`tools/github_sync.ps1`)
```powershell
# Firma del ejecutor inyectable (por defecto llama a `gh`, en tests se reemplaza por Fake)
[scriptblock]$GhExecutor = { param([string[]]$GhArgs) & gh @GhArgs }
```

## 4. Estrategia de Pruebas y Mocks (Obligatorio)
- **Mocks / Fakes requeridos**:
  - `FakeGhExecutor` en `tools/tests/test_github_sync.ps1`: simula respuestas JSON de `gh api` / `gh issue list` y registra las llamadas realizadas sin requerir red ni autenticación real.
- **Casos de prueba unitarios**:
  - Parseo correcto de `docs/roadmap/hito_01_mazmorra_tutorial.md` (Milestone, Features y Tareas Atómicas `[H1-Fxx-Tyy]`).
  - Idempotencia (RN-04): si `[H1-F01-T01]` ya existe en la respuesta del Fake, no se emite comando `gh issue create`.
  - Manejo de error cuando `gh` no está instalado o `gh auth status` falla (reporte claro sin mutaciones).
  - Modo `-DryRun`: verifica que no se ejecutan mutaciones en GitHub.
- **Verificación manual / integración**:
  - Ejecutar `.\test.cmd` (regresión de Godot en 458/458).
  - Ejecutar `powershell -ExecutionPolicy Bypass -File tools/tests/test_github_sync.ps1` para validar los tests del sincronizador.
  - Con `gh` instalado y autenticado, ejecutar `.\sync-tasks.cmd -Sync` contra `elalexoh/chronicle-sandbox` y verificar el Milestone y los Issues en GitHub.

## 5. Riesgos y Consideraciones Técnicas
- **Prerrequisito `gh` CLI**: Actualmente `gh` no está instalado en el sistema; se documentará como paso explícito de setup previo a la prueba real en vivo.
- **Codificación UTF-8 en Windows PowerShell**: Forzar `[Console]::OutputEncoding = [System.Text.Encoding]::UTF8` al invocar `gh` para preservar tildes y caracteres en español.
- **Rate Limits**: Al sincronizar un hito, consultar una sola vez la lista de Milestones e Issues abiertos (`--limit 200`) antes de procesar cada ítem para minimizar llamadas a la API.
