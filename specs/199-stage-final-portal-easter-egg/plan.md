# Plan Técnico: Stage Final con Easter Egg de Portal

- **Spec Asociada**: `specs/199-stage-final-portal-easter-egg/spec.md`
- **Fecha**: 2026-12-09

## 1. Arquitectura y Diseño de Solución
1. **`stage_05.tscn`**:
   - Añadir `NorthGate` en `(0, 0, -4.9)` y `PlayerSpawn_Return` en `(0, 0, -3.6)`.
   - Configurar `challenge_type = "SOLVE_PUZZLES"`, `challenge_require_switch = false`, `challenge_require_pedestal = true`.
2. **Torta Low-Poly Portal (`portal_cake.tscn` + `portal_cake_albedo.png`)**:
   - Textura generada con `image-generator` en `game/assets/textures/props/portal_cake_albedo.png` (`filter_nearest`).
   - Prefab `game/src/scenes/props/portal_cake.tscn` (base low-poly de pastel de chocolate, crema batida y cereza roja usando mallas primitivas low-poly y `StandardMaterial3D` `SHADING_MODE_PER_VERTEX` + `TEXTURE_FILTER_NEAREST`).
   - `GodotNpcInteractable` en `stage_final.tscn` con `model_path` o hijo visual `portal_cake.tscn` (para evitar que `GodotNpcInteractable` cargue `kenney_character.glb`, si `model_path == ""` reutilizamos un nodo visual propio o `portal_cake.tscn` como `model_path` `.tscn` / `.glb` — verificaremos `GodotNpcInteractable._rebuild_model()`).
3. **`stage_final.tscn` y `poc_dungeon.tres`**:
   - Crear `game/levels/poc_dungeon/stages/stage_final.tscn` (`StageMapRoot`, `10×10`, `SouthGate`, `PlayerSpawn_Entry`, `CyclopsBlock` pedestal, `PortalCakeNpc`, `ReturnCrystalPortal`).
   - Añadir `stage_final.tscn` a `game/levels/poc_dungeon/poc_dungeon.tres`.
4. **`PocDungeonLevel`**:
   - Inicializar `_dialogue_core` y `_dialogue_ui` (`GodotDialogueFloatingUI`) registrados en `_bootstrap_gameplay.register_dialogue_ui(_dialogue_ui)`.
   - Conectar cada `GodotNpcInteractable` presente en `_arena_root` al cambiar de stage.
5. **Pruebas**:
   - Actualizar `game/tests/unit/test_poc_dungeon_stages.gd` para los 6 stages y verificar `NorthGate` de Stage 5, `stage_final`, `ReturnCrystalPortal` y diálogo `"The cake is real!"` de `PortalCakeNpc`.
