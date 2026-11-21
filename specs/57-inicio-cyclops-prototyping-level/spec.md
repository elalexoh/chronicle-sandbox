# Especificación Funcional: Nivel de Prototipado 'Inicio' con Cyclops Level Builder

- **ID de Spec**: `57-inicio-cyclops-prototyping-level`
- **Fecha**: 2026-11-14
- **Estado**: Aprobado para Planificación

---

## 1. Contexto y Propósito

Con el plugin **Cyclops Level Builder** (v1.5.3) instalado y habilitado en el proyecto, el equipo de diseño y desarrollo requiere un nuevo nivel jugable y editable llamado **`Inicio`** (`res://levels/inicio/inicio_level.tscn`).
Este nivel sirve como base de prototipado rápido en 3D (greyboxing) para modelar, extruir y esculpir mazmorras o aldeas con Cyclops en el editor de Godot, a la vez que permite ingresar inmediatamente en modo juego para controlar al Clavat con paridad 1:1 de mecánicas (locomoción 8 direcciones, salto determinista, combate melee y sombras blob).

---

## 2. Requerimientos Funcionales

### RF-01: Estructura de Escena Canónica `InicioLevel`
- Crear la escena `res://levels/inicio/inicio_level.tscn` con controlador de nivel `inicio_level.gd`.
- Raíz `Node3D` con grupos organizados:
  - `Environment`: Iluminación direccional (`DirectionalLight3D` con ángulo cenital retro), `WorldEnvironment` con iluminación ambiental clara y cielo procedural neutro.
  - `Geometry_Cyclops`: Estructura base de prototipado 2x2.
  - `Player`: Instancia de `GodotPlayerController` inicializada con el rig de Clavat Knight (`kenney_character.glb`), animación a 15 FPS stepped y sombra circular (`BlobShadow`).
  - `Camera`: `FollowCameraCore` o cámara 3D con perspectiva isométrica NDS (pitch $38^\circ$, distancia y seguimiento suave del jugador).
  - `HUD`: Panel HUD retro mínimo con telemetría de rendimiento (`PerformanceMonitorCore`), leyenda de controles adaptativa y tecla/botón para regresar a `BootSelector`.

### RF-02: Cuadrícula Modular 2x2 con Bloques Cyclops
- Disponer una cuadrícula modular de 4 bloques/cuadrantes (`2x2`):
  - Cuadrante Noroeste (NW: $[-10, 0, -10]$)
  - Cuadrante Noreste (NE: $[+10, 0, -10]$)
  - Cuadrante Suroeste (SW: $[-10, 0, +10]$) - Zona de spawn del jugador.
  - Cuadrante Sureste (SE: $[+10, 0, +10]$)
- Cada cuadrante cuenta con su geometría inicial `CyclopsBlock` / `CyclopsBlocks` o suelo de prototipado base con colisión física activa, listo para ser seleccionado en el editor de Godot para extruir caras, añadir desniveles, escaleras, arcos o muros.

### RF-03: Paridad de Jugabilidad y Controles Agnósticos
- El personaje en `inicio_level.tscn` debe comportarse de forma idéntica al resto de escenas del juego (`Scene-Agnostic Gameplay Architecture`):
  - Movimiento en 8 direcciones a 60 Hz.
  - Salto determinista con `Espacio` / botón `(A)` de gamepad.
  - Combos melee 1-2-3 con `[A]` de Nintendo / `(X)` de Xbox / `J`.
  - Retorno al selector de arranque (`boot_selector.tscn`) mediante `[ESCAPE]` en teclado o `[Start]` en gamepad.

### RF-04: Integración en `BootSelector`
- Añadir el botón correspondiente en `boot_selector.tscn` / `boot_selector.gd` para arrancar directamente en el nivel `Inicio`.

---

## 3. Criterios de Aceptación

1. La escena `res://levels/inicio/inicio_level.tscn` se instancia correctamente sin errores ni advertencias de dependencias.
2. La geometría contiene los 4 cuadrantes modulares 2x2 de Cyclops con colisión física funcional.
3. El jugador puede moverse, saltar y caminar sobre toda la superficie del nivel 2x2.
4. `BootSelector` incluye la opción de cargar `Inicio` y navega fluidamente con teclado y gamepad.
5. Toda la suite de pruebas unitarias (`.\test.cmd`) pasa al 100% en verde con nuevas pruebas dedicadas.
