# Especificación: Estandarización de Personajes Jugables y Paridad de Combate

- **ID**: `71-playable-character-standardization-and-combat-parity`
- **Estado**: Completado
- **Fecha**: 2026-11-15

## 1. Objetivo y Resumen
1. Actualizar el catálogo de personajes jugables en `PlayerSessionCore` para retirar los modelos obsoletos:
   - Retirar: **Caballero Clavat** (`kaykit_knight.glb`) y **Guerrero Esqueleto** (`kaykit_skeleton_warrior.glb`).
   - Mantener accesibles los 4 modelos válidos: **Durazno** (`Durazno_Walking.fbx`), **Kenney Cubito** (`kenney_character.glb`), **Annia** (`Annia.fbx`) y **Orco Guerrero** (`kenney_orc.glb`).
2. Estandarizar las 5 acciones y animaciones básicas en el 100% de los personajes jugables:
   - **Idle**: animación de reposo / respiración.
   - **Caminar**: caminata / carrera con velocidad adaptativa.
   - **Saltar**: despegue y caída aérea sin congelamientos ni posturas estáticas.
   - **Combo de 3 Golpes**: Ataque 1 (corte horizontal), Ataque 2 (revés diagonal) y Ataque 3 (tajo descendente vertical). Si el modelo carece de clip nativo o combo completo, ejecutar el movimiento procedural de espada con estela visual (`_slash_arc_mesh`), chispas y curvas whip que ya funciona en Cubito.
   - **Golpe con Salto (Jump Attack)**: anticipación en hangtime aéreo + picada descendente con espada hacia abajo, estela sagital e impacto plano con shockwave en el suelo.
3. Estandarizar la instanciación del jugador en el mapa **Tutorial** (`tutorial_level.tscn`) mediante el prefab universal `PlayerCharacter` en modo `@tool`, garantizando que todos los mapas (`hub_level.tscn`, `forest_level.tscn`, `tutorial_level.tscn`, `hub_town_prototype.tscn`) utilicen exactamente la misma arquitectura y paridad funcional.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Catálogo Estandarizado)**: `PlayerSessionCore.MODEL_CATALOG` debe contener exactamente 4 entradas ordenadas:
  1. `durazno` (Durazno - `res://assets/models/characters/durazno/Durazno_Walking.fbx`)
  2. `cubito` (Kenney Cubito - `res://assets/models/characters/kenney_character.glb`)
  3. `annia` (Annia - `res://assets/models/characters/deeply/Annia.fbx`)
  4. `orc` (Orco Guerrero - `res://assets/models/characters/kenney_orc.glb`)
  Cualquier solicitud de modelo antiguo (`clavat_knight` o `skeleton`) debe redirigir a `durazno` por defecto.
- **RN-02 (Paridad de Animación Universal)**:
  - Todo modelo en `GodotCharacterVisualAdapter` debe resolver clips válidos para `STATE_IDLE`, `STATE_WALK`, `STATE_RUN` y `STATE_JUMP_FALL`.
  - Para `Annia`: cargar e inyectar `res://assets/models/characters/deeply/Jumping.fbx` como animación de salto.
  - Para `Durazno`: asegurar que el despegue aéreo reproduzca `Durazno_Jump` coordinado con la curva de física vertical.
  - Para `Cubito` y `Orco`: resolver sus animaciones nativas de idle, walk y jump presentes en sus archivos GLB.
- **RN-03 (Combate Melee Híbrido y Fallback Procedural de Cubito)**:
  - En los estados de ataque (`ATTACK_1`, `ATTACK_2`, `ATTACK_3`, `JUMP_ATTACK`), si el modelo no tiene clip nativo o si su clip no provee el combo de 3 golpes independiente, se aplica la cinemática procedural del brazo/espada (`_sword_pivot`, `_right_arm_node`, `_character_root`) con estelas `_slash_arc_mesh`, partículas de chispas y reacción de viento en hierba.
  - El rig de Annia y Durazno (Mixamo FBX con Skeleton3D) debe contar con soporte cinemático en el socket de la mano y rotación del torso para que el golpe de espada sea plenamente visible y dinámico durante el combo, idéntico al comportamiento en Cubito.
- **RN-04 (Editor-First en Escena Tutorial)**:
  - `res://levels/tutorial/tutorial_level.tscn` debe incluir la instancia declarativa `PlayerCharacter` (`res://src/scenes/player/player_character.tscn`) con `@export var player_node: GodotPlayerController` en `tutorial_level.gd`.
  - Se erradica la instanciación a ciegas por código en `GodotArenaBuilderAdapter` cuando el nodo ya existe en el árbol de escena.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Navegación y selección en el Pedestal del HUB
- **Dado** que el jugador se encuentra en el HUB Central
- **Cuando** interactúa repetidamente con el Pedestal de Selección de Avatar
- **Entonces** cicla exclusivamente entre Durazno, Kenney Cubito, Annia y Orco Guerrero
- **Y** en ningún momento aparecen Caballero Clavat ni Guerrero Esqueleto.

### Escenario 2: Paridad de Salto en todos los personajes
- **Dado** cualquier personaje seleccionado (Durazno, Cubito, Annia u Orco)
- **Cuando** el jugador presiona el botón de salto `[B]` / `[Espacio]` en cualquier mapa (Tutorial, Bosque, Hub, HubTownPrototype)
- **Entonces** el personaje se despega del suelo con velocidad vertical determinista
- **Y** se reproduce visualmente su animación de salto correspondiente sin quedar congelado en reposo o caminata.

### Escenario 3: Ejecución del Combo de 3 Golpes en todos los personajes
- **Dado** cualquier personaje en el suelo
- **Cuando** presiona secuencialmente el botón de ataque `[A]` / `[J]` tres veces
- **Entonces** se ejecutan en orden: Ataque 1 (corte horizontal), Ataque 2 (revés diagonal) y Ataque 3 (tajo sagital hacia abajo)
- **Y** la espada oscila con su estela visual brillante y números de daño al impactar objetivos.

### Escenario 4: Golpe con Salto (Jump Attack)
- **Dado** cualquier personaje en el aire
- **Cuando** presiona `[A]` durante el salto
- **Entonces** se activa el hangtime de anticipación y desciende en picada con la espada orientada hacia abajo
- **Y** al tocar tierra genera el impacto plano, ráfaga de viento y shockwave visual.

## 4. Casos Borde y Manejo de Errores
- Si un guardado previo o sesión en memoria contenía `kaykit_knight` o `kaykit_skeleton_warrior`, `PlayerSessionCore.get_active_model_path()` resuelve de forma segura a `DEFAULT_MODEL_PATH` (`Durazno_Walking.fbx`).
- Si un archivo FBX externo de animación tarda en cargar o no se encuentra, el adaptador activa el fallback procedural sin arrojar errores nulos ni detener la simulación de físicas.

## 5. Fuera de Alcance (Out of Scope)
- Modificación de las mallas 3D o esqueletos en Blender.
- Nuevos tipos de armas (bastones, dagas, arcos); se conserva la espada PSX Executioner y espada procedural.
