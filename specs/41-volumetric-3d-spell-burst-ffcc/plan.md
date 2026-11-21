# Plan Técnico: Detonación Mágica Volumétrica 3D Estilo FFCC (Opción C)

## 1. Arquitectura de la Explosión Volumétrica 3D

```mermaid
flowchart TD
    SC[on_spell_cast] --> BR[SpellBurstEffect Root Node3D en Posición de Impacto]
    BR --> PIL[Pilar Vertical de Luz MeshInstance3D CylinderMesh]
    BR --> BB[RetroVFXSprite3D Billboard Vertical ~2.0m]
    BR --> SP[CPUParticles3D Chispas Radiales 3D con Gravedad]
    PIL --> MAT1[StandardMaterial3D Aditivo con Desvanecimiento Alpha]
    BB --> MAT2[Modulate = Color Elemental + Tintado 45 FPS ONESHOT]
    SP --> MAT3[Mesh de Chispas con Color Elemental y Salto Físico]
    BR --> SYNC[sync_visuals: Fade out continuo a 0.65s y queue_free]
```

## 2. Archivos a Modificar / Crear

1. **`game/src/adapters/godot_magic_visual_adapter.gd`**:
   - Refactorizar `on_spell_cast(spell_data, pos, stacked_count)`:
     - Crear la raíz `SpellBurstEffect` en `pos`.
     - **Sprite Billboard**: `RetroVFXSprite3D` con `billboard = BaseMaterial3D.BILLBOARD_ENABLED`, `axis = Vector3.AXIS_Z`, `position.y = 1.1 * scale_factor`, `pixel_size = 0.016 * scale_factor` y `modulate = col.lightened(0.2)`.
     - **Pilar de Luz**: `MeshInstance3D` cilíndrico translúcido de $3.2\text{m}$ de alto, material unshaded aditivo con color elemental y desvanecimiento alpha progresivo en `sync_visuals`.
     - **Chispas 3D**: `CPUParticles3D` con `amount = 24`, `explosiveness = 0.95`, expulsión semiesférica (`spread = 70°`), velocidad inicial de $4.5 - 7.5\text{ m/s}$, gravedad y color elemental.
     - Registro en `_spell_bursts` guardando referencias a los nodos y materiales para animación y fade out.
   - En `sync_visuals(delta)`:
     - Animar el pilar (desvanecimiento suave de opacidad `alpha`).
     - Al concluir la duración (~$0.65\text{s}$), liberar `broot.queue_free()`.
2. **`game/tests/unit/test_volumetric_spell_burst.gd`**:
   - Pruebas unitarias para validar:
     - El sprite de explosión es vertical billboard (`billboard == BILLBOARD_ENABLED`), NO acostado en el suelo (`axis != AXIS_Y`).
     - Presencia del pilar cilíndrico y del emisor de partículas 3D.
     - Tinte cromático con el elemento activo (Pyra, Crio, etc.).
     - Desvanecimiento y destrucción segura sin leaks.

## 3. Plan de Verificación
- Ejecutar `.\test.cmd` y validar los 204+ tests existentes sin regresiones.
