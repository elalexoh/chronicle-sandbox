# Tareas: Cadencia de Combate Estilo Zelda / FFCC y Arma PSX Executioner

- **Spec**: `specs/46-combat-cadence-and-psx-weapon/spec.md`
- **Plan**: `specs/46-combat-cadence-and-psx-weapon/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Calibración de Cadencia de Combate (Zelda / FFCC)
- [x] **T01**: Actualizar `MeleeCombatConfig` con los nuevos tiempos y ventanas de combo a 60 Hz (Golpe 1: 26f, Golpe 2: 28f, Golpe 3: 38f, Giro: 36f).
- [x] **T02**: Sincronizar las duraciones de latigazo y alphas en `GodotCharacterVisualAdapter` con las nuevas duraciones exactas.
- [x] **T03**: Ajustar las aserciones dependientes de frames en `game/tests/unit/test_melee_combat.gd` a la nueva cadencia.

## Fase 2: Integración de Arma PSX Executioner y Retiro del Escudo
- [x] **T04**: Cargar e instanciar el modelo `1C.WEP.gltf` en `_sword_pivot` de `GodotCharacterVisualAdapter`, calibrando su escala y orientación ergonómica.
- [x] **T05**: Preservar la textura pixel art original de PSX con `filter_nearest` y ocultar/retirar el escudo en `LeftHandSocket`.

## Fase 3: Pruebas y Verificación
- [x] **T06**: Crear la batería de pruebas unitarias en `game/tests/unit/test_combat_cadence_and_psx_weapon.gd`.
- [x] **T07**: Ejecutar `.\test.cmd` garantizando que toda la suite de pruebas pase con 0 fallos.
- [x] **T08**: Actualizar la base de conocimiento y la Matriz Canónica en `docs/contexto_proyecto.md`.
