# Especificación: Sala de Pruebas Toon Hatching Shader (Blanco y Negro)

- **ID**: `84-toon-hatching-shader-sandbox`
- **Estado**: Completado
- **Fecha**: 2026-11-16

## 1. Objetivo y Resumen
Crear una nueva sala de pruebas aislada (`sandbox_toon_hatching.tscn`) dedicada a experimentar y ajustar un nuevo shader 3D estilo **Toon Hatching** (basado en *Toon Hatching Shader* de GodotShaders / *Flexible Toon Shader*) en **blanco y negro**.
La escena contiene únicamente un cubo simple centrado en el espacio (sin suelo ni paredes), una fuente de iluminación direccional con indicador visual 3D de posición/dirección, y control en tiempo real mediante **Stick Izquierdo** (o `WASD`) para rotar el cubo y **Stick Derecho** (o `Flechas`) para rotar la fuente de iluminación.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Composición Minimalista de la Sala)**:
  - La escena solo debe contener el cubo simple en `(0, 0, 0)` afectado por el shader, sin mallas de suelo ni paredes alrededor.
  - La fuente de iluminación (`DirectionalLight3D`) orbita alrededor del cubo e incluye un marcador visual 3D (esfera emisiva y puntero direccional) que muestra claramente desde qué ángulo incide la luz sobre el cubo.
- **RN-02 (Control Dual de Rotación)**:
  - **Stick Izquierdo (Gamepad) / Teclas `W, A, S, D`**: Rota el cubo sobre sus ejes X e Y (pitch y yaw).
  - **Stick Derecho (Gamepad) / Teclas `Flechas Dirección`**: Rota la fuente de iluminación orbitando alrededor del cubo (yaw horizontal y pitch vertical con límites seguros para evitar gimbal lock).
  - **Acción de Reinicio (`R` / Botón `Back/Select` o `L3/R3`)**: Restablece la orientación inicial del cubo y de la luz.
- **RN-03 (Comportamiento del Toon Hatching Shader en Blanco y Negro)**:
  - Calcula la iluminación difusa cuantizada en bandas discretas (`cuts`, ajustable de 1 a 8) con soporte para `wrap` y `steepness`.
  - En función del nivel de sombra de cada banda, superpone un patrón de **hatching / cross-hatching** (líneas paralelas en penumbra media, líneas cruzadas perpendiculares en sombra profunda y tinta sólida opcional en umbra extrema) usando **mapeo triplanar** (anclado al espacio local del objeto por defecto para que la trama gire solidariamente con el cubo).
  - Opera en paleta estricta **Blanco y Negro** (`paper_color` blanco e `ink_color` negro/grafito, ambos exportados).
  - Incluye generador procedural integrado de líneas/trama y ranura `@export` opcional para textura de hatching (`hatch_texture`).
- **RN-04 (Diseño Editor-Friendly `@tool` y `@export`)**:
  - Todos los parámetros del shader (`cuts`, `wrap`, `steepness`, `hatch_scale`, `hatch_thickness`, `hatch_angle_deg`, `paper_color`, `ink_color`, `use_rim`, `rim_width`, `use_hatch_texture`, `hatch_texture`) y las velocidades de rotación se exponen en el Inspector del nodo raíz con `@export` y setters reactivos `@tool`.
- **RN-05 (Accesibilidad desde BootSelector y Hub Central 3D)**:
  - Añadir botón de acceso directo en `BootSelector`.
  - Añadir portal de viaje en `CentralHubLevel` (`hub_level.tscn`).

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Carga de la sala y renderizado del cubo con Toon Hatching B/N
- **Dado** que el usuario abre o ingresa a `res://src/scenes/sandbox_toon_hatching.tscn`.
- **Cuando** la escena se inicializa.
- **Entonces** existe únicamente el cubo central con `ShaderMaterial` asignado a `toon_hatching.gdshader`, sin suelo ni paredes, y el indicador visual de la luz direccional.

### Escenario 2: Rotación del cubo con Stick Izquierdo y de la luz con Stick Derecho
- **Dado** la sala activa en ejecución a 60 Hz.
- **Cuando** se aplica entrada en el Stick Izquierdo `(x, y)` y en el Stick Derecho `(x, y)`.
- **Entonces** el cubo modifica su rotación de acuerdo al Stick Izquierdo y la fuente de iluminación junto con su indicador visual orbitan alrededor del origen según el Stick Derecho.

### Escenario 3: Ajuste reactivo de parámetros del shader en el Inspector
- **Dado** el nodo raíz `ToonHatchingSandbox` en el editor o en runtime.
- **Cuando** se modifican propiedades exportadas como `cuts`, `hatch_scale` o `hatch_thickness`.
- **Entonces** los uniformes del `ShaderMaterial` se sincronizan de inmediato reflejando el cambio visual.

## 4. Casos Borde y Manejo de Errores
- Entrada dentro de la zona muerta (`deadzone < 0.12`) en cualquiera de los dos sticks no debe producir deriva (drift) en el cubo ni en la luz.
- La elevación (pitch) de la luz se limita a `[-85°, +85°]` para evitar inversiones bruscas en `look_at`.

## 5. Fuera de Alcance (Out of Scope)
- Combate, enemigos o físicas de desplazamiento de personaje dentro de esta sala de pruebas de shader.
