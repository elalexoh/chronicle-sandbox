# Especificación: Postura Pacífica vs Stance de Combate Alerta y Visibilidad de Arma

- **ID**: `127-friendly-vs-combat-stance`
- **Estado**: Completado
- **Fecha**: 2026-11-29

## 1. Objetivo y Resumen
Diferenciar la presentación visual y el set de animaciones del personaje (**Durazno** y controlador universal) entre entornos amigables sin atacantes (`combat_enabled = false`) y entornos hostiles (`combat_enabled = true`), ocultando espada y escudo en entornos amigables con una postura relajada, y mostrando el arma con una *stance* de combate alerta (guardia + respiración + variación de locomoción) en entornos hostiles.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Estado de Entorno Amigable vs Hostil en Core)**:
  - `CharacterVisualCore` incorpora el flag `is_combat_stance: bool` (alimentado por `combat_enabled` del controlador) y resuelve/propaga el modo de postura al `CharacterVisualPort` (`apply_combat_stance_mode(enabled: bool)` o parámetro en `update_visuals`).
- **RN-02 (Visibilidad de Arma y Escudo en Entornos Amigables)**:
  - Cuando `combat_enabled == false` (entorno amigable), el adaptador visual oculta las armas y escudo en mano (`RightHandSocket`, `LeftHandSocket`, `_right_hand_bone_attachment`, `_left_hand_bone_attachment`, `_sword_pivot`, `_shield_mesh`), sin modificar los datos equipados en `ClavatStatsCore` ni en el menú `START -> Equipamiento`.
  - Cuando `combat_enabled == true` (entorno hostil), el arma y escudo equipados vuelven a mostrarse inmediatamente.
- **RN-03 (Stance de Combate Alerta en `IDLE` y Variación en `WALK`/`RUN`)**:
  - En entorno hostil (`combat_enabled == true`):
    - En `STATE_IDLE`, si no existe un clip FBX nativo `Durazno_Combat_Idle`, el adaptador aplica una postura procedural de guardia alerta sobre el esqueleto/rig (inclinación sutil de columna hacia adelante, brazo derecho con espada elevado en guardia, brazo izquierdo equilibrado y pulso de respiración alerta a `60 Hz` / `15 FPS`).
    - En `STATE_WALK` y `STATE_RUN`, se aplica un ajuste procedural de guardia en el brazo del arma (sosteniendo la espada lista en vez de balanceo relajado) y soporte opcional para clips FBX dedicados (`Durazno_Combat_Idle`, `Durazno_Combat_Walk`, `Durazno_Combat_Run`) si existen.
  - En entorno amigable (`combat_enabled == false`):
    - Se reproducen `Durazno_Idle` / `Durazno_Walking` limpios sin override de guardia en brazos ni columna.
- **RN-04 (Clasificación de Escenas y Control en Inspector)**:
  - `hub_level` y `hub_town_prototype` mantienen `combat_enabled = false` (entorno amigable).
  - `tutorial_level`, `forest_level` y `poc_sandbox` aseguran `combat_enabled = true` (entorno hostil).
  - `animation_showroom` permite alternar `combat_enabled` en el Inspector con actualización inmediata (Live Preview).
  - Los ángulos e intensidad de la *stance* de combate alerta se exponen con `@export_group("Combat Stance (Hostile)")` en el Inspector.

## 3. Escenarios y Criterios de Aceptación (BDD)
### Escenario 1: Entorno Amigable (Aldea / HUB)
- **Dado** que Durazno está en `hub_level` o `hub_town_prototype` (`combat_enabled = false`)
- **Cuando** se actualiza el adaptador visual
- **Entonces** la espada y el escudo en mano están ocultos (`visible == false`), `ClavatStatsCore` conserva el equipo equipado, y `STATE_IDLE` muestra la pose relajada sin override de guardia.

### Escenario 2: Entorno Hostil (Bosque / Tutorial / PoC)
- **Dado** que Durazno está en `forest_level`, `tutorial_level` o `poc_sandbox` (`combat_enabled = true`)
- **Cuando** está en `STATE_IDLE`
- **Entonces** la espada y el escudo están visibles y el rig aplica la *stance* de combate alerta (guardia de brazo derecho, columna inclinada y respiración alerta), distinta al `IDLE` amigable.

### Escenario 3: Cambio Dinámico en Runtime / Inspector
- **Dado** un `GodotPlayerController` activo
- **Cuando** se llama a `set_combat_enabled(false)` y luego `set_combat_enabled(true)`
- **Entonces** la visibilidad del arma y la postura de combate alternan inmediatamente sin reiniciar el nivel.

## 4. Casos Borde y Manejo de Errores
- **Cambio de arma equipada en entorno amigable**: Si el jugador cambia de espada en el menú `START -> Equipamiento` dentro de la aldea (`combat_enabled = false`), el modelo del arma se actualiza internamente pero permanece oculto en mano hasta entrar a un entorno hostil.
- **Ejecución Headless**: El cálculo de *stance* alerta y visibilidad no debe depender de nodos de escena activos para ejecutarse sin errores en `.\test.cmd`.

## 5. Fuera de Alcance (Out of Scope)
- Creación de nuevos archivos `.fbx` en Blender (solo se deja soporte opcional por nombre de clip para cuando existan).
- Cambio automático por distancia a enemigos individuales dentro de una misma escena.
