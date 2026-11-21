# Especificación: Planificación de Hitos 2–5 del Vertical Slice y Sincronización Multi-Hito

- **ID**: `109-vertical-slice-milestones-and-multi-sync`
- **Estado**: Completado
- **Fecha**: 2026-11-21

## 1. Objetivo y Resumen
Completar la planificación del **Vertical Slice Jugable** de `clone-ffcc` documentando los **Hitos 2 a 5** en `docs/roadmap/` hasta el nivel de Features y Tareas Atómicas, ampliar `.\sync-tasks.cmd` para soportar sincronización **multi-hito** automática y subir todos los Milestones e Issues correspondientes a `elalexoh/chronicle-sandbox` sin implementar código de gameplay en esta iteración.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Cobertura Completa del Vertical Slice)**: Se documentan 4 nuevos hitos en `docs/roadmap/` siguiendo el mismo formato parseable del Hito 1:
  - `hito_02_aldea_hub.md`: **Hito 2: Aldea / Hub Jugable** (NPCs, Tienda, Forja/Equipamiento y conexión de salidas).
  - `hito_03_mazmorra_cristal.md`: **Hito 3: Mazmorra de Ruinas/Cristal** (Puzzles de peso/pedestales, llaves de cristal *Lift & Carry*, cofres y 2–3 arquetipos de monstruos).
  - `hito_04_jefe_gigante.md`: **Hito 4: Jefe Gigante** (Jefe multi-parte/puntos débiles con combate físico + *Lift & Carry* + *Spell Stacking*).
  - `hito_05_party_system.md`: **Hito 5: Party System e IA Aliada** (Cambio de líder `L/R`, aliados IA cooperando en combate y *Spell Stacking*, extensibilidad para Yuke/Selkie/Lilty).
- **RN-02 (IDs Únicos y Trazables)**: Cada hito usa su prefijo `H<N>` (`[H2-F01-T01]`, `[H3-F01-T01]`, etc.) garantizando cero colisiones en GitHub Issues.
- **RN-03 (Modo Multi-Hito por Defecto)**: Al ejecutar `.\sync-tasks.cmd` (`-Status`, `-DryRun`, `-Sync`) sin `-RoadmapPath`, el script descubre y procesa todos los archivos `docs/roadmap/hito_*.md` en orden ascendente. Si se pasa `-RoadmapPath`, procesa únicamente ese archivo.
- **RN-04 (Solo Planificación)**: No se modifica código de gameplay (`game/src/`) ni escenas (`game/levels/`).

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Descubrimiento multi-hito
- **Dado** que existen `hito_01_*.md` hasta `hito_05_*.md` en `docs/roadmap/`
- **Cuando** se ejecuta `.\sync-tasks.cmd -Status` sin `-RoadmapPath`
- **Entonces** se muestra el resumen de los 5 hitos y su progreso acumulado.

### Escenario 2: Sincronización multi-hito idempotente en GitHub
- **Dado** que `Hito 1` ya existe en GitHub y `Hito 2` a `Hito 5` aún no existen
- **Cuando** se ejecuta `.\sync-tasks.cmd -Sync`
- **Entonces** omite los ítems ya existentes del Hito 1 y crea únicamente los Milestones, Features y Tareas Atómicas de los Hitos 2 a 5.

## 4. Casos Borde y Manejo de Errores
- Directorio `docs/roadmap/` sin archivos `hito_*.md`: lanzar error claro antes de llamar a `gh`.
- Prefijos duplicados entre hitos: validados en pruebas unitarias de parseo multi-hito.

## 5. Fuera de Alcance (Out of Scope)
- Implementación de mecánicas o escenas de los Hitos 2–5 en Godot.
- Creación automática de GitHub Projects V2 (se mantiene la vinculación desde la UI de GitHub).
