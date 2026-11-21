# Plan Técnico: Hitos Transversales (0A–0C) y Actualización de Avances Base en H2–H4

- **Spec Asociada**: `specs/110-core-and-transversal-milestones-sync/spec.md`
- **Fecha**: 2026-11-21

## 1. Arquitectura y Diseño de Solución
1. Actualizar las expresiones regulares en `tools/github_sync.ps1` (`H\d+[A-Z]?`) para soportar `H0A`, `H0B`, `H0C` además de `H1`..`H5`.
2. Crear `hito_00a_infraestructura_tooling.md`, `hito_00b_core_gameplay_game_feel.md` y `hito_00c_bioma_bosque_shaders_assets.md` con tareas `[x]` respaldadas por las suites reales verificadas en `docs/contexto_proyecto.md`.
3. Añadir tareas base `[x]` en `hito_02_aldea_hub.md`, `hito_03_mazmorra_cristal.md` y `hito_04_jefe_gigante.md` usando IDs consecutivos no usados (`T00` o `F00`).
4. Ampliar `tools/tests/test_github_sync.ps1` para validar los 8 hitos y la unicidad de todos los IDs.
5. Ejecutar `.\sync-tasks.cmd -Sync` para crear y cerrar los ítems completados en GitHub.

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `tools/github_sync.ps1` | Modificar | Soportar `H\d+[A-Z]?` y cerrar issues recién creados si ya nacen `[x]` |
| `docs/roadmap/hito_00a_infraestructura_tooling.md` | Crear | Hito 0A (Arquitectura, UI Responsive, Showroom, Tooling) |
| `docs/roadmap/hito_00b_core_gameplay_game_feel.md` | Crear | Hito 0B (Locomoción, Combate, Magia, Animación, Cámara, Input) |
| `docs/roadmap/hito_00c_bioma_bosque_shaders_assets.md` | Crear | Hito 0C (Bioma Bosque, Shaders, Cielos, Splatmap, Assets 3D) |
| `docs/roadmap/hito_02_aldea_hub.md` | Modificar | Añadir `[H2-F00]` con avances base ya implementados (`[x]`) |
| `docs/roadmap/hito_03_mazmorra_cristal.md` | Modificar | Añadir `[H3-F00]` con sistemas base ya implementados (`[x]`) |
| `docs/roadmap/hito_04_jefe_gigante.md` | Modificar | Añadir `[H4-F00]` con Jefe Wyvern base ya implementado (`[x]`) |
| `tools/tests/test_github_sync.ps1` | Modificar | Validar 8 hitos, IDs `H0A..H0C` y cierre al crear tarea `[x]` |
| `docs/contexto_proyecto.md` | Modificar | Actualizar Matriz Canónica con `hito_00a`..`hito_05` |
