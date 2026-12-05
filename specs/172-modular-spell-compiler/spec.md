# Especificación: Sistema Modular de Compilación y Lanzamiento de Hechizos (Estilo Noita × FFCC)

- **ID**: `100-modular-spell-compiler`
- **Estado**: Aprobado
- **Fecha**: 2026-12-02

## 1. Objetivo y Resumen
Implementar el MVP de un sistema modular de creación y lanzamiento de hechizos inspirado en la programación de varitas de *Noita*, adaptado al combate Action-RPG 3D con anillo de casteo en el suelo de *Final Fantasy Crystal Chronicles* (`MagicCasterCore` y `GodotCombatArenaAdapter`).

El núcleo lógico (`SpellCard`, `CastState`, `SpellCompiler`) vive completamente aislado en `game/src/core/magic/` sin dependencias del `SceneTree`, mientras que la ejecución espacial 3D (`SpellSpawner`, `SpellRing3D`, `GenericProjectile3D`) vive en `game/src/adapters/magic/` y se integra con `MagicCasterCore`, `GodotMagicSystemOrchestrator` y `GodotCombatArenaAdapter`, además de incluir una escena `TestArena.tscn` lista para probar combinaciones desde el Inspector.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Modelo de Datos `SpellCard`):** Toda carta mágica hereda de `SpellCard` (`Resource`) con `card_name: String`, `type: CardType` (`PROJECTILE`, `MODIFIER`, `MULTICAST`, `TRIGGER`), `mana_cost: float`, `cast_delay: float` y el método virtual `apply(state: CastState, deck: Array[SpellCard], index: int) -> int` que retorna el siguiente índice a evaluar en el mazo.
- **RN-02 (Estado Acumulativo `CastState`):** `CastState` (`RefCounted`) acumula propiedades del disparo actual: `damage`, `speed`, `lifetime`, `spread_angle`, `color`, `homing_strength`, `bounce_count`, `gravity_scale`, `total_mana_cost`, `total_cast_delay` y la cola `projectiles: Array[Dictionary]` (cada entrada incluye su configuración compilada y `on_hit_state: CastState` opcional). En este MVP `mana_cost` y `cast_delay` solo se acumulan y reportan en `CastState` sin bloquear el lanzamiento.
- **RN-03 (Evaluador Recursivo `SpellCompiler`):** Recorre un `Array[SpellCard]` de izquierda a derecha:
  - `MODIFIER`: muta el `CastState` actual y avanza al siguiente índice.
  - `PROJECTILE`: clona las propiedades acumuladas del `CastState` actual en una nueva entrada de `projectiles` (sin mutar proyectiles previos).
  - `MULTICAST`: evalúa las siguientes `N` cartas/bloques en paralelo heredando los modificadores previos (estilo *Noita*) y aplicando dispersión angular simétrica (`spread_angle`). Si faltan cartas al final del mazo, dispara únicamente las disponibles sin error ni *wrap-around*.
  - `TRIGGER`: encapsula al siguiente proyectil (portador) y compila recursivamente el siguiente bloque/acción dentro de su `on_hit_state: CastState` (soportando triggers anidados con límite de profundidad de seguridad).
- **RN-04 (6 Cartas Mínimas del MVP):**
  1. **Orbe Arcano** (`PROJECTILE`): rápido, daño base moderado, sin gravedad.
  2. **Esfera Pesada** (`PROJECTILE`): lento, alto daño, afectado por gravedad (`gravity_scale > 0`).
  3. **Elemento Fuego** (`MODIFIER`): tiñe el proyectil de rojo/naranja y aumenta el daño.
  4. **Rastreador (Homing)** (`MODIFIER`): asigna `homing_strength > 0` para girar suavemente en 3D completo hacia el nodo del grupo `"enemies"` más cercano.
  5. **Disparo Triple** (`MULTICAST`): evalúa las siguientes 3 cartas/bloques con dispersión angular.
  6. **Disparador al Impactar** (`TRIGGER`): asocia el siguiente proyectil con el siguiente bloque de cartas en `on_hit_state`.
- **RN-05 (Integración FFCC y Mecánica Espacial 3D):**
  - El personaje en escena proyecta `SpellRing3D` en el suelo al mantener el botón de casteo (`[Y]` / acción de casteo), permitiendo mover el anillo en el plano XZ.
  - Al soltar, `MagicCasterCore` (cuando tiene un mazo `Array[SpellCard]` equipado) compila la secuencia con `SpellCompiler` y dispara desde la posición del personaje hacia el centro del anillo en el suelo (manteniendo paridad con el sistema actual de *Magicite* cuando no hay mazo de cartas).
  - `GenericProjectile3D` (`Area3D` + `MeshInstance3D` con material dinámico) se mueve en 3D (manteniendo altura relativa al suelo salvo si tiene gravedad), rebota contra suelo/paredes si `bounce_count > 0`, aplica *Homing* 3D hacia el nodo más cercano en `"enemies"`, detecta colisiones con enemigos (`"enemies"` y `CombatTargetCore` vía `GodotCombatArenaAdapter`) o paredes, e invoca a `SpellSpawner` con `on_hit_state` en el punto de impacto.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Modificador heredado en Multicast
- **Dado** un mazo `[Elemento Fuego, Disparo Triple, Orbe Arcano, Orbe Arcano, Orbe Arcano]`.
- **Cuando** `SpellCompiler.compile(deck)` evalúa el mazo.
- **Entonces** `CastState.projectiles` contiene 3 entradas de Orbe Arcano, todas con daño incrementado, color fuego y ángulos distribuidos simétricamente.

### Escenario 2: Trigger al impactar con Payload y Anidamiento
- **Dado** un mazo `[Disparador al Impactar, Orbe Arcano, Elemento Fuego, Esfera Pesada]`.
- **Cuando** `SpellCompiler.compile(deck)` evalúa el mazo.
- **Entonces** `CastState.projectiles` contiene 1 Orbe Arcano cuyo `on_hit_state` no es nulo y contiene 1 Esfera Pesada con daño y color de fuego.

### Escenario 3: Disparo desde personaje hacia `SpellRing3D` e impacto en `TestArena.tscn`
- **Dado** un personaje con un mazo equipado y un enemigo `Area3D` en el grupo `"enemies"` dentro de `TestArena.tscn`.
- **Cuando** el jugador mantiene el botón de casteo, desplaza `SpellRing3D` hacia el enemigo y lo suelta.
- **Entonces** el proyectil sale desde el personaje hacia la posición del anillo, impacta al enemigo, registra el daño (y dispara `on_hit_state` si posee trigger).

## 4. Casos Borde y Manejo de Errores
- **Mazo vacío o cartas nulas:** `SpellCompiler.compile([])` retorna un `CastState` vacío válido sin errores.
- **Multicast sin suficientes cartas:** `Disparo Triple` con solo 1 carta restante genera 1 proyectil sin fallar.
- **Trigger huérfano (sin proyectil o sin payload siguiente):** si no hay proyectil portador se ignora limpiamente; si no hay payload siguiente, el proyectil se dispara con `on_hit_state = null`.
- **Recursión infinita de Triggers:** límite máximo de profundidad (`MAX_TRIGGER_DEPTH = 8`) para evitar desbordamiento de pila.
- **Proyectil sin enemigos en `"enemies"`:** con `Rastreador`, mantiene su trayectoria normal sin errores.

## 5. Fuera de Alcance (Out of Scope)
- Interfaz gráfica de inventario/arrastrar y soltar cartas (se configuran desde el Inspector de Godot).
- Bloqueo real de disparo por falta de maná o espera de `cast_delay` (solo se acumulan y reportan).
- Arte final, partículas complejas o sonidos definitivos.
