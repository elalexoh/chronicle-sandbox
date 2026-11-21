# Especificación: Calibración Frontal del Combo de 3 Golpes, Espada por Rig y After Image Sincronizado (Editor-First)

- **ID**: `91-combo-attack-pose-editor-tuning`
- **Estado**: Completado
- **Fecha**: 2026-11-18

## 1. Objetivo y Resumen
Revisar y corregir la animación procedural del combo de suelo (`ATTACK_1 → ATTACK_2 → ATTACK_3`) para que:
1. Los 3 golpes se ejecuten **centrados hacia el frente** del personaje.
2. La **espada quede orientada correctamente** (el filo encabeza el corte) en cada rig, tomando **Durazno (Mixamo)** como referencia.
3. El **after image (estela)** siga la **punta real de la espada** cuadro a cuadro, en lugar de ser un arco fijo que solo cambia de opacidad.
4. Todo se pueda **previsualizar y ajustar desde el Editor de Godot** sin ejecutar el juego.

### Diagnóstico del estado actual (motivación)
- Poses 100% hardcodeadas con `lerpf(...)` en `GodotCharacterVisualAdapter._apply_combat_weapon_and_slash_pose()`; cero `@export`.
- Golpe 1 con yaw de torso asimétrico (`-0.55 → +0.65 rad`), termina ~37° desviado del frente.
- En rig Mixamo (Durazno) `_right_arm_node`/`_left_arm_node` son `null`: el brazo queda en Idle y solo rotan torso y espada dentro de la mano. Las rotaciones de `_sword_pivot` fueron calibradas para el socket Kenney (roll −45°), no para el hueso `mixamorig_RightHand`.
- `SlashArcMesh` es un arco estático de 135° hijo de `_character_root` (gira con el torso) y solo modula alpha: no está sincronizado con la trayectoria de la espada.
- Duraciones de ataque duplicadas en el adaptador (`26/28/38` frames) en vez de leerse de `MeleeCombatConfig`.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Perfil de Pose por Golpe como Recurso Editable)**: Cada golpe del combo tiene un recurso `.tres` (`AttackPoseProfile`) editable en el Inspector que define, como mínimo:
  - Poses clave en tiempo normalizado `t ∈ [0, 1]`: **Anticipación**, **Impacto** y **Seguimiento** (follow-through), cada una con rotación de torso (yaw/pitch), hombro/brazo derecho, brazo izquierdo y pivote de espada.
  - Curva de interpolación entre poses (reutilizando el latigazo `CombatMotionCurves` por defecto, reemplazable por `Curve`).
  - Ventana activa de estela (`trail_start_t`, `trail_end_t`).
  - Agrupación con `@export_group` / `@export_range` en grados (no radianes) para legibilidad del diseñador.
- **RN-02 (Trayectorias Canónicas Centradas al Frente)**: Valores por defecto calibrados para Durazno:
  - **Golpe 1**: tajo horizontal de **derecha a izquierda** a la altura del pecho.
  - **Golpe 2**: revés horizontal de **izquierda a derecha**.
  - **Golpe 3**: tajo **vertical de arriba hacia abajo** (finisher).
  - En la pose de **Impacto**, la punta de la espada debe estar dentro de **±10°** del eje frontal local del personaje (`+Z` del modelo) y el yaw del torso dentro de **±5°**. El barrido debe ser aproximadamente simétrico respecto al eje frontal (diferencia de amplitud izquierda/derecha ≤ 15°).
- **RN-03 (Offset de Empuñadura por Rig)**: Un perfil de rig (`WeaponGripProfile`) define la transformación local de la espada respecto al socket de mano para cada familia de rig (`MIXAMO`, `KENNEY`, `KAYKIT`, `FALLBACK`). Durazno (Mixamo) es la referencia; los demás rigs heredan los mismos `AttackPoseProfile` y solo difieren en este offset. Con el offset correcto, el **filo de la hoja encabeza la dirección del corte** en los 3 golpes.
- **RN-04 (Articulación de Brazo en Rig Mixamo)**: En rigs Mixamo, el brazo derecho (hombro/antebrazo) se articula proceduralmente **sobre** la animación Idle, de modo que el brazo acompañe visiblemente el corte (no solo la muñeca). Al salir del ataque, la recuperación inercial hacia Idle existente (5 frames) se conserva.
- **RN-05 (After Image que Sigue la Punta)**: La estela se construye muestreando cada frame (60 Hz) las posiciones de **base y punta de la hoja**, formando una cinta (ribbon) que:
  - Vive en espacio del mundo/escena (no hija de `_character_root`), para no girar con el torso.
  - Solo registra muestras dentro de la ventana activa del perfil (RN-01).
  - Se desvanece de la cabeza (punta actual, opaca) a la cola (muestras antiguas, transparentes).
  - Parámetros en Inspector: `trail_enabled`, `trail_max_samples` / duración, `trail_color`, `trail_width_scale`, `trail_fade_curve`.
  - Durante *hitstop* la estela se congela junto con la pose (no avanza ni desaparece).
  - Se reemplaza el `SlashArcMesh` estático para los golpes 1-3.
- **RN-06 (Previsualizador `@tool` en Showroom)**: `AnimationShowroomLevel` expone en el Inspector:
  - `preview_attack` (`@export_enum`: Golpe 1, Golpe 2, Golpe 3), `preview_time` (`@export_range(0, 1)`), `preview_autoplay`, `preview_speed`, `preview_show_trail`, `preview_show_forward_gizmo` (línea del eje frontal y marcador en la punta de la espada).
  - Al mover `preview_time` o editar cualquier campo del `AttackPoseProfile` o `WeaponGripProfile`, el viewport 3D del editor actualiza al instante la pose, la espada y la estela acumulada hasta ese `t`.
  - Guardas `Engine.is_editor_hint()` para no afectar el runtime; en runtime el Showroom sigue funcionando como hoy.
- **RN-07 (Fuente Única y Agnóstica a la Escena)**: Los mismos recursos `.tres` se asignan como `@export` en `GodotPlayerController` (grupo `Combo Attack Poses`) y los consume `GodotCharacterVisualAdapter` en todas las escenas (Tutorial, Bosque, Hub, HubTownPrototype, Showroom). Ninguna escena reimplementa poses.
- **RN-08 (Duraciones desde Config)**: La duración usada para normalizar `t` se obtiene de `MeleeCombatConfig` (frames por golpe), eliminando la duplicación en el adaptador.
- **RN-09 (Pruebas Automatizadas)**: Lógica de muestreo de poses y buffer de estela en Core puro (`RefCounted`) con tests headless; tests de adaptador que verifican orientación frontal en impacto, estela fuera de `_character_root`, y articulación del brazo en Durazno.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Golpes centrados al frente
- **Dado** Durazno mirando hacia `+Z` con los perfiles por defecto.
- **Cuando** se evalúa cada golpe (1, 2, 3) en su `t` de Impacto.
- **Entonces** la punta de la espada está dentro de ±10° del eje frontal y el yaw del torso dentro de ±5°.

### Escenario 2: Dirección del corte por golpe
- **Dado** los perfiles por defecto.
- **Cuando** se muestrea la punta de la espada de `t = trail_start_t` a `t = trail_end_t`.
- **Entonces** en Golpe 1 la punta avanza de derecha a izquierda (X local decrece), en Golpe 2 de izquierda a derecha (X local crece) y en Golpe 3 de arriba hacia abajo (Y local decrece).

### Escenario 3: Espada orientada en todos los rigs
- **Dado** los 4 personajes jugables (`durazno`, `cubito`, `annia`, `orc`).
- **Cuando** ejecutan el Golpe 1 en su `t` de Impacto.
- **Entonces** la hoja apunta hacia afuera del cuerpo (punta más alejada del torso que la empuñadura) y la punta respeta la tolerancia frontal de RN-02.

### Escenario 4: Brazo de Durazno acompaña el corte
- **Dado** Durazno ejecutando el Golpe 1.
- **Cuando** se comparan las rotaciones del hueso del brazo derecho en Anticipación e Impacto.
- **Entonces** difieren de forma apreciable (≥ 20°) respecto a la pose Idle.

### Escenario 5: Estela sincronizada con la punta
- **Dado** un golpe en curso con `trail_enabled = true`.
- **Cuando** avanza un frame dentro de la ventana activa.
- **Entonces** la muestra más reciente de la estela coincide con la posición global actual de la punta de la espada (tolerancia 1 cm) y el nodo de la estela no es descendiente de `_character_root`.

### Escenario 6: Ajuste en editor sin ejecutar
- **Dado** la escena Showroom abierta en el editor.
- **Cuando** el diseñador cambia `preview_attack = Golpe 3` y arrastra `preview_time` de 0 a 1, o modifica el yaw de Impacto en el `.tres`.
- **Entonces** el personaje en el viewport cambia de pose, la espada se mueve y la estela se dibuja hasta el `t` actual, sin presionar Play.

### Escenario 7: Paridad entre escenas
- **Dado** un ajuste guardado en `attack_1_pose.tres`.
- **Cuando** se juega el combo en Tutorial, Bosque o Hub.
- **Entonces** se ve el mismo resultado que en el previsualizador.

## 4. Casos Borde y Manejo de Errores
- **Perfil nulo** en el Inspector: se usan valores por defecto embebidos idénticos a los `.tres` de fábrica (sin crash).
- **Rig sin huesos/nodos de brazo** (fallback): se animan solo torso y espada; se emite un único `push_warning` informativo en editor.
- **Rig no reconocido**: se usa el `WeaponGripProfile` `FALLBACK`.
- **Ataque cancelado o encadenado a mitad**: la estela del golpe anterior se desvanece rápidamente (≤ 4 frames) en vez de desaparecer de golpe; el nuevo golpe inicia una estela limpia.
- **Hitstop**: pose y estela congeladas.
- **`trail_enabled = false`**: no se crean ni actualizan muestras.
- **Cambio de modelo en vivo (`switch_model`)**: se reconstruye la estela y se reasigna el `WeaponGripProfile` correspondiente sin nodos duplicados.
- **Valores fuera de rango**: clamp en `@export_range`; `trail_start_t ≤ trail_end_t` forzado.

## 5. Fuera de Alcance (Out of Scope)
- Ataque cargado (Spin 360°) y Ataque Aéreo: mantienen su comportamiento actual (pueden migrar al mismo sistema en una spec futura).
- Clips de ataque nativos Mixamo/FBX horneados.
- Cambios en hitbox, daño, knockback o cadencia del combo (`MeleeCombatCore`).
- Efectos de pasto, chispas, shake y onda de choque (se conservan; solo se reubican sus disparos si dependen del arco viejo).
- Nuevos sonidos.
