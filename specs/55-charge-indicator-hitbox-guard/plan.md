# Plan Técnico: Condicionamiento del Anillo de Carga a Debug Hitbox

- **Spec ID**: `specs/55-charge-indicator-hitbox-guard`
- **Fecha**: 2026-11-13
- **Fase**: SDD Fase 2 (Plan)

---

## 1. Arquitectura Técnica y Modificaciones

### 1.1 `game/src/adapters/godot_character_visual_adapter.gd`
En la función `_apply_combat_procedural_layer(state_name: String, stepped_time: float)`:
- Actualmente:
  ```gdscript
  CharacterVisualConfig.STATE_CHARGING:
      if _slash_effect_mesh != null and _slash_effect_material != null:
          _slash_effect_mesh.visible = true
          _slash_effect_mesh.position = Vector3(0.0, 0.04, 0.0)
          var pulse: float = 0.72 + (sin(stepped_time * 8.0) * 0.08)
          _slash_effect_mesh.scale = Vector3(pulse, 1.0, pulse)
          _slash_effect_material.albedo_color = Color(0.55, 0.38, 1.0, 0.36)
  ```
- Modificación requerida:
  ```gdscript
  CharacterVisualConfig.STATE_CHARGING:
      if show_hitbox and _slash_effect_mesh != null and _slash_effect_material != null:
          _slash_effect_mesh.visible = true
          _slash_effect_mesh.position = Vector3(0.0, 0.04, 0.0)
          var pulse: float = 0.72 + (sin(stepped_time * 8.0) * 0.08)
          _slash_effect_mesh.scale = Vector3(pulse, 1.0, pulse)
          _slash_effect_material.albedo_color = Color(0.55, 0.38, 1.0, 0.36)
  ```
  Esto unifica la lógica con los otros casos del `match`, donde `show_hitbox` controla la visibilidad.

---

## 2. Estrategia de Pruebas

Crear o ampliar pruebas unitarias en `game/tests/unit/test_charge_attack_hitbox_guard.gd`:
1. `test_charging_mesh_hidden_by_default()`: Verificar que con `show_debug_hitbox = false`, en `STATE_CHARGING`, `_slash_effect_mesh.visible` permanece `false`.
2. `test_charging_mesh_visible_when_debug_enabled()`: Verificar que con `show_debug_hitbox = true`, en `STATE_CHARGING`, `_slash_effect_mesh.visible` se activa (`true`).

---

## 3. Verificación
Ejecutar `.\test.cmd` para confirmar que los tests pasen al 100%.
