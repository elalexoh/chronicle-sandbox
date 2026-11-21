# Tareas: Hitos Transversales (0A–0C) y Actualización de Avances Base en H2–H4

- **Spec**: `specs/110-core-and-transversal-milestones-sync/spec.md`
- **Plan**: `specs/110-core-and-transversal-milestones-sync/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Soporte Alfanumérico y Cierre en Creación
- [x] **T01**: Actualizar `tools/github_sync.ps1` para aceptar `H\d+[A-Z]?` y cerrar automáticamente una tarea en GitHub si se crea ya marcada `[x]`.
- [x] **T02**: Crear `hito_00a_infraestructura_tooling.md`, `hito_00b_core_gameplay_game_feel.md` y `hito_00c_bioma_bosque_shaders_assets.md` con sus tareas `[x]`.
- [x] **T03**: Actualizar `hito_02_aldea_hub.md`, `hito_03_mazmorra_cristal.md` y `hito_04_jefe_gigante.md` agregando las bases `[x]` ya implementadas.

## Fase 2: Pruebas y Sincronización
- [x] **T04**: Ampliar y ejecutar `tools/tests/test_github_sync.ps1` verificando los 8 hitos, cero colisiones y cierre automático al crear `[x]`.
- [x] **T05**: Ejecutar `.\sync-tasks.cmd -Sync` contra `elalexoh/chronicle-sandbox` y verificar el resultado.
- [x] **T06**: Ejecutar `.\test.cmd`, actualizar `docs/contexto_proyecto.md` y marcar `spec.md` como `Completado`.
