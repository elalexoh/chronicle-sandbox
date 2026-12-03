# Plan Técnico: Ajuste de Visibilidad en `m_fire_burst.tres`

- **Spec Asociada**: `specs/155-fix-fire-burst-material-visibility/spec.md`
- **Fecha**: 2026-12-02

## 1. Arquitectura y Diseño de Solución
Actualizar `game/src/scenes/showroom/m_fire_burst.tres`:
- `Texture_add`: `Gradient` de `Color(0, 0, 0, 1)` a `Color(1, 1, 1, 1)` (`fill_from = Vector2(0, 1)`, `fill_to = Vector2(0, 0)`).
- `dissapear_texture`: `GradientTexture2D` con `Gradient` de `0.0 -> 1.0` (`fill_from = Vector2(1, 1)`, `fill_to = Vector2(0, 0)`), igual que en `shader_fire.tres`, para que la ráfaga aparezca completa y se disuelva de forma limpia y visible.
- `BurstDuration = 1.1` s para que la ráfaga sea breve pero fácil de apreciar a simple vista.

## 2. Archivos a Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/scenes/showroom/m_fire_burst.tres` | Modificar | Ajustar `Texture_add`, `dissapear_texture` y `BurstDuration` |
