# Especificación: Animación de Caminar de Durazno y Soporte de Locomoción

- **ID**: `58-durazno-walking-animation`
- **Estado**: Completado
- **Fecha**: 2026-11-15

## 1. Objetivo y Resumen
Integrar la animación de caminata externa proveniente de Mixamo (`Durazno_Walking.fbx`) sobre el modelo humanoide Chibi `Durazno` (`durazno_lowpoly_nohair.glb` / `durazno_lowpoly_nohair.fbx`), permitiendo testearla de forma inmediata en dos entornos:
1. **Showroom de Animaciones (`AnimationShowroomLevel`)**: Inspección orbital 360° con zoom, control de velocidad (slow-mo / normal) y botón dedicado para reproducir el ciclo de caminata en el sitio.
2. **Entornos de Juego Libre (`ForestLevel` / `InicioLevel`)**: Control jugable de Durazno donde el movimiento de stick/cruceta active fluidamente la animación de caminar cuantizada a 15 FPS stepped (estética retro Nintendo DS).

Adicionalmente, se formaliza la semántica de `STATE_WALK` en la arquitectura visual para distinguir o mapear el desplazamiento de marcha manteniendo paridad total con `STATE_RUN`.

---

## 2. Reglas de Negocio y Mecánicas

- **RN-01 (Extracción e Inyección de Animación Mixamo)**:
  - Cuando el modelo cargado sea `durazno`, el adaptador visual (`GodotCharacterVisualAdapter`) debe verificar la existencia de `res://assets/models/characters/durazno/Durazno_Walking.fbx`.
  - Instanciar la escena empaquetada temporalmente en memoria, extraer el clip de animación Mixamo (`mixamo_com` o primer clip), duplicarlo como un recurso independiente de tipo `Animation`, configurar `loop_mode = Animation.LOOP_LINEAR` y registrarlo en el `AnimationPlayer` con el nombre canónico `"Durazno_Walking"` (y alias `"Walk"` / `"walk"`).

- **RN-02 (Semántica de Locomoción y STATE_WALK)**:
  - `CharacterVisualConfig` introduce la constante `STATE_WALK = "WALK"` como estado visual canónico de locomoción a pie.
  - La resolución de clips en `_resolve_clip_name()` mapea tanto `STATE_WALK` como `STATE_RUN` a candidatos de marcha: `["Durazno_Walking", "Dwarf_Walk", "Running_A", "Walking_A", "walk", "Walk", "run", "Run", "mixamo_com"]`.

- **RN-03 (Fidelidad Visual NDS a 15 FPS Stepped)**:
  - La animación de caminar se muestrea a la tasa discreta de 15 FPS (`stepped_time`) gobernada por `CharacterVisualCore`, manteniendo las físicas y el input polling a 60 Hz.

- **RN-04 (Inspección en Showroom de Animaciones)**:
  - `AnimationShowroomLevel` añade un botón interactivo y acción rápida para activar el estado de caminata (`STATE_WALK` / `"Durazno_Walking"`), permitiendo alternar entre `IDLE`, `WALK` y ataques mientras se orbita con la cámara 3D.

- **RN-05 (Soporte Jugable en Escenas de Nivel)**:
  - Permitir configurar o alternar el modelo activo del jugador a `durazno_lowpoly_nohair.glb` de forma limpia y reutilizable (mediante `@export` o configuración de inspector en `GodotPlayerController` / `CharacterVisualConfig`), asegurando que al desplazarse por el Bosque o Nivel Inicio, Durazno camine con su animación asignada.

---

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Carga e Inyección del Clip de Caminata
- **Dado** que se inicializa `GodotCharacterVisualAdapter` con el modelo `durazno_lowpoly_nohair.glb`.
- **Cuando** se ejecuta `_load_external_animations_if_present()`.
- **Entonces** el `AnimationPlayer` interno debe contener la animación `"Durazno_Walking"` con `loop_mode == Animation.LOOP_LINEAR` y duración mayor a 0 segundos.

### Escenario 2: Resolución de Estado STATE_WALK
- **Dado** un `AnimationPlayer` con el clip `"Durazno_Walking"`.
- **Cuando** se solicita resolver el nombre de clip para `CharacterVisualConfig.STATE_WALK` o `CharacterVisualConfig.STATE_RUN`.
- **Entonces** `_resolve_clip_name()` retorna `"Durazno_Walking"`.

### Escenario 3: Reproducción en Showroom
- **Dado** que se abre `res://src/scenes/showroom/animation_showroom_level.tscn` y se selecciona el modelo Durazno.
- **Cuando** el usuario pulsa el botón o atajo de "Caminar / Walk".
- **Entonces** Durazno entra en postura de caminata cíclica en el sitio, respondiendo a la cámara orbital y al botón de Slow-Motion.

### Escenario 4: Locomoción en Juego Libre
- **Dado** el jugador configurado con el avatar de Durazno en `ForestLevel` o `InicioLevel`.
- **Cuando** el jugador empuja el stick analógico o cruceta con velocidad horizontal mayor al umbral.
- **Entonces** el adaptador visual reproduce el ciclo de caminata a 15 FPS stepped y proyecta su `BlobShadow` en el suelo sin deformaciones en el esqueleto.

---

## 4. Casos Borde y Manejo de Errores
- **Archivo FBX faltante o renombrado**: Si `Durazno_Walking.fbx` no se encuentra en disco, el sistema no debe fallar ni arrojar excepciones; mantiene el fallback visual o pose base sin crash.
- **Nombres de clip variables en Mixamo**: El extractor busca tanto `"mixamo_com"`, `"mixamo.com"` o el primer clip disponible en el `AnimationPlayer` del FBX.
- **Root Motion**: Si el FBX contiene desplazamiento en la raíz (Hips / Root), se limpia la traslación $X/Z$ para forzar `In-Place` determinista y evitar desfases con el `CharacterBody3D`.

---

## 5. Fuera de Alcance (Out of Scope)
- Animaciones de combate (ataque 1-2-3, salto, magia) para Durazno (se abordarán en especificaciones posteriores cuando se incorporen sus FBX correspondientes).
- Sistema de peinado / cabello dinámico para Durazno (el modelo actual es `durazno_lowpoly_nohair`).
