# Especificación: Shader Retro NDS y Modelo de Personaje Clavat

- **ID**: `04-retro-nds-shader-and-character-model`
- **Estado**: Completado
- **Fecha**: 2026-11-07

## 1. Objetivo y Resumen
Integrar el pipeline visual estilo **Nintendo DS (*FFCC: Ring of Fates* / *Echoes of Time*)** reemplazando la cápsula placeholder del jugador en el *Test Arena* por el modelo 3D riggeado de **Clavat (*KayKit Adventurer - Knight*)** con espada y escudo visibles, aplicando un shader retro con iluminación por vértices (`vertex_lighting`) y filtrado estricto de texturas `filter_nearest`, reproducción de animaciones cuantizadas a bajo framerate (`15 FPS` stepped) para los 4 estados de locomoción actuales (`Idle`, `Run`, `Jump/Fall`, `Casting Stance [Y]`) y una sombra circular proyectada en el suelo (*Blob Shadow*) para lectura espacial de saltos 3D.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Shader Retro Hardware NDS)**: El shader `retro_nds.gdshader` debe utilizar renderizado con iluminación por vértices (`render_mode vertex_lighting`) y muestreo de texturas `filter_nearest` sin desenfoque bilinear ni temblor de vértices tipo PS1, replicando la estabilidad geométrica y nitidez pixelada de Nintendo DS.
- **RN-02 (Modelo Clavat y Equipamiento Inicial)**: El controlador visual del jugador cargará el modelo `.glb` de *Clavat (Knight)* desde `res://assets/models/characters/` mostrando la espada en la mano derecha y el escudo en la mano izquierda. Si el recurso `.glb` no está disponible o se ejecuta en un entorno de prueba aislado, debe activarse un fallback geométrico articulado libre de errores.
- **RN-03 (Máquina de Estados de Animación Determinista)**: El núcleo `CharacterVisualCore` (en `src/core/`, `RefCounted` puro) resolverá en cada tick el estado de animación prioritario según el estado de locomoción:
  1. `CASTING_STANCE`: Cuando `is_holding_stance == true` (botón `[Y]` presionado en el suelo).
  2. `JUMP_FALL`: Cuando `is_on_floor == false` (en ascenso o caída tras saltar con `[B]`).
  3. `RUN`: Cuando `is_on_floor == true` y la velocidad horizontal es mayor a `0`.
  4. `IDLE`: Cuando `is_on_floor == true`, sin movimiento horizontal y sin mantener `[Y]`.
- **RN-04 (Muestreo de Animación Stepped a 15 FPS)**: La reproducción de animaciones del personaje avanzará de forma discretizada a **15 FPS** (acumulando `delta` y actualizando la pose cada `1.0 / 15.0 = 0.0666s`) para dar el aspecto de animación retro de Nintendo DS sin alterar la física que corre a `60 Hz`.
- **RN-05 (Blob Shadow Proyectada en el Suelo)**: Bajo el personaje se proyectará una sombra circular oscura (*Blob Shadow*) sobre la superficie inferior inmediata (`ground_y`). Al saltar, la sombra permanece pegada al suelo reduciendo su escala y opacidad proporcionalmente a la altura sobre el suelo (`height_above_ground`), facilitando el cálculo visual de aterrizaje en las plataformas del *Test Arena*.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Transición de Animaciones según Locomoción y Postura
- **Dado** que el jugador se encuentra en el suelo sin presionar botones (`IDLE`)
- **Cuando** presiona una de las 8 direcciones de la cruceta, salta con `[B]` o mantiene `[Y]`
- **Entonces** `CharacterVisualCore` transiciona determinísticamente a `RUN`, `JUMP_FALL` o `CASTING_STANCE` respectivamente, respetando la prioridad `CASTING_STANCE > JUMP_FALL > RUN > IDLE`.

### Escenario 2: Cuantización Temporal de Animación a 15 FPS (Stepped)
- **Dado** que el juego ejecuta ticks de física a `60 Hz` (`delta ≈ 0.0166s`)
- **Cuando** `CharacterVisualCore` acumula tiempo de animación a una tasa objetivo de `15 FPS` (`step = 0.0666s`)
- **Entonces** el tiempo muestreado de la pose solo cambia cada 4 frames de `60 Hz`, manteniendo la física fluida a `60 FPS` pero la pose visual con cadencia retro.

### Escenario 3: Cálculo de Sombra Circular (Blob Shadow) durante el Salto
- **Dado** que el jugador salta desde `y = 0.0` hasta una altura `y = 1.5m` sobre el suelo (`ground_y = 0.0`)
- **Cuando** se calcula el estado del *Blob Shadow* en `CharacterVisualCore`
- **Entonces** la posición vertical de la sombra se mantiene en `ground_y + offset_epsilon`, mientras que su factor de escala y opacidad disminuyen suavemente conforme aumenta la altura hasta un mínimo configurable.

### Escenario 4: Aplicación del Material Retro NDS y Fallback Seguro
- **Dado** que se instancia el personaje en el *Test Arena*
- **Cuando** el adaptador visual construye la jerarquía 3D del Clavat
- **Entonces** todas las superficies del modelo reciben el shader `retro_nds.gdshader` con `vertex_lighting` y `filter_nearest`, y la suite `.\test.cmd` pasa al 100% en modo headless.

## 4. Casos Borde y Manejo de Errores
- **Ausencia de archivo `.glb` o ejecución en test unitario**: Si el recurso 3D no existe o falla al cargar, el adaptador construye automáticamente una malla Chibi articulada de respaldo con espada/escudo y el mismo shader retro NDS sin lanzar errores ni detener la escena.
- **Suelo en desnivel o plataformas elevadas (`0.5m`, `1.0m`, `1.5m`)**: Si un raycast vertical hacia abajo no detecta suelo dentro del rango máximo (ej. fuera de bordes), la *Blob Shadow* usa el `y = 0.0` base del arena o se oculta limpiamente sin producir `NaN` ni divisiones por cero.
- **Deltas irregulares o nulos (`delta <= 0.0`)**: El acumulador de animación a 15 FPS ignora deltas negativos o cero sin entrar en bucles infinitos.

## 5. Fuera de Alcance (Out of Scope)
- Combos de ataque con espada, *hitboxes/hurtboxes* y daño (pertenecen a la siguiente especificación `05-melee-combat-and-feedback`).
- Cambio dinámico de armas desde menú de inventario (se abordará en la especificación de equipamiento).
- Compañeros IA e interfaz de grupo.
