# Especificación Técnica: Crónica Mística Flotante, Luciérnagas y Reacción Elemental a la Magia

- **ID de la Funcionalidad**: `36-floating-chronicle-prop-and-magic-reactions`
- **Fecha**: 2026-11-13
- **Estado**: Aprobado para Planificación e Implementación

---

## 1. Contexto y Propósito
El usuario ha incorporado el modelo 3D **`deeply_chronicle.glb`** en `game/assets/models/props/deeply_chronicle.glb`.
Se requiere transformar este modelo en un objeto interactivo místico dentro del mundo que:
1. Flote en el aire con un movimiento senoidal suave y gire continuamente sobre su eje vertical.
2. Posea un halo de partículas luminosas similares a **luciérnagas mágicas** orbitando a su alrededor.
3. Sea interactivo con el sistema de magia: al ser impactado por un hechizo (Fuego, Hielo, Trueno, Cura, Gravedad o Sacro), **cambie reactivamente de color** adoptando la tonalidad elemental del hechizo, tanto en el material del objeto como en las luciérnagas circundantes.
4. Sea configurable desde el Inspector de Godot mediante `@export` tipados y modo `@tool` para Live Preview en tiempo de diseño.

---

## 2. Requerimientos Funcionales

### RF-01: Visualización, Flotación y Rotación (`Hover & Spin`)
- Instanciar la malla `deeply_chronicle.glb` como hijo visual del prop.
- La altura del modelo debe oscilar suavemente mediante una función senoidal:
  $$Y(t) = Y_{\text{base}} + A \cdot \sin(2\pi \cdot f \cdot t)$$
  donde $A$ es la amplitud de flotación (`0.05m - 0.35m`) y $f$ es la frecuencia (`0.5 - 2.0 Hz`).
- El modelo debe girar continuamente sobre el eje vertical $Y$ a una velocidad angular constante $\omega$ (`rad/s` o `deg/s`).

### RF-02: Sistema de Partículas de Luciérnagas (`Firefly Aura`)
- Incorporar un emisor de partículas 3D (`GPUParticles3D` o `CPUParticles3D` / orbes ligeros) con:
  - Forma de emisión esférica o toroidal alrededor de la crónica.
  - Movimiento orbital / turbulencia suave simulando luciérnagas nocturnas flotantes.
  - Material brillante aditivo (`BLEND_MODE_ADD`, `shading_mode = UN_SHADED`).
  - Color sincronizado con el estado elemental actual de la crónica.

### RF-03: Reacción Interactiva a la Magia (`Elemental Resonance`)
- La crónica debe contar con un área de colisión (`Area3D` o registro en `CombatResolverCore` / `CombatTargetCore` / `MagicCasterCore`):
  - Al detonar un hechizo sobre el radio de la crónica, detecta el elemento del impacto (`FIRE`, `BLIZZARD`, `THUNDER`, `CURE`, `CLEAR`, `GRAVITY`, `HOLY`).
  - Cambia dinámicamente el material/tinte del modelo y el color de las partículas de luciérnagas al color del elemento.
  - Emite un texto flotante retroalimentando el cambio (ej. *"¡Resonancia Ígnea!"*, *"¡Resonancia Glacial!"*, *"¡Resonancia Eléctrica!"*).

### RF-04: Exposición y Accesibilidad en el Inspector de Godot (`Editor-First`)
- Implementar anotaciones estructuradas `@export_group` y `@export_range`:
  - **Flotación y Giro**: Altura base, amplitud senoidal, velocidad de rotación.
  - **Luciérnagas**: Cantidad de partículas, radio orbital, velocidad de órbita.
  - **Colorimetría**: Color elemental actual, intensidad de emisión.
- Compatibilidad con modo `@tool` para previsualizar los colores y la rotación en el editor 3D de Godot sin romper el modo headless.

### RF-05: Integración en los Mapas del Juego
- Colocar una instancia de la Crónica Mística en `ForestLevel` (en un claro del bosque) y en el `Tutorial` como punto de interacción mágica.

---

## 3. Criterios de Aceptación (DoD)
1. El modelo `deeply_chronicle.glb` rota y flota fluidamente en el mundo 3D.
2. Un enjambre de luciérnagas mágicas vuela y parpadea alrededor de la crónica.
3. Al lanzar cualquier hechizo (Fuego, Hielo, Trueno, etc.) sobre la crónica, ésta y sus luciérnagas cambian instantáneamente de color al tono del hechizo.
4. Todos los parámetros visuales son editables desde el Inspector de Godot.
5. La suite automatizada `.\test.cmd` pasa al 100% en verde con nuevas pruebas unitarias cubriendo el prop.
