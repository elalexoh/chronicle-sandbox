# Especificación: Hitos Transversales (0A–0C) y Actualización de Avances Base en H2–H4

- **ID**: `110-core-and-transversal-milestones-sync`
- **Estado**: Completado
- **Fecha**: 2026-11-21

## 1. Objetivo y Resumen
Documentar las actividades transversales ya implementadas en el proyecto (fuera de los Hitos 1–5) mediante **3 Hitos Base** en `docs/roadmap/`, incorporar las piezas base ya completadas dentro de **Hito 2, Hito 3 y Hito 4** con estado `[x]`, y sincronizar todo el estado real en GitHub Issues/Milestones.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (3 Hitos Base Transversales)**:
  - `hito_00a_infraestructura_tooling.md`: **Hito 0A: Infraestructura, UI, Showroom y Tooling** (`[H0A-...]`).
  - `hito_00b_core_gameplay_game_feel.md`: **Hito 0B: Core Gameplay & Game Feel** (`[H0B-...]`).
  - `hito_00c_bioma_bosque_shaders_assets.md`: **Hito 0C: Bioma Bosque, Shaders y Assets 3D** (`[H0C-...]`).
- **RN-02 (Avances Base en Hitos 2–4)**: Registrar como `[x]` las capacidades ya implementadas y cubiertas por pruebas en `.\test.cmd` dentro de `hito_02_aldea_hub.md`, `hito_03_mazmorra_cristal.md` y `hito_04_jefe_gigante.md` sin alterar las tareas pendientes existentes.
- **RN-03 (Soporte de IDs Alfanuméricos en `github_sync.ps1`)**: Permitir prefijos `H\d+[A-Z]?` (como `H0A`, `H0B`, `H0C`) manteniendo compatibilidad 100% con `H1`..`H5`.
- **RN-04 (Sincronización Idempotente)**: Sincronizar los nuevos hitos y cerrar automáticamente en GitHub las tareas marcadas `[x]`.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Descubrimiento de los 8 Hitos
- **Dado** que existen `hito_00a`..`hito_00c` y `hito_01`..`hito_05` en `docs/roadmap/`
- **Cuando** se ejecuta `Resolve-RoadmapFiles`
- **Entonces** devuelve los 8 archivos en orden sin colisión de IDs.

### Escenario 2: Cierre automático de hitos completados en GitHub
- **Dado** que las tareas de `Hito 0A`–`0C` y las tareas base de `H2`–`H4` están marcadas `[x]`
- **Cuando** se ejecuta `.\sync-tasks.cmd -Sync`
- **Entonces** se crean los Milestones/Issues correspondientes y se cierran las tareas `[x]` sin duplicar los ítems existentes.

## 4. Fuera de Alcance (Out of Scope)
- Modificación de código de gameplay en `game/src/`.
