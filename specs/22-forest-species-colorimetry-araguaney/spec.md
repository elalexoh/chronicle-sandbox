# Especificación: Especies de Árboles con Colorimetría Propia y Preset Araguaney

- **ID**: `22-forest-species-colorimetry-araguaney`
- **Estado**: Completado
- **Fecha**: 2026-11-13

## 1. Objetivo y Resumen
El objetivo de esta especificación es dotar al nivel Bosque (`game/levels/forest/`) de un sistema de especies de árboles estructurado y ampliable en la capa Core (`RefCounted`), donde los árboles heredan el ciclo de iluminación global pero poseen características y paletas de color propias.
Se incorporan dos especies canónicas:
1. **Roble Templado (Oak)**: Árbol con follaje verde esmeralda y copa estándar.
2. **Araguaney (Yellow Poui / Golden Trumpet Tree)**: Árbol con floración amarilla/dorada canaria característica, con modulación lumínica según la hora del día y partículas de pétalos dorados.

Adicionalmente, se formalizan las propiedades configurables de los árboles (tipo de especie, tipo de copa: simple/múltiple, escala y partículas) para su uso en la escena.

---

## 2. Reglas de Negocio / Mecánicas

- **RN-01 (Especies y Paleta en ForestColorimetryCore)**:
  `ForestColorimetryCore` debe proveer las claves de colorimetría para cada especie en los 4 presets canónicos (Noon, Afternoon, Golden Hour, Sunset):
  - **Oak (`leaves_color`)**:
    - Noon: Verde vivo `Color(0.365, 0.659, 0.176)`
    - Afternoon: Verde cálido `Color(0.40, 0.66, 0.18)`
    - Golden Hour: Oliva dorado `Color(0.52, 0.68, 0.18)`
    - Sunset: Tinte profundo `Color(0.46, 0.52, 0.18)`
  - **Araguaney (`araguaney_leaves_color`)**:
    - Noon: Amarillo canario vivo / dorado luminoso `Color(0.98, 0.86, 0.12)`
    - Afternoon: Amarillo cálido miel `Color(0.96, 0.78, 0.14)`
    - Golden Hour: Oro cobrizo / naranja brillante `Color(0.95, 0.62, 0.12)`
    - Sunset: Ámbar crepuscular / fuego apagado `Color(0.88, 0.44, 0.15)`
  - Función de interpolación `blend_preset()` debe interpolar armónicamente tanto `leaves_color` como `araguaney_leaves_color`.

- **RN-02 (Recursos de Material de Hojas Compartidos y Desacoplados)**:
  - Se formalizan los recursos de material:
    - `res://assets/materials/forest/leaves_mat.tres` para especies tipo Roble (Oak).
    - `res://assets/materials/forest/leaves_araguaney_mat.tres` para especies tipo Araguaney.
  - Se formaliza el material de partículas de caída de flores doradas:
    - `res://assets/materials/forest/leaf_araguaney_particle.tres`.

- **RN-03 (Configuración y Asignación en forest_level.tscn)**:
  - En `forest_level.tscn`:
    - Árboles Araguaney: `tree3` y `tree7` (árboles de copas múltiples con material de hojas `leaves_araguaney_mat.tres`).
    - Árboles Roble: `tree` (copa simple) y `tree5`, `tree6` (copas múltiples con material de hojas `leaves_mat.tres`).
    - Las partículas de follaje del área del Araguaney utilizan el material dorado.

- **RN-04 (Aplicación Dinámica de Preset en forest_level.gd)**:
  - Al cambiar de preset o llamar `apply_preset(index)`:
    - Se actualiza `_leaves_mat` (Roble) con `preset.leaves_color`.
    - Se actualiza `_leaves_araguaney_mat` (Araguaney) con `preset.araguaney_leaves_color`.
    - Se actualizan las partículas correspondientes para cada especie.

- **RN-05 (Scene-Agnostic Gameplay Architecture y Pruebas)**:
  - La lógica de colorimetría y las especies de árboles residen en `ForestColorimetryCore` sin tocar mecánicas del jugador ni acoplarse indebidamente.
  - Todas las pruebas unitarias existentes y las nuevas deben pasar al 100% en modo headless con `.\test.cmd`.

---

## 3. Criterios de Aceptación
1. `ForestColorimetryCore` incluye `araguaney_leaves_color` en todos los presets y en el blend continuo.
2. Existe el recurso `leaves_araguaney_mat.tres` apuntando al shader de hojas con el tono base del Araguaney.
3. En `forest_level.tscn`, los árboles `tree3` y `tree7` lucen como Araguaneyes dorados, mientras que `tree`, `tree5` y `tree6` lucen como Robles verdes.
4. Al alternar presets (teclas 7, 8, 9, 0 o mediante menú START), tanto los robles como los araguaneyes cambian de color de acuerdo a su paleta diurna/crepuscular respectiva.
5. `.\test.cmd` ejecuta y pasa todos los tests con 0 fallos.
