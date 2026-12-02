# Especificación: Piloto de Integración de Juicee (Game Feel 3D)

- **ID**: `131-juicee-game-feel-pilot`
- **Estado**: Borrador (Solo planificación — pendiente de aprobación para implementar)
- **Fecha**: 2026-12-01

## 1. Objetivo y Resumen
Evaluar e integrar de forma aislada el plugin **Kelpekk/Juicee** (MIT, Godot 4.3+) en una escena piloto/sandbox (`poc_sandbox` o sandbox dedicado de game feel) mediante un adaptador desacoplado con **`JuiceePlayer`**, con el fin de:
1. Validar compatibilidad técnica con Godot 4.7+, renderers actuales, shaders retro/painterly (`retro_nds.gdshader`, `painterly_character.gdshader`) y la suite headless (`.\test.cmd`).
2. Sentar la base arquitectónica para reemplazar progresivamente los tweens y efectos visuales/sonoros ad-hoc en `game/src/adapters/` por secuencias nombradas de `JuiceePlayer` editables desde el Inspector (*Live Tuning*), sin comprometer la arquitectura Clean Core (`game/src/core/`).

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Aislamiento estricto del Core)**: `game/src/core/` DEBE permanecer 100% libre de referencias a `Juicee`, `JuiceePlayer`, `JuiceeEffect` o cualquier clase de `addons/juicee/`. Toda comunicación ocurre mediante puertos existentes (`CombatFeedbackPort`, `CharacterVisualPort`, etc.) o un nuevo puerto dedicado de presentación en `src/core/ports/` si aplica.
- **RN-02 (Prohibición de lógica determinista en Juicee)**: Queda prohibido usar efectos de Juicee que alteren la simulación determinista a 60 Hz / `FX32` (`Hit Stop` vía `Engine.time_scale`, `Knockback`, `Impulse`, `Add Force 3D`, `Gravity Shift`, `Damage Number` con cálculo propio). El *hitstop* lógico, *knockback* y daño siguen gobernados exclusivamente por `MeleeCombatCore` / `CombatResolverCore`.
- **RN-03 (Flujo Editor-First con `JuiceePlayer`)**: Las secuencias de feedback del piloto se configuran como secuencias nombradas en un nodo `JuiceePlayer` dentro del adaptador de la escena piloto (ej. `melee_hit`, `jump_takeoff`, `jump_land`, `target_hit_flash`), exponiendo controles/toggles en el Inspector y permitiendo *Live Tuning* en tiempo de ejecución.
- **RN-04 (Reemplazo progresivo en Adaptadores)**: El piloto debe comparar y reemplazar en la escena de pruebas los tweens/efectos ad-hoc equivalentes (ej. squash & stretch de aterrizaje, hit-flash por shader/material, camera shake 3D) encapsulándolos tras una interfaz de adaptador intercambiable.
- **RN-05 (Cero regresiones en modo Headless)**: Habilitar `addons/juicee/` en `project.godot` NO debe introducir errores de parseo, fugas de memoria ni fallos en `.\test.cmd`.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Validación de entorno y tests headless con el plugin habilitado
- **Dado** que `addons/juicee/` está instalado y habilitado en `game/project.godot`
- **Cuando** se ejecuta `.\test.cmd` en modo headless
- **Entonces** toda la suite de pruebas existente pasa al 100% sin errores de carga ni fugas de memoria reportadas.

### Escenario 2: Disparo de secuencias `JuiceePlayer` desde eventos del Core en el piloto
- **Dado** un personaje y un objetivo de combate en el sandbox piloto conectado al adaptador de Juicee
- **Cuando** `MeleeCombatCore` / `CombatResolverCore` emiten eventos de golpe conectado (`hit_landed`) o aterrizaje (`landed`)
- **Entonces** el adaptador dispara `juicee_player.play("melee_hit")` o `juicee_player.play("jump_land")` ejecutando efectos 3D (ej. `Scale 3D` / `Squash Land`, `Shake 3D`, `Material 3D` / `Flash`) sin alterar la posición lógica `FX32` del `CharacterBody3D` ni `Engine.time_scale`.

### Escenario 3: Compatibilidad visual con shaders NDS y Painterly
- **Dado** un personaje con `retro_nds.gdshader` o `painterly_character.gdshader` en el piloto
- **Cuando** se reproduce una secuencia de `JuiceePlayer` con *flash* o deformación de escala 3D
- **Entonces** el material restaurado al finalizar el efecto conserva intactos sus parámetros originales de shader y filtrado `Nearest`.

### Escenario 4: Degradación segura si el nodo `JuiceePlayer` no está presente
- **Dado** un nivel o test unitario que usa el puerto de feedback sin nodo `JuiceePlayer` instanciado
- **Cuando** se emite un evento de feedback de combate o locomoción
- **Entonces** el sistema no lanza errores nulos (null-safe) y usa el doble de prueba o no-op correspondiente.

## 4. Casos Borde y Manejo de Errores
- **Nodo objetivo liberado a mitad de secuencia**: Si un enemigo/dummy es eliminado (`queue_free()`) mientras corre un efecto de Juicee, el adaptador debe apoyarse en el manejo seguro de Juicee y validar `is_instance_valid()` antes de invocar `play()`.
- **Superposición rápida de combos (Combo 1 -> 2 -> 3)**: Disparar `melee_hit` múltiples veces seguidas no debe acumular desplazamiento permanente en `Camera3D` ni deformación residual en la escala base del modelo 3D.
- **Shader custom incompatible con `Flash` estándar de Juicee**: Si el efecto `Flash` de Juicee asume `StandardMaterial3D` y no afecta a `ShaderMaterial`, documentar el hallazgo y usar `Shader Parameter` de Juicee apuntando al uniform de flash existente (ej. `hit_flash` / `flash_amount`).

## 5. Fuera de Alcance (Out of Scope)
- Integrar el panel/toggles de accesibilidad de Juicee (`accessibility_settings.tscn`) en el menú de configuración global (`114-ff-hierarchical-pause-menu` / `96-global-session-settings`). Se abordará en una spec posterior.
- Migrar `tutorial_level`, `forest_level`, `hub_level` o `wyvern_boss` en esta iteración (solo piloto aislado).
- Uso de `JuiceeGraph` con ramificaciones complejas (se prioriza `JuiceePlayer` en Inspector).
- Reemplazo de `SwordRibbonTrailMesh` o partículas custom de pasto/viento mientras no se demuestre paridad visual NDS en el piloto.
