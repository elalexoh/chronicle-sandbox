# Auditoría de Concepto y Brechas: Vertical Slice (PoC)

- **Spec Asociada**: [spec.md](file:///e:/www/Deeply/clone-ffcc/specs/112-vertical-slice-concept-audit/spec.md)
- **Fecha**: 2026-11-21
- **Línea Base Verificada (`.\test.cmd`)**: `458` ejecutados | `458` exitosos | `0` fallidos.

---

## 1. Visión Validada del PoC (Vertical Slice)
El Proof of Concept (PoC) jugable consiste en un ciclo completo **Aldea → Mazmorra → Jefe Final (Wyvern)** con:
- **Party Dual en tiempo real**: **Durazno** y **El Cruzado**, alternando el control del líder en vivo mientras el segundo queda operado por **Aliado IA**.
- **Progresión RPG**: Ganancia de **XP** (por derrotar enemigos y completar misiones), subida de niveles y **Árbol de Habilidades** (inicialmente pasivas/estadísticas, extensible a modificaciones de mecánicas).
- **Misiones y Diario**: **1 misión principal lineal** + **misiones secundarias** con seguimiento en Diario.
- **Diálogo Completo**: NPCs con elecciones del jugador e integración directa con **Tienda/Forja** y **Misiones**.

---

## 2. Matriz de Auditoría por Categoría

### 2.1 Sistema de Combate
| Subsistema | Estado Actual | Base Existente (`core/` y `adapters/`) | Brecha / Qué Falta para el PoC |
| :--- | :--- | :--- | :--- |
| **Locomoción 60 Hz y Salto Métrico** | **Implementado** | `PlayerLocomotionCore`, `GodotPlayerController` | Sin brechas funcionales. |
| **Combate Cuerpo a Cuerpo (CAC)** | **Implementado** | `MeleeCombatCore`, `CombatResolverCore`, `GodotCharacterVisualAdapter` | Conectar evento de enemigo derrotado hacia otorgamiento de XP y progreso de misiones. |
| **Magia, Target Ring y Spell Stacking** | **Implementado** | `MagicCasterCore`, `MagicSpellConfig`, `GodotMagicVisualAdapter` | Habilitar disparo/apilamiento cooperativo cuando el Aliado IA canalice junto al jugador. |
| **Jefe Final: Wyvern** | **Implementado** | `WyvernBossCore`, `GodotWyvernBoss`, `GodotBossHealthBar` | Conectar su derrota al cierre de la misión principal del PoC y recompensa de XP. *(Reemplaza al Golem Gigante en el PoC)*. |
| **Enemigos / Bestiario de Mazmorra** | **Parcial** | `EnemyAICore`, `CombatTargetCore`, `GodotCombatArenaAdapter` | Faltan los 2–3 arquetipos completos de mazmorra (ej. Goblin Melee, Goblin Mago, Esqueleto con Escudo) con tabla de XP y drops. |
| **Aliados IA y Cambio de Líder (Party Dual)** | **Pendiente** | No existe en `src/core/` ni `src/adapters/` | Crear `PartyControllerCore` + `AllyAICore`, definir el perfil/modelo de **El Cruzado**, habilitar cambio de líder en vivo y comportamiento IA (seguir, atacar, apilar magia). |

### 2.2 Sistema de Inventario y Economía
| Subsistema | Estado Actual | Base Existente (`core/` y `adapters/`) | Brecha / Qué Falta para el PoC |
| :--- | :--- | :--- | :--- |
| **Inventario, Drops y Magicite** | **Implementado** | `InventoryCore`, `LootSystemCore`, `GodotCombatArenaAdapter` | Verificar persistencia de inventario compartido entre escenas (Aldea ↔ Mazmorra). |
| **Equipo Visual 3D** | **Implementado** | `ClavatEquipmentCatalog`, `GodotCharacterVisualAdapter` | Soportar equipamiento independiente para **Durazno** y **El Cruzado**. |
| **Tienda de Consumibles y Forja** | **Pendiente** | No existe en `src/core/` ni `src/adapters/` | Crear `ShopCore` / `BlacksmithCore` + UI conectada a `InventoryCore` (Guiles/Materiales) y lanzable desde el Diálogo de NPCs. |

### 2.3 Sistema de Progresión
| Subsistema | Estado Actual | Base Existente (`core/` y `adapters/`) | Brecha / Qué Falta para el PoC |
| :--- | :--- | :--- | :--- |
| **Estadísticas Base** | **Parcial** | `ClavatStatsCore`, `PlayerSessionCore` | Hoy modela un único personaje Clavat; requiere instanciarse por personaje (**Durazno** y **El Cruzado**). |
| **XP y Subida de Niveles** | **Nuevo / Pendiente** | No existe | Crear `ProgressionCore` (tabla de XP, subida de nivel, curva de stats base) alimentado por combate y misiones. |
| **Árbol de Habilidades** | **Nuevo / Pendiente** | No existe | Crear `SkillTreeCore` (nodos de pasivas/estadísticas + flags extensibles para futuras modificaciones de mecánicas) y su pestaña/UI en menú. |

### 2.4 Sistema de Misiones
| Subsistema | Estado Actual | Base Existente (`core/` y `adapters/`) | Brecha / Qué Falta para el PoC |
| :--- | :--- | :--- | :--- |
| **Retos Locales de Sala** | **Parcial** | `StageChallengeEvaluatorCore`, `TutorialStageDirectorCore` | Solo cubre objetivos puntuales por habitación del tutorial. |
| **Misiones (Principal + Secundarias) y Diario** | **Nuevo / Pendiente** | No existe | Crear `QuestJournalCore` (estados: disponible, activa, lista para entregar, completada; objetivos de matar/recolectar/hablar/llegar; recompensas XP/Guiles/Ítems) + HUD de seguimiento y vista de Diario. |

### 2.5 Sistema de Diálogo e Interacción
| Subsistema | Estado Actual | Base Existente (`core/` y `adapters/`) | Brecha / Qué Falta para el PoC |
| :--- | :--- | :--- | :--- |
| **NPC Interactuable Base** | **Parcial** | `GodotNpcInteractable` | Solo muestra prompt `[E / A] Hablar` y texto fijo simple. |
| **Diálogo Completo (Elecciones + Hooks)** | **Nuevo / Pendiente** | No existe | Crear `DialogueCore` (nodos de texto, ramificación por elecciones, condiciones por estado de misión y acciones para abrir Tienda/Forja o aceptar/entregar Misiones) + UI modal de diálogo. |

### 2.6 Exploración, Puzzles, Mundo y UI
| Subsistema | Estado Actual | Base Existente (`core/` y `adapters/`) | Brecha / Qué Falta para el PoC |
| :--- | :--- | :--- | :--- |
| **Lift & Carry y Puzzles de Mazmorra** | **Parcial** | `LiftAndCarryCore`, `CarryableEntityCore`, `DungeonPuzzleCore`, `WeightSwitchMarker` | Ya existen interruptores de peso y carga/lanzamiento; **falta** la mecánica de **empujar/mover cajas** en el suelo hacia sensores de peso, e integrar todo en la Mazmorra final del PoC. |
| **Cámara, Menús, Minimapa e Input** | **Implementado** | `FollowCameraCore`, `ContextualCameraCore`, `StartMenuCore`, `MinimapCore`, `InputDeviceCore` | Añadir acceso en el menú al **Diario de Misiones** y al **Árbol de Habilidades**; mostrar HUD de estado del compañero IA. |
| **Aldea / Hub Tranquilo** | **Parcial** | `hub_level.tscn`, `hub_town_prototype.tscn`, `house_a.glb` | Construir la Aldea del PoC con NPCs interactuables (misiones, tienda, forja) y transición a la Mazmorra. |
| **Mazmorra del PoC (Ruinas/Cristal)** | **Parcial** | `StageMapRoot`, `GodotStageMapReader`, `tutorial_level` (5 stages), `forest_level` | Diseñar la secuencia de salas conectadas con puzzles, bestiario y arena final del **Wyvern**. |
| **Audio (SFX y BGM)** | **Pendiente** | `docs/roadmap/hito_06_audio_sfx_bgm.md` | Integrar efectos de sonido básicos y música para validar el PoC completo. |

---

## 3. Conflictos de Diseño y Decisiones a Resolver

1. **C-01 — Mapeo de Controles (`[L]` / `[R]` vs Cambio de Líder)**:
   - Actualmente `[L]` ejecuta *Ring Lock* y `[R]` cicla *Magicite*, mientras que el D-Pad controla atajos de cámara.
   - Al introducir el cambio de líder entre **Durazno** y **El Cruzado**, se debe definir en la spec de Party un botón libre y sin colisiones (ej. `Select/Back` o reasignar D-Pad Izquierda/Derecha para cambio de personaje y dejar atajos de cámara en un modificador o menú).
2. **C-02 — Identidad y Datos de "El Cruzado"**:
   - Actualmente `PlayerSessionCore` maneja presets (`durazno`, `cubito`, `annia`, `orc`) y `ClavatStatsCore` asume un solo jugador. Se debe definir el modelo/preset oficial de **El Cruzado** y refactorizar el estado de sesión para mantener 2 fichas independientes (HP, XP, Nivel, Equipo, Árbol de Habilidades).
3. **C-03 — Desalineación en `docs/roadmap/`**:
   - Los archivos `hito_04_jefe_gigante.md` y `hito_05_party_system.md` reflejan el plan anterior (Golem Gigante y Clavat + Vivi). Tras esta auditoría, los hitos de GitHub pueden actualizarse cuando se aprueben las nuevas specs.

---

## 4. Ruta Crítica Priorizada (Orden de Construcción del PoC)

### Prioridad P0 — Cimientos Multi-Personaje y Progresión Base
1. **Refactor Multi-Personaje + XP y Niveles + Árbol de Habilidades Base**:
   - Desacoplar `ClavatStatsCore` por personaje (**Durazno** y **El Cruzado**) e incorporar `ProgressionCore` (XP por combate/misiones, niveles y nodos pasivos extensibles).
2. **Sistema de Party Dual (`Durazno` + `El Cruzado`) y Aliado IA**:
   - `PartyControllerCore` (cambio de líder en tiempo real, resolución de `C-01`) + `AllyAICore` (seguimiento, combate melee y cooperación en *Spell Stacking*).

### Prioridad P1 — Loop de Aldea (Diálogo, Misiones y Economía)
3. **Sistema de Diálogo Completo (`DialogueCore`)**:
   - Conversaciones con elecciones, condiciones y acciones integradas.
4. **Sistema de Misiones y Diario (`QuestJournalCore`)**:
   - Soporte para 1 misión principal lineal + misiones secundarias, integrado con Diálogo, bajas de enemigos y XP.
5. **Tienda y Forja (`ShopCore` / `BlacksmithCore`)**:
   - Compra de consumibles y mejora/forja de equipo usando Guiles y Materiales desde el Diálogo.

### Prioridad P2 — Contenido Jugable del PoC (Aldea → Mazmorra → Wyvern)
6. **Puzzles de Empujar/Mover Cajas**:
   - Mecánica de desplazamiento de cajas sobre el suelo para activar `WeightSwitchMarker` / `DungeonPuzzleCore`.
7. **Bestiario de Mazmorra**:
   - 2–3 arquetipos sobre `EnemyAICore` otorgando loot y XP.
8. **Ensamblado del Flujo Completo del PoC**:
   - **Aldea** (NPCs con misiones, tienda y forja) → **Mazmorra** (puzzles de cajas/llaves + combate) → **Jefe Wyvern** (cierre de la misión principal).

### Prioridad P3 — Pulido de Experiencia
9. **Audio mínimo (SFX/BGM)** y **VFX Flipbooks** (`30-retro-vfx-impacts-and-magic`).
