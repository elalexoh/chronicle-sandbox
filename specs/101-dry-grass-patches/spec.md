# Especificación: Parches de Color de Pasto Seco en el Bosque

- **ID**: `101-dry-grass-patches`
- **Estado**: Completado
- **Fecha**: 2026-11-19

## 1. Objetivo y Resumen
Añadir soporte visual y de diseño de niveles para **parches de color de pasto seco** en `forest_level`, aplicando el tinte de forma coherente tanto en las briznas de pasto (`MultiMeshGrass` / `MultiMeshTallGrass`) como en el suelo debajo (`ground_shader.gdshader`).

La solución combina un **enfoque híbrido Editor-First**:
1. **Ruido procedural orgánico base** evaluado en espacio mundial (`XZ`) para generar variación natural en la pradera sin costo de geometría adicional.
2. **Parches/marcadores explícitos colocables en el editor 3D** para que el Level Designer pueda definir zonas puntuales de pasto seco (ej. alrededor de caminos, rocas o claros), con vista previa en tiempo real (`@tool`).

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Coherencia Pasto + Suelo)**: El factor de sequedad `dryness` (`0.0` = verde fresco, `1.0` = completamente seco) debe evaluarse de manera idéntica en coordenadas del mundo (`world_xz`) tanto en el shader del suelo (`ground_shader.gdshader`) como en el shader del pasto (`grass_billboard.gdshader`), evitando que el pasto seco flote sobre suelo verde brillante o viceversa.
- **RN-02 (Sistema Híbrido: Ruido + Marcadores)**:
  - **Capa Procedural**: Ruido 2D continuo en espacio mundial con parámetros configurables en el Inspector (`dry_noise_scale`, `dry_noise_threshold`, `dry_noise_softness`, `dry_noise_strength`).
  - **Capa Explícita (Editor-First)**: Nodos/marcadores colocables en la escena (o lista de zonas circulares/elípticas) con radio e intensidad configurables y *gizmo* visual en el editor, que se suman/combinan (`max` o adición saturada en `[0.0, 1.0]`) con el ruido base.
- **RN-03 (Transición Configurable y Estética Retro NDS)**:
  - Por defecto la transición entre pasto fresco y seco es suave (`smoothstep`), pero debe exponer un parámetro de **cuantización / escalonado** (ej. `dry_color_steps` o `dry_transition_quantize`) y ajuste de suavidad para permitir bordes definidos o bandeados estilo Nintendo DS desde el Inspector.
- **RN-04 (Paleta Editable y Compatibilidad con Presets)**:
  - El color del pasto seco (`dry_grass_color` y `dry_ground_color`, o un tinte cálido/ocre configurable) debe exponerse como `@export` en `forest_level.gd` con actualización inmediata en editor (`@tool`).
  - `ForestColorimetryCore` incluirá valores sugeridos de `dry_grass_color` / `dry_ground_color` coherentes con cada preset (`noon`, `afternoon`, `golden_hour`, `sunset`), respetando las personalizaciones manuales del usuario cuando corresponda.
- **RN-05 (Cero Impacto en Gameplay y Cero Fugas)**:
  - Los parches son puramente estéticos/ambientales; no alteran físicas, colisiones, velocidad ni interacción mágica existente (los *Target Rings* y ondas de viento siguen funcionando normalmente sobre el pasto seco).
  - La lógica pura de validación/combinación de zonas o presets debe residir en `game/src/core/` (`RefCounted`) para ser testeable en modo headless.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Coherencia visual entre suelo y briznas de pasto
- **Dado** el nivel `forest_level.tscn` con parches de pasto seco activos
- **Cuando** se observa una zona donde `dryness > 0.5` en coordenadas `(x, z)`
- **Entonces** tanto el suelo (`ground_shader.gdshader`) como las briznas de `MultiMeshGrass` y `MultiMeshTallGrass` en esa misma posición `(x, z)` muestran el tinte seco interpolado de forma alineada.

### Escenario 2: Edición en vivo de ruido y color desde el Inspector (`@tool`)
- **Dado** `forest_level.tscn` abierto en el editor de Godot
- **Cuando** el diseñador modifica `dry_grass_color`, `dry_noise_scale`, `dry_noise_threshold` o `dry_transition_quantize` en el Inspector de `ForestLevel`
- **Entonces** el cambio se refleja inmediatamente en el visor 3D sin necesidad de ejecutar el juego.

### Escenario 3: Marcadores explícitos de parche seco en el editor
- **Dado** un marcador/nodo de parche seco colocado en el editor en `(10.0, 0.0, -5.0)` con radio `4.0`
- **Cuando** el nivel sincroniza los parches con los shaders (en editor `@tool` o en `_ready()`)
- **Entonces** la zona circular centrada en `(10.0, -5.0)` muestra pasto y suelo secos respetando el radio e intensidad del marcador, combinándose limpiamente con el ruido orgánico base.

### Escenario 4: Compatibilidad con presets de colorimetría e interacción mágica
- **Dado** el nivel `forest_level.tscn` con parches secos configurados
- **Cuando** el jugador cambia el preset horario (`Noon`, `Afternoon`, `Golden Hour`, `Sunset`) o proyecta un *Target Ring* mágico sobre un parche seco
- **Entonces** el tono seco se adapta armónicamente a la iluminación del preset y el *Target Ring* / aplastamiento de pasto sigue renderizándose correctamente sin artefactos.

## 4. Casos Borde y Manejo de Errores
- **Cero marcadores colocados**: Si no hay nodos marcadores en la escena, solo actúa el ruido procedural (o ninguno si `dry_noise_strength == 0.0`), sin errores de array vacío ni uniforms nulos.
- **Exceso de marcadores**: Si se colocan más marcadores que el límite fijo del shader (ej. máximo 16 o 32 zonas en uniform array), el adaptador debe truncar de forma segura o priorizar sin provocar errores de shader ni desbordamientos.
- **Radio o suavidad en `0.0`**: Valores límite (`radius <= 0.0` o `softness == 0.0`) deben manejarse sin divisiones por cero en `smoothstep` o cálculos de distancia.
- **Ejecución Headless**: Las pruebas unitarias en `.\test.cmd` no deben depender de compilación de shaders en GPU; la lógica de datos de parches y presets en `src/core/` debe correr 100% en `RefCounted`.

## 5. Fuera de Alcance (Out of Scope)
- Cambios en la densidad, altura o geometría física del pasto (ej. pasto más corto o menos denso en zonas secas).
- Pintado por *vertex color* manual o generación de texturas *splatmap* en disco.
- Extensión de este sistema a otros niveles fuera de `forest_level` (`hub_level`, `tutorial_level`, etc.).
- Mecánicas de gameplay asociadas al pasto seco (ej. propagación de fuego con hechizo *Fire*).
