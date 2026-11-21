# Plan Técnico: Impact Frame de Anime, Onda de Choque en Pasto y Pulido de Explosión

## 1. Arquitectura y Componentes Afectados

```mermaid
flowchart TD
    Cast[on_spell_cast con stacked_count >= 3] --> IF[Impact Frame 2D CanvasLayer: Fondo Negro + Destello Blanco 0.04s]
    Cast --> HS[Micro-Hitstop 0.05s de Pausa Cinemática]
    Cast --> SS[Micro-Screen Shake en Camera3D: Amplitud 0.08m Decay 0.15s]
    Cast --> SW[Onda de Choque Expansiva de Viento en Shader de Césped]
    Cast --> VB[Explosión 3D Contenida Billboard Vertical sin Pilar]
    SW --> GBS[grass_billboard.gdshader: Expansión de Vórtice Radial]
```

## 2. Modificaciones por Archivo

1. **`game/src/shaders/forest/grass_billboard.gdshader`**:
   - Uniformes de onda de choque:
     - `uniform vec3 u_shockwave_pos = vec3(9999.0);`
     - `uniform float u_shockwave_radius = 0.0;`
     - `uniform float u_shockwave_strength = 0.0;`
   - En `vertex()`, calcular la onda expansiva centrífuga ($XZ +0.65$, $Y -0.45$) cuando el frente de onda pasa por las briznas de hierba.
2. **`game/src/adapters/godot_magic_visual_adapter.gd`**:
   - **Retirar Pilar**: Eliminar la creación de `SpellBurstPillar` y sus materiales.
   - **Escalado Contenido Progresivo**:
     - Stack 1: `pixel_size = 0.009`, `position.y = 0.55`, 14 chispas.
     - Stack 2: `pixel_size = 0.013`, `position.y = 0.80`, 24 chispas.
     - Stack 3+: `pixel_size = 0.018`, `position.y = 1.15`, 44 chispas.
   - **Impact Frame de Anime**:
     - Contenedor en `_hud_layer`: `_impact_frame_rect` (fondo negro) + `_impact_flash_rect` (ráfaga blanca radial).
     - Si `stacked_count >= 3`, activar durante $0.04\text{s}$ con hitstop de $0.05\text{s}$.
   - **Signal para Screen Shake y Shockwave**:
     - Señal `magic_impact_detonated(pos: Vector3, stacked_count: int)` emitida en la detonación para que el nivel ejecute la vibración y la onda de viento.
3. **`game/levels/forest/forest_level.gd`**:
   - Enlazar `_on_magic_spell_cast`:
     - Micro-vibración en `_camera` (amplitud $0.08\text{m}$, duración $0.15\text{s}$).
     - Onda de choque expansiva en el césped avanzando desde $r = 0$ hasta $r = 6.0\text{m}$ en $0.35\text{s}$.
4. **`game/tests/unit/test_anime_impact_frame.gd`**:
   - Pruebas unitarias para validar:
     - Retiro del pilar de luz.
     - Escala contenida en 1x vs 3x.
     - Disparo del Impact Frame en Stack >= 3 e inactividad en Stack 1.
     - Parámetros de onda de choque y ciclo de vida.

## 3. Plan de Verificación
- Ejecutar `.\test.cmd` y confirmar que todos los tests pasan limpios (206+).
