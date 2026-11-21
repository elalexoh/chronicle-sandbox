# Plan Técnico: Planificación de Hitos 2–5 del Vertical Slice y Sincronización Multi-Hito

- **Spec Asociada**: `specs/109-vertical-slice-milestones-and-multi-sync/spec.md`
- **Fecha**: 2026-11-21

## 1. Arquitectura y Diseño de Solución
1. **Desglose Declarativo de Hitos 2–5 (`docs/roadmap/`)**:
   - Cada hito sigue el contrato Markdown de `tools/github_sync.ps1` (`Milestone`, `Objetivo`, Features `[H<N>-Fxx]` y Tareas Atómicas `[H<N>-Fxx-Tyy]` con área, archivo objetivo y criterio de verificación).
2. **Extensión Multi-Hito en `tools/github_sync.ps1`**:
   - Añadir `Resolve-RoadmapFiles -RoadmapPath <string>`: si `$RoadmapPath` está vacío, resuelve `docs/roadmap/hito_*.md` ordenados por nombre; si se especifica, devuelve solo ese archivo.
   - Iterar sobre la lista de archivos en `-Status`, `-DryRun` y `-Sync`.
   - En `Sync-RoadmapToGitHub`, respetar la idempotencia por prefijo `[H<N>-Fxx-Tyy]` contra `gh issue list --limit 500` para soportar el crecimiento de tareas sin duplicados.

## 2. Archivos a Crear / Modificar
| Archivo | Acción (Crear/Modificar) | Responsabilidad |
| :--- | :--- | :--- |
| `docs/roadmap/hito_02_aldea_hub.md` | Crear | Hito 2: Aldea / Hub Jugable (NPCs, Tienda, Forja/Equipo) |
| `docs/roadmap/hito_03_mazmorra_cristal.md` | Crear | Hito 3: Mazmorra de Ruinas/Cristal (Puzzles, Llaves, Monstruos) |
| `docs/roadmap/hito_04_jefe_gigante.md` | Crear | Hito 4: Jefe Gigante (Multi-parte, Lift & Carry + Spell Stacking) |
| `docs/roadmap/hito_05_party_system.md` | Crear | Hito 5: Party System e IA Aliada (L/R, Cooperación, Tribus) |
| `tools/github_sync.ps1` | Modificar | Soporte multi-hito por defecto y límite ampliado de issues (`500`) |
| `tools/tests/test_github_sync.ps1` | Modificar | Tests de resolución multi-hito y no-colisión de IDs entre H1–H5 |
| `docs/contexto_proyecto.md` | Modificar | Registrar Hitos 2–5 en la Matriz Canónica / Clean CLI |

## 3. Estrategia de Pruebas y Mocks (Obligatorio)
- **Fake**: `FakeGhExecutor` en `tools/tests/test_github_sync.ps1`.
- **Casos unitarios nuevos**:
  - `Resolve-RoadmapFiles` sin argumentos devuelve los 5 archivos `hito_01`..`hito_05` en orden.
  - Parseo conjunto de H1–H5 verifica unicidad de todos los IDs de Features y Tareas Atómicas.
- **Verificación real**:
  - `powershell -NoProfile -ExecutionPolicy Bypass -File tools/tests/test_github_sync.ps1` en verde.
  - `.\sync-tasks.cmd -Sync` contra `elalexoh/chronicle-sandbox` omitiendo Hito 1 (`skip`) y creando Hitos 2–5.
  - `.\test.cmd` sin regresiones (458/458).
