# Especificación: Perfil Unificado de Controles de UI y Auditoría Global de Niveles

- **ID**: `146-unified-ui-control-profile-and-audit`
- **Estado**: Completado
- **Fecha**: 2026-12-02

## 1. Objetivo y Resumen
Unificar el esquema de confirmación y cancelación de controles en **todas** las interfaces de usuario (Menú de Pausa/Configuración, Diálogos NPC, Tienda/Forja y Diario de Misiones) bajo un único perfil canónico (`UiControlProfileCore`) para eliminar la inconsistencia donde los menús confirman con `A` (`JOY_BUTTON_A`) y cancelan con `B` (`JOY_BUTTON_B`), mientras que diálogos y tienda estaban invertidos (`JOY_BUTTON_B` confirmaba y `JOY_BUTTON_A` cancelaba). Además, incorporar una suite de auditoría automatizada que verifique todos los niveles jugables y adaptadores de UI para detectar conflictos de mapeo o divergencias.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Perfil Canónico Único de UI — `UiControlProfileCore`)**:
  - **Mando (Gamepad)**:
    - Confirmar / Seleccionar: `JOY_BUTTON_A` (Sur).
    - Cancelar / Volver / Cerrar: `JOY_BUTTON_B` (Este).
    - Navegación vertical/horizontal: D-Pad + Stick izquierdo (`±0.55` umbral, `≤ 0.25` reset).
    - Cambio de pestaña / miembro: `JOY_BUTTON_LEFT_SHOULDER` / `JOY_BUTTON_RIGHT_SHOULDER`.
    - Abrir/Cerrar menú Start: `JOY_BUTTON_START`.
  - **Teclado**:
    - Confirmar / Seleccionar: `KEY_ENTER`, `KEY_KP_ENTER`, `KEY_J`, `KEY_E` (y `KEY_SPACE` donde aplique sin conflicto).
    - Cancelar / Volver / Cerrar: `KEY_ESCAPE`, `KEY_B` (y `KEY_BACKSPACE`).
    - Navegación: Flechas + `WASD`.
- **RN-02 (Adopción Obligatoria en Todos los Adaptadores UI)**:
  - `GodotFfPauseMenuAdapter`, `GodotClassicConfigMenuAdapter`, `GodotDialogueFloatingUI`, `GodotShopBlacksmithUI` y `GodotQuestJournalHud` deben consultar `UiControlProfileCore` para resolver confirmación, cancelación y navegación de mando/teclado de forma uniforme.
- **RN-03 (Detector de Conflictos en `UiControlProfileCore`)**:
  - `UiControlProfileCore` debe exponer una función pura de validación (`validate_no_conflicts()`) que verifique que ninguna tecla o botón de mando está asignado simultáneamente a acciones incompatibles (ej. Confirmar vs Cancelar, Navegar Arriba vs Abajo, Navegar Izquierda vs Derecha).
- **RN-04 (Auditoría Automática de Todos los Niveles y UIs)**:
  - Una prueba automatizada (`test_unified_ui_control_profile_and_all_levels_audit.gd`) debe:
    1. Validar `UiControlProfileCore.validate_no_conflicts()`.
    2. Verificar que todos los adaptadores UI (`GodotFfPauseMenuAdapter`, `GodotDialogueFloatingUI`, `GodotShopBlacksmithUI`, `GodotQuestJournalHud`) confirman con `JOY_BUTTON_A` y cancelan/cierran con `JOY_BUTTON_B`.
    3. Cargar/instanciar **todos los niveles jugables** (`hub_level`, `hub_town_prototype`, `tutorial_level`, `forest_level`, `poc_sandbox`, `animation_showroom_level`, `main`) y verificar que:
       - Tienen `GodotLevelGameplayBootstrap` y `GodotPlayerInputAdapter` unificados.
       - Sus UIs modales registradas (Pausa, Diálogo, Tienda/Forja, Diario según aplique) responden de forma idéntica a `JOY_BUTTON_A` (confirmar) y `JOY_BUTTON_B` (cancelar) sin conflictos.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Confirmar y cancelar en Diálogos NPC y Tienda/Forja con el mismo perfil que el Menú
- **Dado** que el jugador abre un Diálogo NPC (`GodotDialogueFloatingUI`) o la Tienda/Forja (`GodotShopBlacksmithUI`),
- **Cuando** pulsa `JOY_BUTTON_A` (botón Sur del mando),
- **Entonces** confirma la opción/diálogo seleccionado (no lo cancela).
- **Y cuando** pulsa `JOY_BUTTON_B` (botón Este del mando),
- **Entonces** cancela/cierra el diálogo o tienda (no confirma una compra ni avanza).

### Escenario 2: Auditoría sin conflictos en todos los niveles
- **Dado** el conjunto de todos los niveles jugables del proyecto,
- **Cuando** se ejecuta la suite de auditoría global,
- **Entonces** `UiControlProfileCore.validate_no_conflicts()` devuelve `ok == true` con `0` conflictos, y todos los niveles pasan la verificación de paridad de controles UI.

## 4. Casos Borde y Manejo de Errores
- **Diario de Misiones (`GodotQuestJournalHud`)**: Al estar abierto, pulsar `JOY_BUTTON_B` o `KEY_ESCAPE` debe cerrarlo limpiamente (y liberar su bloqueo modal en `GodotLevelGameplayBootstrap`).
- **Eventos no manejados**: Teclas o botones fuera del perfil deben devolver `false` en `handle_input` sin efectos secundarios.

## 5. Fuera de Alcance (Out of Scope)
- Remapeo dinámico por el usuario desde pantalla de configuración.
- Cambio de controles de combate/salto en gameplay (`[A]` ataque, `[B]` salto).
