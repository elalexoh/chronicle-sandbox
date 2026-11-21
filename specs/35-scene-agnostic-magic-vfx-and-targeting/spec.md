# Especificación Técnica: Orquestación Universal de Magia, VFX Idénticos entre Escenas, Orientación Dinámica al Glifo y Tutorial Infinito

- **ID de la Funcionalidad**: `35-scene-agnostic-magic-vfx-and-targeting`
- **Fecha**: 2026-11-13
- **Estado**: Aprobado para Planificación

---

## 1. Contexto y Problema Detectado
1. **Disparidad de Escenas en VFX de Magia**: `GodotMagicVisualAdapter` (anillo 3D, calcomanía rúnica `Circle_Rune1.png`, haces verticales `LightBeam`, fijación múltiple `Ring Lock` y explosiones `SpellBurstEffect`) fue conectado en `forest_level.gd`, pero no en `main.gd` (Tutorial), rompiendo la regla de *Scene-Agnostic Gameplay Architecture*.
2. **Desfase Cinemático de Apuntado (Orientación del Personaje)**: Durante la canalización de magia, mientras el jugador desplaza el Target Ring con la cruceta/stick, el personaje mantenía su ángulo de rotación estático o desfasado, en lugar de girar el torso y encarar continuamente hacia el glifo.
3. **Diferenciación Visual Insuficiente en Modos de Visibilidad**: Algunos modos de visibilidad del glifo en superficies lisas sin vegetación densa apenas se distinguían o requerían parámetros visuales más contrastados y marcados (elevación notable, haz de luz vertical con volumen luminoso y rayos X nítidos).
4. **Fricción en Pruebas de Magia y Fin del Tutorial**: Las esferas de magicite se consumían al lanzar hechizos obligando a recargar, y la última puerta del tutorial no reiniciaba el ciclo, dejando al jugador bloqueado al terminar el Stage 5.

---

## 2. Requerimientos Funcionales

### RF-01: Orquestación Centralizada Universal de Magia y VFX
- Integrar `GodotMagicVisualAdapter` en la arquitectura universal del jugador / escena.
- Tanto `Main` (Tutorial con sus 5 stages) como `ForestLevel` deben instanciar y sincronizar el mismo adaptador visual de magia con idéntico comportamiento visual, glifos, VFX y retroalimentación de *Ring Lock* y *Spell Cast*.

### RF-02: Seguimiento y Encarado Continuo hacia el Glifo (Face Target Ring)
- Mientras el Clavat canaliza magia (`is_channeling == true` / postura de Target Ring sostenida con `[Y]`):
  - El personaje debe orientar su rotación corporal (`facing_angle_rad`) mirando en tiempo real directamente al centro del Target Ring en el plano XZ:
    $$\theta_{\text{facing}} = \text{atan2}(x_{\text{ring}} - x_{\text{player}},\, z_{\text{ring}} - z_{\text{player}})$$
  - Esta orientación reactiva debe sincronizarse tanto con el núcleo de locomoción como con el nodo visual 3D (`_visual_pivot`).

### RF-03: Modos de Visibilidad de Glifo Nítidos y Contrastados
- Garantizar que los 5 modos de visibilidad del glifo sean instantánea y claramente perceptibles en cualquier mapa:
  1. `OVERLAY`: Glifo rúnico con `no_depth_test = true` y alta prioridad de renderizado, visible siempre por encima de cualquier geometría o actor.
  2. `LEVITATING`: El anillo y su glifo levitan a una altura claramente visible ($Y \ge 0.45\text{m}$) flotando sobre el suelo con oscilación senoidal.
  3. `LIGHT_BEAM`: Haz vertical de luz cilíndrico de 3.0m con textura aditiva brillante y efecto de columna mística de gran visibilidad.
  4. `GRASS_FLATTEN`: Aplastamiento radial de vegetación (activo en shaders compatibles).
  5. `ALL_COMBINED`: Combinación de todos los efectos anteriores simultáneamente.
- Sincronizar el catálogo de 10 opciones del Menú Clásico de Configuración en `main.gd` para incluir la opción `Visibilidad del Glifo` exactamente igual que en `forest_level.gd`.

### RF-04: Magia Infinita en Modo Desarrollo / Pruebas
- Introducir un modo / flag de consumo infinito de magia (`infinite_magicite = true`) en `InventoryCore` o `MagicCasterCore` para pruebas y exploración, de modo que al lanzar hechizos las cantidades de esferas no disminuyan por debajo de 1 (o se recarguen automáticamente a su valor inicial).

### RF-05: Bucle Infinito del Tutorial (Loop al Inicio)
- Al abrir y cruzar la NorthGate del último Stage (Stage 5 - Altar Mágico):
  - La transición debe transportar al jugador de regreso al Stage 1 (Inicio de Movimiento) preservando el inventario, permitiendo un flujo continuo de práctica sin tener que reiniciar la escena.

---

## 3. Criterios de Aceptación (DoD)
1. **Paridad Total**: En el Tutorial (`main.tscn`), al mantener `[Y]` se proyecta el glifo rúnico `Circle_Rune1.png` con la malla 3D de anillo, y al soltar o fijar con `[L]`/`[R]` se reproducen los mismos efectos y detonaciones que en el Bosque.
2. **Encarado Dinámico**: Al mover el círculo en 360° o en 8 direcciones con el stick/cruceta mientras se canaliza, el Clavat gira fluidamente encarándolo en todo momento.
3. **Visibilidad Distinguible**: Cambiar entre los modos de visibilidad en el menú START genera cambios visuales notables y verificables.
4. **Magia Inagotable**: El jugador puede lanzar 50+ hechizos seguidos sin agotar sus esferas.
5. **Tutorial en Bucle**: Cruzar la última puerta del Stage 5 recarga el Stage 1 con la transición de pantalla modular.
6. **100% Tests Verificados**: Ejecutar `.\test.cmd` con todas las suites en verde (184+ pruebas).
