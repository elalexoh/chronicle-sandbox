# Especificación: Orquestador Universal de Magia y VFX Prototipo Configurable

- **ID**: `101-universal-magic-system-orchestrator`
- **Estado**: Aprobado
- **Fecha**: 2026-11-21

## 1. Objetivo y Resumen
Modularizar el sistema de magia (*Target Ring*, canalización con `[Y]`, *Spell Stacking*, detonación y VFX) en un orquestador universal agnóstico a la escena (`GodotMagicSystemOrchestrator`) para que funcione con paridad 1:1 en todos los mapas habilitados (`forest_level`, `tutorial_level`, `hub_town_prototype`, `animation_showroom_level`), deshabilitado por defecto en el Hub inicial (`hub_level`), y añadiendo un **estilo de explosión prototipo configurable** (anillo/aura circular blanca animada en el piso siguiendo el patrón de carga de espada) sin perder el efecto volumétrico original.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Habilitación Configurable por Escena)**: El orquestador expone `magic_enabled: bool` (habilitado en `forest_level`, `tutorial_level`, `hub_town_prototype` y `animation_showroom_level`; deshabilitado en `hub_level` al igual que el combate). Cuando `magic_enabled == false`, no responde a `[Y]` ni muestra anillos ni detonaciones.
- **RN-02 (Ciclo Universal de Magia y Cámara)**: El orquestador encapsula la creación y sincronización de `MagicCasterCore` + `GodotMagicVisualAdapter`, conecta `set_camera(_camera)`, `set_visibility_mode(PlayerSessionCore.get_glyph_visibility_mode())`, ejecuta el `tick` a 60 Hz y `sync_visuals(delta)`, y conecta opcionalmente con `CombatArenaAdapter` si el mapa tiene enemigos/objetivos.
- **RN-03 (Estilo de Explosión Configurable)**: `GodotMagicVisualAdapter` (y el orquestador vía `@export`) soporta dos estilos configurables (`MagicExplosionStyle`):
  - `PROTOTYPE_WHITE_AURA`: Anillo/aura circular blanca animada en el piso que se expande y desvanece siguiendo el estilo minimalista de la carga de espada.
  - `VOLUMETRIC_BURST`: El efecto volumétrico original (`VolumetricSpellBurst`), conservado íntegro y seleccionable desde el Inspector o configuración.
- **RN-04 (Hook Opcional de Pasto en Bosque)**: `get_magic_rings_shader_data()` se expone desde el orquestador para que `forest_level` continúe alimentando su shader de pasto sin acoplar ni requerir pasto en los demás mapas.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Magia funcional en Tutorial, Hub Town Prototype y Showroom
- **Dado** un jugador en `tutorial_level`, `hub_town_prototype` o `animation_showroom_level`
- **Cuando** mantiene `[Y]` y lo suelta
- **Entonces** aparece el círculo mágico (*Target Ring*) en el suelo y al soltar se detona el efecto de explosión configurado, funcionando sin depender de lógica ad-hoc en el script del nivel.

### Escenario 2: Magia deshabilitada en Hub inicial
- **Dado** un jugador en `hub_level` (`magic_enabled = false`)
- **Cuando** presiona o mantiene `[Y]`
- **Entonces** no se proyecta ningún círculo mágico ni se detona explosión.

### Escenario 3: Cambio entre estilo Prototipo Blanco y Volumétrico Original
- **Dado** un `GodotMagicVisualAdapter` configurado con `PROTOTYPE_WHITE_AURA` o `VOLUMETRIC_BURST`
- **Cuando** se detona un hechizo
- **Entonces** se instancia únicamente el VFX correspondiente al estilo seleccionado (anillo/aura circular blanca animada en el piso o burst volumétrico original).

## 4. Casos Borde y Manejo de Errores
- Si el mapa no tiene `CombatArenaAdapter` (`hub_town_prototype`, `animation_showroom_level`), la detonación ejecuta solo la parte visual/cámara sin errores por referencias nulas.
- Si `_camera` es nulo (ej. tests headless), `sync_visuals(delta)` y los anillos funcionan sin fallar.

## 5. Fuera de Alcance (Out of Scope)
- Modificar las fórmulas de daño o *Spell Stacking* de `MagicCasterCore`.
- Añadir pasto interactivo a mapas distintos de `forest_level`.
