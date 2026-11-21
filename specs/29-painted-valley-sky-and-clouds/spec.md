# Especificación Funcional: Cielo y Nubes de Painted Valley (Sky Shader Procedural)

**Feature**: `29-painted-valley-sky-and-clouds`  
**Estado**: Especificado  
**Tipo**: Feature / Gráficos / Atmósfera / Shaders  

---

## 1. Visión General y Objetivos

Traducir el sistema de cielo atmosférico y nubes de *Painted Valley* (`sky.js` y `clouds.js` en `E:\www\Deeply\Game Dev\painted-valley\src\valley`) a un sistema nativo en Godot 4.x.

A diferencia del cielo de GodotSkys (basado en texturas panorámicas 2D desplazables por UV), el cielo de Painted Valley se caracteriza por:
1. **Gradiente tri-tonal continuo** (`zenith`, `mid`, `horizon`) derivado analíticamente de la elevación solar $e$ o la hora del día ($12.0$ a $20.4$ horas).
2. **Corona solar y resplandor atmosférico** (`uGlow` con tres potencias exponenciales $sd^6$, $sd^{90}$, $sd^{1400}$ y disco solar nítido).
3. **Nubes cúmulo estilizadas (Gouache / Cel)** con la paleta de iluminación pictórica (`uLit`, `uMid`, `uShade`, `uUnder`, `uHaze`) de Painted Valley, con bordes marcados sin degradados grises toscos.
4. **Control horario continuo ($12.0$ a $20.4$ horas)** con soporte para los 4 presets de iluminación (`Noon`, `Afternoon`, `Golden Hour`, `Sunset`).
5. **Aislamiento en Sandbox independiente (`sandbox_painted_sky.tscn`)** y conexión opcional en el nivel Bosque (`forest_level.gd`).

---

## 2. Requerimientos Funcionales

- **RF-01: Core Matemático de Painted Valley (`PaintedSkyCore`)**:
  - Implementar como clase pura `RefCounted` en `game/src/core/sky/painted_sky_core.gd`.
  - Definir la tabla canónica de claves de interpolación `KEYS` de `sky.js`:
    - Sunset ($e = 2^\circ$, hora $20.4$)
    - Golden Hour ($e = 11^\circ$, hora $18.5$)
    - Afternoon ($e = 27^\circ$, hora $16.0$)
    - Noon ($e = 50^\circ$, hora $12.0$)
  - Función `set_hour(hour: float)` que calcula la elevación solar $e = 64 - 62 \cdot t^{1.25}$, la dirección del sol en 3D (`sun_direction: Vector3`) siguiendo el vector de valle `HERO`, e interpola analíticamente todos los colores de cielo y nubes.
  - Métodos utilitarios `apply_preset(index: int)` para saltar a Noon (0), Afternoon (1), Golden Hour (2) y Sunset (3).

- **RF-02: Sky Shader Procedural (`painted_sky.gdshader`)**:
  - Shader de tipo `shader_type sky` en `game/src/shaders/sky/painted_sky.gdshader`.
  - Gradiente vertical analítico con curvas de potencia de `sky.js`:
    ```glsl
    float h = max(EYEDIR.y, 0.0);
    vec3 col = mix(u_horizon, u_mid, smoothstep(0.0, 0.3, pow(h, 0.8)));
    col = mix(col, u_zenith, smoothstep(0.18, 0.85, h));
    ```
  - Resplandor solar de tres capas (`u_glow`) y disco solar nítido (`u_sun_color`).
  - Capa de nubes cúmulo generadas mediante funciones de ruido analítico celular / cúmulos con sombreado pictórico (`u_cloud_lit`, `u_cloud_mid`, `u_cloud_shade`, `u_cloud_under`).

- **RF-03: Adaptador Visual Reactivo (`PaintedSkyAdapter`)**:
  - Nodo `WorldEnvironment` `@tool` en `game/src/adapters/painted_sky_adapter.gd`.
  - Exportación en el Inspector mediante `@export_group("Hora y Atmósfera (Painted Valley)")`:
    - `hour` (rango $12.0$ a $20.4$)
    - `preset` (Noon, Afternoon, Golden Hour, Sunset, Custom)
    - `cloud_coverage`, `cloud_density`, `cloud_scale`
  - Setters reactivos que actualizan inmediatamente el `ShaderMaterial` en juego y en Live Preview del editor.

- **RF-04: Sandbox Interactivo (`SandboxPaintedSky`)**:
  - Escena `game/src/scenes/sandbox_painted_sky.tscn` y script `sandbox_painted_sky.gd`.
  - Rotación 360° con arrastre de ratón.
  - HUD responsive con slider / atajos de hora `[← / →]`, botones de presets `[1-4]`, y botón de retorno al `BootSelector`.

- **RF-05: Integración en `BootSelector`**:
  - Botón `[ 5 ] 🎨 Sandbox Cielo Painted Valley (Procedural)` con navegación por teclado (`KEY_5`) y Gamepad D-Pad.

- **RF-06: Conmutación en el Nivel Bosque (`forest_level.gd`)**:
  - Propiedad `@export_enum("Procedural Nativo (Godot)", "GodotSkys", "Painted Valley") var sky_mode` para alternar la atmósfera en tiempo de diseño o ejecución sin romper la colorimetría de la vegetación.

---

## 3. Criterios de Aceptación

- [ ] `PaintedSkyCore` implementado como `RefCounted` con 100% de aislamiento y pruebas unitarias.
- [ ] `painted_sky.gdshader` compila sin errores ni warnings en Godot 4.7+.
- [ ] `PaintedSkyAdapter` funciona en modo `@tool` y responde a cambios de hora y presets.
- [ ] `sandbox_painted_sky.tscn` permite previsualizar el ciclo completo de $12.0$h a $20.4$h.
- [ ] `boot_selector.gd` soporta 5 botones con ciclo de foco y atajos actualizados.
- [ ] `forest_level.gd` incluye la opción de conmutación de cielo.
- [ ] Pruebas unitarias automatizadas (`test_painted_sky.gd`) pasando al 100%.
- [ ] `.\test.cmd` ejecuta sin regresiones.
