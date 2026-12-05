# Plan Técnico: Sistema Modular de Compilación y Lanzamiento de Hechizos

- **Spec Asociada**: `specs/100-modular-spell-compiler/spec.md`
- **Fecha**: 2026-12-02

## 1. Arquitectura y Diseño de Solución
Se aplica la arquitectura **Hexagonal / Clean Core** del proyecto:
1. **Núcleo Puro (`game/src/core/magic/` — 100% `RefCounted` y `Resource`, cero `SceneTree`):**
   - `CastState`: Acumula propiedades de disparo (`damage`, `speed`, `lifetime`, `spread_angle`, `color`, `homing_strength`, `bounce_count`, `gravity_scale`, `total_mana_cost`, `total_cast_delay`, `projectiles`) y provee `duplicate_for_branch()` para heredar modificadores en `MULTICAST` y `build_projectile_entry()` para congelar los datos de cada proyectil.
   - `SpellCard` (`Resource`): Base abstracta con `CardType { PROJECTILE, MODIFIER, MULTICAST, TRIGGER }`, `card_name`, `mana_cost`, `cast_delay` y `apply(state: CastState, deck: Array[SpellCard], index: int) -> int`.
   - Subclases concretas reutilizables vía `@export` en `.tres`: `ProjectileSpellCard`, `ModifierSpellCard`, `MulticastSpellCard`, `TriggerSpellCard`.
   - `SpellCompiler`: Evaluador recursivo estático/instanciable que recorre el mazo de izquierda a derecha, resuelve bloques atómicos (modificadores + acción final) para `MULTICAST` y encapsula sub-árboles `on_hit_state` para `TRIGGER` con límite `MAX_TRIGGER_DEPTH = 8`.
   - **Integración con `MagicCasterCore` y `MagicFeedbackPort`:** `MagicCasterCore` añade `set_spell_deck(deck: Array[SpellCard])` / `get_spell_deck()`. Si el mazo no está vacío, al soltar `[Y]` compila con `SpellCompiler.compile(deck)` y notifica `MagicFeedbackPort.on_modular_spell_cast(cast_state, caster_pos, ring_pos, aim_direction)` sin alterar el flujo de *Magicite* cuando el mazo está vacío.

2. **Capa de Adaptadores 3D (`game/src/adapters/magic/`):**
   - `SpellSpawner` (`Node3D`): Recibe un `CastState`, una posición de origen y dirección de disparo; instancia `GenericProjectile3D` aplicando `spread_angle` simétrico en el plano XZ alrededor del eje Y. Conecta también impactos con `GodotCombatArenaAdapter` si está presente.
   - `SpellRing3D` (`Node3D` con `@tool`): Proyecta el anillo de casteo en el suelo (`MeshInstance3D` plano con material aditivo/emisivo configurable en el Inspector) controlado por la entrada del jugador mientras mantiene el botón de casteo, disparando desde la posición del personaje hacia el anillo al soltar.
   - `GenericProjectile3D` (`Area3D` + `MeshInstance3D` dinámico): Se mueve en 3D (con gravedad opcional si `gravity_scale > 0`, manteniendo altura mínima relativa al suelo o rebotando si `bounce_count > 0`), aplica *Homing* 3D suave hacia el nodo más cercano del grupo `"enemies"`, detecta colisiones contra enemigos/paredes y, al impactar, invoca a `SpellSpawner.spawn_cast_state(on_hit_state, impact_pos, impact_dir)` si tiene `on_hit_state`.
   - `GodotMagicSystemOrchestrator`: Integra `SpellSpawner` para responder a `on_modular_spell_cast` cuando `MagicCasterCore` tiene un mazo equipado.

3. **Escena de Prueba y Recursos (`game/src/scenes/magic/TestArena.tscn` y `game/assets/resources/magic_cards/`):**
   - 6 cartas `.tres` listas para arrastrar al Inspector (`orbe_arcano.tres`, `esfera_pesada.tres`, `elemento_fuego.tres`, `rastreador_homing.tres`, `disparo_triple.tres`, `disparador_impacto.tres`).
   - `TestArena.tscn` con suelo (`StaticBody3D` + `MeshInstance3D`), paredes de prueba, personaje controlador con `SpellRing3D` y `SpellSpawner`, y un enemigo estático `Area3D` en el grupo `"enemies"` con contador de impactos/daño visible.

## 2. Archivos a Crear / Modificar
| Archivo | Acción | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/magic/cast_state.gd` | Crear | Estado acumulativo y cola de proyectiles (`RefCounted`). |
| `game/src/core/magic/spell_card.gd` | Crear | Recurso base `SpellCard` con enum `CardType` y `apply()`. |
| `game/src/core/magic/projectile_spell_card.gd` | Crear | Subclase `PROJECTILE` configurable. |
| `game/src/core/magic/modifier_spell_card.gd` | Crear | Subclase `MODIFIER` (daño, velocidad, color, homing, rebote, gravedad). |
| `game/src/core/magic/multicast_spell_card.gd` | Crear | Subclase `MULTICAST` con bifurcación y dispersión angular. |
| `game/src/core/magic/trigger_spell_card.gd` | Crear | Subclase `TRIGGER` para `on_hit_state`. |
| `game/src/core/magic/spell_compiler.gd` | Crear | Evaluador recursivo puro de `Array[SpellCard] -> CastState`. |
| `game/src/core/magic/magic_feedback_port.gd` | Modificar | Añadir `on_modular_spell_cast()`. |
| `game/src/core/magic/magic_caster_core.gd` | Modificar | Soportar `spell_deck` opcional y compilar con `SpellCompiler`. |
| `game/src/adapters/magic/generic_projectile_3d.gd` | Crear | Proyectil 3D (`Area3D`) con gravedad, rebote, homing 3D y triggers. |
| `game/src/adapters/magic/spell_spawner.gd` | Crear | Instanciador 3D de `CastState` y puente a `GodotCombatArenaAdapter`. |
| `game/src/adapters/magic/spell_ring_3d.gd` | Crear | Anillo de casteo en el suelo (`@tool`) con movimiento XZ y disparo desde personaje. |
| `game/src/adapters/magic/godot_magic_system_orchestrator.gd` | Modificar | Conectar `SpellSpawner` al evento `on_modular_spell_cast`. |
| `game/src/adapters/godot_magic_visual_adapter.gd` | Modificar | Implementar `on_modular_spell_cast` reenviando señal al orquestador. |
| `game/assets/resources/magic_cards/*.tres` | Crear | 6 cartas MVP listas para el Inspector. |
| `game/src/scenes/magic/TestArena.tscn` (+ `.gd`) | Crear | Escena mínima 3D jugable con enemigo `Area3D` (`"enemies"`). |
| `game/tests/fakes/fake_magic_feedback.gd` | Modificar | Registrar llamadas de `on_modular_spell_cast`. |
| `game/tests/unit/test_spell_compiler.gd` | Crear | Tests unitarios de compilación, multicast, trigger, cartas y `MagicCasterCore`. |
| `docs/contexto_proyecto.md` | Modificar | Actualizar Matriz Canónica y estado de `100-modular-spell-compiler`. |

## 3. Contratos, Modelos e Interfaces
- `SpellCard.apply(state: CastState, deck: Array[SpellCard], index: int) -> int`
- `SpellCompiler.compile(deck: Array[SpellCard], initial_state: CastState = null, depth: int = 0) -> CastState`
- `SpellCompiler.compile_single_unit(deck: Array[SpellCard], start_index: int, base_state: CastState, depth: int) -> Dictionary` (`{ "next_index": int, "state": CastState }`)
- `MagicFeedbackPort.on_modular_spell_cast(cast_state: CastState, origin_pos: Vector3, target_pos: Vector3, aim_direction: Vector3) -> void`

## 4. Estrategia de Pruebas y Mocks (Obligatorio)
- **Mocks / Fakes requeridos:** `FakePlayerInput`, `FakeMagicFeedback` (extendido con registro de `modular_casts`), `FakeCombatFeedback`.
- **Casos de prueba unitarios (`test_spell_compiler.gd`):**
  - Compilación básica de proyectiles (`Orbe Arcano`, `Esfera Pesada`) y acumulación de `mana_cost` / `cast_delay`.
  - Aplicación de modificadores (`Elemento Fuego`, `Rastreador`) sin contaminar proyectiles ya emitidos.
  - `Disparo Triple` heredando modificadores previos, dispersión angular simétrica y manejo de mazo incompleto.
  - `Disparador al Impactar` generando `on_hit_state` (simple y anidado) y manejo de trigger huérfano / límite de profundidad.
  - Integración en `MagicCasterCore`: equipar `spell_deck`, mantener `[Y]`, mover anillo y soltar `[Y]` emitiendo `on_modular_spell_cast` desde jugador hacia el anillo; y verificar que sin `spell_deck` el flujo de *Magicite* sigue intacto.
- **Verificación en escena:** Ejecutar `.\test.cmd` (100% verde) e instanciar `TestArena.tscn` en headless/editor para comprobar carga sin errores.

## 5. Riesgos y Consideraciones Técnicas
- Evitar referencias circulares de `class_name` manteniendo dependencias unidireccionales (`CastState` <- `SpellCard` <- subclases <- `SpellCompiler`).
- Proteger cualquier lógica `@tool` en `SpellRing3D` con `if not Engine.is_editor_hint():` según las reglas del proyecto.
