# Especificación: Fases de Combate (Anticipación, Contacto, Recuperación) y Pulido IK para Durazno

- **ID**: `204-durazno-combo-phases-and-ik-polish`
- **Estado**: Pendiente de aprobación (`sdd-plan` / `sdd-tasks` listos)
- **Fecha**: 2026-12-11

## 1. Objetivo y Resumen
Corregir la pérdida de estructura de 3 fases en los clips separados de combate de Durazno en [durazno_combo_v2.glb](file:///e:/www/Deeply/clone-ffcc/game/assets/models/characters/durazno/durazno_combo_v2.glb) mediante un pipeline **Model-First** en `durazno_animations.blend` (con validación IK/codos anti-inversión a 60 Hz) y sincronización fase-a-fase en Godot (`MeleeCombatConfig`, `CharacterVisualCore` y `GodotCharacterVisualAdapter`).

Cada animación de ataque y desplazamiento (`Durazno_Attack_1`, `Durazno_Attack_2`, `Durazno_Attack_3`, `Durazno_Charge_Attack`, `Durazno_Dash`) pasa a ser **100% autocontenida** con **Anticipación (`WINDUP`) → Contacto (`ACTIVE`) → Recuperación (`RECOVERY`)**, manteniendo el ritmo ágil para Dagas Duales (`28f / 30f / 36f` en combo, `28f` en carga y `18f` en dash a `60 Hz`).

## 2. Reglas de Negocio / Mecánicas

### 2.1 Estándar de Animación Autocontenida y QA Biomecánico (`durazno_animations.blend` → `durazno_combo_v2.glb`)
- **RN-01 (Clips Autocontenidos en 3 Fases):** Cada clip individual debe iniciar desde guardia/reposo coherente (excepto `Durazno_Charge_Attack`, que parte exactamente de la pose de `Durazno_Charge_Stance` sin retroceso muerto), atravesar **Anticipación**, ejecutar un **Contacto** rápido y legible adaptado a **Dagas Duales**, y concluir con **Recuperación** estable hasta regresar a guardia/reposo con pies plantados (`LF.z, RF.z <= 0.06m` en el frame final). El encadenamiento rápido entre eslabones sigue ocurriendo vía *combo cancel* al superar `combo_cancel_frame`.
- **RN-02 (Ritmo Ágil Dagas Duales a 60 Hz):**
  - `Durazno_Attack_1` (`28f` = `0.467s`): `WINDUP` `0..6f` → `ACTIVE` `7..16f` (pico de velocidad diagonal derecha→izquierda en `8..12f`) → `RECOVERY` `17..28f` (retorno limpio a guardia).
  - `Durazno_Attack_2` (`30f` = `0.500s`): `WINDUP` `0..5f` (cruce de codos cargados) → `ACTIVE` `6..18f` (tajo cruzado dual izquierda→derecha) → `RECOVERY` `19..30f` (retorno a guardia).
  - `Durazno_Attack_3` (`36f` = `0.600s`): `WINDUP` `0..11f` (preparación + compresión `Hips`) → `ACTIVE` `12..25f` (arco de salto real ascendente en `Hips` + slam doble descendente en `20..25f`) → `RECOVERY` `26..36f` (amortiguación de aterrizaje y retorno a guardia).
  - `Durazno_Charge_Stance` (`24f` = `0.400s`): ciclo continuo estable sin teleports.
  - `Durazno_Charge_Attack` (`28f` = `0.467s`): arranca inmediato desde `Charge_Stance` (`0..3f` impulso inicial sin retroceso, `4..16f` estocada frontal cruzada doble, `17..28f` frenado y retorno a guardia).
  - `Durazno_Dash` (`18f` = `0.300s`): **silueta diferenciada** de `Charge_Attack` (torso agachado aerodinámico, brazos barridos hacia atrás sin gesto frontal de ataque, recuperación estable a guardia en `13..18f`).
- **RN-03 (Guardrails IK y Anti-Inversión de Codos):** Según `.agents/skills/blender-combat-ik-qa/SKILL.md`, todo clip exportado en `durazno_combo_v2.glb` debe superar un script gate read-only/post-bake sobre el 100% de sus frames:
  - Ángulo de codo (`Arm`–`ForeArm`–`Hand`) entre `15°` y `135°` (prohibida hiperextensión rígida con `ForeArm` congelado `< 2°` de arco funcional durante todo el swing).
  - Codo apuntando al hemisferio posterior anatómico (`dot(elbow_back, chest_back) > -0.15`).
  - Continuidad de cuaterniones (`q_prev.dot(q_curr) > 0`) y delta angular por frame `< 35°` en `Arm`/`ForeArm` (eliminando el *pop* de `144.4°` observado en `Durazno_Attack_3 f3`).
  - Conservación del desplazamiento vertical real de `mixamorig:Hips` en `Attack_3` (`ΔHipsZ >= +0.18m` sobre reposo en el ápice aéreo) y limpieza horizontal `Hips X/Y` *in-place*.

### 2.2 Sincronización Fase-a-Fase y Calibración 60 Hz en Godot
- **RN-04 (Calibración `MeleeCombatConfig` 1:1 con los Clips):** Actualizar los valores por defecto en `MeleeCombatConfig` para alinear duraciones, ventanas activas y *cancel windows* con `durazno_combo_v2.glb`:
  - `ATTACK_1`: `total=28`, `active=7..16`, `combo_cancel=16`, `faf=22`.
  - `ATTACK_2`: `total=30`, `active=6..18`, `combo_cancel=18`, `faf=23`.
  - `ATTACK_3`: `total=36`, `active=12..25`, `jump_cancel=25`, `faf=27`.
  - `CHARGE_ATTACK`: `total=28`, `active=4..16`, `faf=21`.
  - `DASH`: `total=18`, `active=12`, `iframes_end=12`, `cooldown=27`.
- **RN-05 (Mapeo Determinista por Fases en `src/core/`):** Incorporar un helper puro (`CombatAnimationPhaseCore`) que traduzca el progreso dentro de `LEAD_IN`, `ATTACK` y `FOLLOW_THROUGH` (o `stepped_time` normalizado por fase) a los marcadores normalizados de fase del clip (`clip_windup_end_norm`, `clip_active_end_norm`). Así, aunque un Game Designer modifique `total_frames` o `active_start/end` en el Inspector, la animación visual mantiene alineado su tramo de anticipación con `LEAD_IN`, su tajo con `ATTACK` y su recuperación con `FOLLOW_THROUGH`.
- **RN-06 (No Regresión en Presets y Armas):** Mantener compatibilidad con `durazno_lowpoly.glb` (fallback), otros personajes (`Kenney`, `Annia`, `Orc`) y con `fae_daggers_profile.tres` + `executioner_sword_profile.tres`.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Cada ataque individual muestra Anticipación, Contacto y Recuperación completos
- **Dado** `durazno_combo_v2.glb` exportado e importado en Godot
- **Cuando** se ejecuta `ATTACK_1`, `ATTACK_2`, `ATTACK_3` o `CHARGE_ATTACK` de forma aislada (sin encadenar combo)
- **Entonces** la mano y el torso ejecutan anticipación inicial, alcanzan el pico de velocidad de tajo dentro de `[active_start, active_end]` y regresan en `FOLLOW_THROUGH` hacia pose de guardia estable con pies en suelo.

### Escenario 2: Corrección del pop en `Attack_3` y recuperación de impulso vertical de cadera
- **Dado** `Durazno_Attack_3` en `durazno_combo_v2.glb`
- **Cuando** se auditan todos sus frames (`0..36f`) con el validador biomecánico
- **Entonces** ningún frame supera `35°` de salto brusco en `RightArm`/`RightForeArm`, el codo mantiene flexión válida (`15°..135°` sin invertirse) y `Hips` asciende al menos `+0.18m` durante el salto antes de aterrizar en el *slam*.

### Escenario 3: Silueta diferenciada entre `Durazno_Dash` y `Durazno_Charge_Attack`
- **Dado** el paquete `durazno_combo_v2.glb`
- **Cuando** se comparan las trayectorias de manos y torso en fase activa de `Durazno_Dash` y `Durazno_Charge_Attack`
- **Entonces** `Durazno_Charge_Attack` arranca directo desde `Charge_Stance` avanzando ambas dagas hacia el frente (`+Z`/`-Y` adelante), mientras `Durazno_Dash` barre ambos brazos hacia atrás en postura evasiva rasante sin estocada frontal.

### Escenario 4: Mapeo determinista fase-a-fase ante tuning del diseñador
- **Dado** `MeleeCombatConfig` ajustado en el Inspector (por ejemplo, `attack_1_active_start = 10`, `attack_1_total_frames = 34`)
- **Cuando** `CombatAnimationPhaseCore` evalúa la posición del clip en el último frame de `LEAD_IN`, el punto medio de `ATTACK` y el final de `FOLLOW_THROUGH`
- **Entonces** devuelve exactamente el tramo del clip correspondiente a cada fase sin adelantar ni retrasar el impacto visual respecto a la hitbox.

## 4. Casos Borde y Manejo de Errores
- **Combo cancelado en `combo_cancel_frame`:** al cancelar `FOLLOW_THROUGH` de `ATTACK_1` hacia `ATTACK_2`, la transición parte limpia porque ambos clips están centrados en guardia/coordinación frontal y el adaptador aplica una interpolación breve (`<= 0.05s`) sin cortar el ataque nuevo.
- **Dash cancelando recuperación:** al pulsar Dash tras `active_end`, cambia inmediatamente a `Durazno_Dash` sin mantener poses residuales de ataque.
- **Presets sin `durazno_combo_v2.glb` (`Kenney`, `Annia`, fallback):** si el clip no usa los marcadores v2 o es procedural, `CombatAnimationPhaseCore` usa progresión lineal estándar `clampf(t / dur, 0, 1)` sin regresiones.

## 5. Fuera de Alcance (Out of Scope)
- Rediseño o retopología de la malla de Durazno (hombros/rodillas/falda).
- Nuevas armas o cambios en el catálogo `ClavatEquipmentCatalog`.
- Reemplazo de animaciones de locomoción (`Idle`, `Walk`, `Run`, `Jump`).
