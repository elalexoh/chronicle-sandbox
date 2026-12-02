# Plan Técnico: Auditoría y Alineación del Concepto Vertical Slice (PoC)

- **Spec Asociada**: `specs/112-vertical-slice-concept-audit/spec.md`
- **Fecha**: 2026-11-21

## 1. Arquitectura y Diseño de Solución
Esta spec es una **auditoría técnica y de diseño** (sin cambios en código de gameplay). El flujo de trabajo consta de tres fases:
1. **Verificación de Línea Base**: Ejecutar `.\test.cmd` y revisar `docs/roadmap/` + `docs/contexto_proyecto.md` (Matriz Canónica) para obtener el estado verificado de módulos y pruebas.
2. **Evaluación por Categoría del PoC**: Contrastar cada una de las 6 áreas (`Combate`, `Inventario/Economía`, `Progresión`, `Misiones`, `Diálogo`, `Exploración/Mundo/UI`) contra las reglas `RN-01` a `RN-06` de `spec.md`, identificando:
   - Qué existe en `game/src/core/` y `game/src/adapters/`.
   - Qué es parcial o requiere refactor/extensión (ej. `ClavatStatsCore` -> multi-personaje Durazno/El Cruzado, `GodotNpcInteractable` -> diálogo completo).
   - Qué es completamente nuevo (`XP / Árbol de Habilidades`, `Misiones / Diario`, `Party IA / Cambio de Líder`, `Tienda / Forja`).
   - Conflictos de diseño (ej. `[L]`/`[R]` en controles, `Wyvern` vs `Golem Gigante` en docs/roadmap).
3. **Priorización y Alineación Documental**: Generar `docs/auditoria_vertical_slice.md` con la ruta crítica priorizada (Fases P0 → P3 hacia un PoC jugable) y actualizar `docs/contexto_proyecto.md` (Sección 1 y Sección 5 Roadmap).

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `specs/112-vertical-slice-concept-audit/spec.md` | Creado | Requerimientos y reglas `RN-01`..`RN-06` del PoC |
| `specs/112-vertical-slice-concept-audit/plan.md` | Crear | Plan de ejecución de la auditoría |
| `specs/112-vertical-slice-concept-audit/tasks.md` | Crear | Tareas atómicas de auditoría y alineación |
| `docs/auditoria_vertical_slice.md` | Crear | Matriz de estado, brechas, conflictos y orden de prioridad del PoC |
| `docs/contexto_proyecto.md` | Modificar | Alinear Sección 1 (Meta PoC) y Sección 5 (Roadmap) con las decisiones validadas |

## 3. Contratos, Modelos e Interfaces
No aplica creación de código GDScript en esta iteración. Los contratos futuros identificados (ej. `PartyControllerCore`, `ProgressionCore`, `QuestJournalCore`, `DialogueCore`, `ShopCore`) quedarán listados en `docs/auditoria_vertical_slice.md` como insumo directo para sus respectivas specs `sdd-specify`.

## 4. Estrategia de Pruebas y Mocks (Obligatorio)
- **Verificación automatizada**: Ejecutar `.\test.cmd` para confirmar que la suite headless existente se mantiene intacta y registrar el conteo exacto en la auditoría.
- **Verificación de consistencia documental**: Comprobar que cada ruta citada en `docs/auditoria_vertical_slice.md` existe en `docs/contexto_proyecto.md` o en el árbol del repositorio.

## 5. Riesgos y Consideraciones Técnicas
- **Desalineación con `docs/roadmap/` e Issues de GitHub**: Al cambiar el jefe final del PoC a Wyvern y acotar el party a Durazno + El Cruzado, además de añadir XP/Misiones/Diálogo, los archivos en `docs/roadmap/` pueden quedar desactualizados; se registrará en la auditoría si conviene actualizarlos en una tarea posterior con `.\sync-tasks.cmd`.
