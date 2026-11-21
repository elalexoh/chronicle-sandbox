# Tareas: Planificación de Hitos 2–5 del Vertical Slice y Sincronización Multi-Hito

- **Spec**: `specs/109-vertical-slice-milestones-and-multi-sync/spec.md`
- **Plan**: `specs/109-vertical-slice-milestones-and-multi-sync/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Documentación de Hitos 2–5
- [x] **T01**: Crear `docs/roadmap/hito_02_aldea_hub.md` (`[H2-F01]`..`[H2-F03]`) cubriendo NPCs, tienda, forja/equipamiento y salidas del Hub.
- [x] **T02**: Crear `docs/roadmap/hito_03_mazmorra_cristal.md` (`[H3-F01]`..`[H3-F03]`) cubriendo puzzles de peso/pedestales, llaves de cristal *Lift & Carry*, cofres y arquetipos de monstruos.
- [x] **T03**: Crear `docs/roadmap/hito_04_jefe_gigante.md` (`[H4-F01]`..`[H4-F02]`) cubriendo jefe multi-parte, mecánicas combinadas y recompensa de cierre.
- [x] **T04**: Crear `docs/roadmap/hito_05_party_system.md` (`[H5-F01]`..`[H5-F02]`) cubriendo cambio de líder `L/R`, IA aliada y extensibilidad de tribus.

## Fase 2: Soporte Multi-Hito y Pruebas Unitarias
- [x] **T05**: Actualizar `tools/github_sync.ps1` con `Resolve-RoadmapFiles` para procesar todos los `docs/roadmap/hito_*.md` por defecto y ampliar `--limit 500` en `gh issue list`.
- [x] **T06**: Ampliar `tools/tests/test_github_sync.ps1` validando descubrimiento multi-hito y unicidad de IDs H1–H5 con `FakeGhExecutor`, y ejecutarlo en verde.

## Fase 3: Sincronización en GitHub y Cierre
- [x] **T07**: Ejecutar `.\sync-tasks.cmd -Sync` para subir Hitos 2–5 a `elalexoh/chronicle-sandbox` verificando idempotencia sobre Hito 1.
- [x] **T08**: Ejecutar `.\test.cmd` (458/458) y actualizar `docs/contexto_proyecto.md` y estado de `spec.md` a `Completado`.
