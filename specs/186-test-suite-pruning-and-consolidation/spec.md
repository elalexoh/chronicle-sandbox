# Especificación: Poda y Consolidación de la Batería de Pruebas

- **ID**: `186-test-suite-pruning-and-consolidation`
- **Estado**: Aprobado
- **Fecha**: 2026-12-07

## 1. Objetivo y Resumen
Reducir la batería de pruebas headless de `game/tests/` desde **153 archivos (692 tests, ~73 s, ~146k instancias `ObjectDB` fugadas)** hacia un conjunto compacto, rápido y determinista (~45–50 archivos, ~220–260 tests) enfocado en:
1. Lógica pura de negocio en `game/src/core/` (`RefCounted`).
2. Contratos de puertos, desacoplamiento Clean Core y auditorías arquitectónicas (`Editor-First`, perfil de controles unificado, bootstrap universal).
3. Flujo crítico del Vertical Slice / PoC (`Aldea → Mazmorra → Wyvern` + `StageMapReader` + `TutorialStages`).

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Preservación de Core y Contratos):** Toda clase activa de `game/src/core/` involucrada en el gameplay principal (locomoción, combate melee, magia, loot/inventario, interacción/puzzles, diálogo, misiones, economía, party, progresión, jefe Wyvern, IA enemiga, cámara, minimapa, input/sesión/UI y stages) debe conservar cobertura automatizada.
- **RN-02 (Eliminación de Sandboxes y Micro-tweaks Visuales):** Se eliminan las suites exclusivas de sandboxes experimentales (`painted_*`, `spell_compiler`/`roguelike`, `showroom`, `room_durazno`, `poc_sandbox`, `hub_town_prototype`, `village_diorama`, `toon_hatching`, `ghibli_clouds`, `forest_splat_sandbox`, `boot_selector`, `arena_environment`, `game_bootstrap`) y los micro-tests frágiles de parámetros estéticos/shaders/poses puntuales.
- **RN-03 (Consolidación de Solapamientos):** Las suites redundantes sobre un mismo subsistema (salto/collider, cámara, tutorial, menús/controles, `forest_level`) se consolidan en sus suites principales o se podan manteniendo únicamente los casos únicos de valor.
- **RN-04 (Integridad de Runner y Matriz Canónica):** `.\test.cmd` debe finalizar con código `0`, sin `Parse Error` ni `SCRIPT ERROR`, y `docs/contexto_proyecto.md` debe actualizarse para reflejar exactamente los archivos de test vigentes en su Matriz Canónica $O(1)$.

## 3. Escenarios y Criterios de Aceptación
### Escenario 1: Ejecución limpia tras poda
- **Dado** el proyecto con la batería de pruebas podada y consolidada.
- **Cuando** se ejecuta `.\test.cmd`.
- **Entonces** todos los tests restantes pasan (`0` fallidos), no existen `Parse Error` ni `SCRIPT ERROR`, y el conteo total de archivos y tests se reduce en al menos un 60%.

### Escenario 2: Sincronización de Matriz Canónica
- **Dado** `docs/contexto_proyecto.md`.
- **Cuando** se consultan las rutas de la columna `Test Unitario Principal`.
- **Entonces** cada archivo de test referenciado existe en `game/tests/`.

## 4. Casos Borde y Manejo de Errores
- Si un archivo marcado para eliminación contiene algún caso de prueba de lógica pura no cubierto en otro archivo, dicho caso se migra a la suite principal correspondiente antes de eliminar el archivo.
- No se elimina ningún archivo de código fuente en `game/src/` ni escenas/assets en `game/levels/` o `game/assets/` durante esta spec.

## 5. Fuera de Alcance (Out of Scope)
- Refactorizar código de producción en `game/src/core/` o `game/src/adapters/`.
- Eliminar escenas sandbox o scripts de `game/levels/` o `game/src/`.
- Modificar `run_tests.gd` salvo que sea estrictamente necesario.
