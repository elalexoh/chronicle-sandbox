# Especificación: Calibración de Contraste, Saturación y Volumen del Follaje del Araguaney

- **ID**: `23-araguaney-foliage-contrast-and-volume`
- **Estado**: Completado
- **Fecha**: 2026-11-13

## 1. Objetivo y Resumen
En la implementación de la especie Araguaney (`specs/22`), se identificó que el follaje amarillo canario inicial (`Color(0.98, 0.86, 0.12)`) posee una luminancia excesivamente alta, cercana al color de la luz solar diurna. Esto provoca que la iluminación cel-shaded y el rim-light del shader "laven" los racimos hacia blanco, perdiendo las sombras intermedias, el volumen esférico tridimensional y el contraste contra el pasto y el cielo.

El objetivo de esta especificación es recalibrar la paleta de color del Araguaney hacia un **oro botánico cálido, denso y saturado** con suficiente masa cromática (tonos ámbar y mostaza en penumbra), ajustando los materiales de follaje y partículas para garantizar máxima nitidez y volumen tridimensional en todos los presets de iluminación.

---

## 2. Reglas de Negocio / Mecánicas

- **RN-01 (Paleta Calibrada de Mayor Contraste en ForestColorimetryCore)**:
  Se actualizan los valores canónicos de `araguaney_leaves_color` en los 4 presets de `ForestColorimetryCore`:
  - **Noon ($e = 50°$)**: `Color(0.94, 0.72, 0.05, 1.0)` (Oro botánico puro saturado, base ámbar-mostaza que conserva volumen bajo luz cenital sin quemarse a blanco).
  - **Afternoon ($e = 27°$)**: `Color(0.92, 0.62, 0.08, 1.0)` (Ámbar dorado cálido con tonos miel profundos).
  - **Golden Hour ($e = 11°$)**: `Color(0.90, 0.48, 0.06, 1.0)` (Oro fuego cobrizo de alto contraste con el cielo violeta/azul).
  - **Sunset ($e = 2°$)**: `Color(0.82, 0.35, 0.10, 1.0)` (Terracota ámbar crepuscular con sombras rojizas densas).
  - La función de interpolación `blend_presets(elevation)` interpola linealmente estos nuevos valores.

- **RN-02 (Sombreado Cel-Shaded y Parámetros en Material de Hojas)**:
  - En `game/assets/materials/forest/leaves_araguaney_mat.tres`:
    - Actualizar el color base por defecto a `Color(0.94, 0.72, 0.05, 1.0)`.
    - Ajustar `light_steps` a `3.0` o `4.0` (o escalonado cel-shaded nítido) para marcar escalones de penumbra definidos que creen sombras volumétricas perceptibles en los racimos de hojas.

- **RN-03 (Partículas de Hojas y Flores del Araguaney)**:
  - Actualizar `leaf_araguaney_particle.tres` y `ShaderMaterial_ara_particle` en `forest_level.tscn` para sincronizarse con el nuevo tono base oro saturado `Color(0.94, 0.72, 0.05, 1.0)`.

- **RN-04 (Scene-Agnostic Gameplay Architecture y Pruebas)**:
  - Todas las pruebas unitarias de colorimetría y del nivel bosque deben actualizarse con los nuevos valores esperados.
  - La suite de pruebas automatizadas `.\test.cmd` debe pasar al 100% en modo headless con 0 fallos.

---

## 3. Criterios de Aceptación
1. `ForestColorimetryCore` retorna los nuevos colores oro/ámbar saturados para `araguaney_leaves_color`.
2. Las pruebas unitarias en `test_forest_colorimetry.gd` y `test_forest_level.gd` validan la nueva escala de colores.
3. El material `leaves_araguaney_mat.tres` y las partículas asociadas reflejan el nuevo tono base de oro botánico.
4. En el juego (`forest_level.tscn`), las copas de los araguaneyes (`tree3` y `tree7`) muestran contraste nítido, sombras volumétricas perceptibles y no se lavan a blanco bajo ninguna hora del día.
5. `.\test.cmd` ejecuta exitosamente los 133 tests en verde.
