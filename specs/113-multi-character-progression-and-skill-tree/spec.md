# Especificación: Stats Multi-Personaje, XP/Niveles y Árbol de Habilidades

- **ID**: `113-multi-character-progression-and-skill-tree`
- **Estado**: Aprobado
- **Fecha**: 2026-11-21

## 1. Objetivo y Resumen
Desacoplar el sistema de estadísticas para soportar los **2 personajes del PoC (`Durazno` y `El Cruzado`)** con fichas independientes, incorporar la **ganancia de XP y subida de niveles** (por derrotar enemigos y completar misiones) y añadir un **Árbol de Habilidades** por personaje (3 ramas de pasivas/estadísticas extensibles a modificaciones mecánicas) accesible desde una nueva pestaña en el Menú `START`.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Personajes del PoC y Modelo Provisional)**:
  - El grupo del PoC consta de `durazno` (**Durazno**, rol equilibrado/mágico) y `cruzado` (**El Cruzado**, rol tanque/físico con mayor HP y defensa física inicial).
  - Provisionalmente, **El Cruzado** utiliza el mismo modelo 3D de **Durazno** con un tinte/color distintivo aplicado en el adaptador visual hasta contar con su modelo propio.
- **RN-02 (Fichas Independientes por Personaje)**:
  - Cada personaje mantiene su propio estado: HP actual/máxima, ataque, defensa, poder mágico, nivel, XP acumulada, Puntos de Habilidad (`SP`) disponibles, nodos desbloqueados del árbol y equipamiento.
  - Los módulos existentes (`ClavatStatsCore`, `PlayerSessionCore`) deben mantener compatibilidad con los tests previos o exponer una fachada limpia para el personaje activo.
- **RN-03 (XP Compartida y Subida de Nivel)**:
  - Al derrotar un enemigo (`xp_reward > 0`, otorgado una sola vez por muerte) o completar una misión, **ambos personajes del grupo reciben el 100% de la XP**.
  - Nivel inicial: `1`. Nivel máximo del PoC: `10`.
  - Cada subida de nivel aumenta los atributos base según el rol del personaje y otorga **`1` Punto de Habilidad (`SP`)**. Si la XP supera el umbral de varios niveles seguidos, procesa todas las subidas correspondientes.
- **RN-04 (Árbol de Habilidades por Personaje)**:
  - Cada personaje posee un árbol independiente dividido en **3 ramas**: `Combate`, `Supervivencia` y `Magia`.
  - Cada nodo define: `id`, `branch`, `title`, `description`, `cost_sp` (default `1`), `prerequisite_ids`, `stat_modifiers` (bonos planos o porcentuales) y `mechanic_flags` (etiquetas extensibles para futuras modificaciones de mecánicas).
  - Un nodo solo puede desbloquearse si todos sus `prerequisite_ids` están desbloqueados, `SP >= cost_sp` y el nodo no fue desbloqueado previamente.
- **RN-05 (Recálculo Determinista de Estadísticas)**:
  - Las estadísticas efectivas de un personaje en cualquier momento son: `Base(Rol, Nivel) + Equipo + Bonos(Árbol de Habilidades)`.
- **RN-06 (UI en Menú `START`)**:
  - Se añade la pestaña **`[Habilidades]`** al `StartMenuCore` y su vista asociada, permitiendo alternar entre `Durazno` y `El Cruzado`, inspeccionar las 3 ramas, ver `SP` disponibles y desbloquear nodos con Mando, Teclado y Ratón.
  - La pestaña **`[Estado]`** muestra también `Nivel`, `XP actual / siguiente`, `SP` y el personaje consultado.

## 3. Escenarios y Criterios de Aceptación (BDD)

### Escenario 1: Stats Diferenciados y Tinte Provisional de El Cruzado
- **Dado** un grupo inicializado con `Durazno` y `El Cruzado` en Nivel 1
- **Cuando** se consultan sus atributos iniciales y se renderiza `El Cruzado`
- **Entonces** `El Cruzado` tiene mayor HP máxima y defensa física base que `Durazno`, y su adaptador visual usa el modelo de `Durazno` con un tinte de color distinto.

### Escenario 2: Ganancia de XP Compartida y Subida Múltiple de Nivel
- **Dado** `Durazno` y `El Cruzado` en Nivel 1 con `0 XP` y `0 SP`
- **Cuando** el grupo derrota un enemigo o entrega una misión que otorga suficiente XP para alcanzar Nivel 3
- **Entonces** ambos personajes suben a Nivel 3, reciben `2 SP` cada uno y sus estadísticas base aumentan según su rol.

### Escenario 3: Desbloqueo en Árbol de Habilidades y Validación de Prerequisitos
- **Dado** `Durazno` con `1 SP` disponible y el nodo raíz de `Combate` sin desbloquear
- **Cuando** intenta desbloquear el nodo Tier 2 de `Combate` directamente
- **Entonces** el sistema rechaza la operación; al desbloquear primero el nodo raíz (`Tier 1`), el `SP` baja a `0` y el bono del nodo se suma de inmediato a las estadísticas efectivas de `Durazno` sin afectar a `El Cruzado`.

### Escenario 4: Navegación de Pestaña `[Habilidades]` en Menú `START`
- **Dado** el Menú `START` abierto en partida
- **Cuando** el jugador navega a la pestaña `[Habilidades]` y confirma un nodo desbloqueable
- **Entonces** el menú refleja el nodo adquirido, actualiza el contador de `SP` y las estadísticas en `[Estado]`.

## 4. Casos Borde y Manejo de Errores
- **XP negativa o `0`**: Ignorar sin alterar estado.
- **XP en Nivel Máximo (`10`)**: No exceder Nivel `10` ni otorgar `SP` adicionales.
- **Muerte múltiple / Respawn de enemigo**: Un mismo enemigo derrotado no debe otorgar XP dos veces antes de su respawn completo.
- **Falta de `SP` o nodo ya desbloqueado**: Retornar resultado explícito de error/rechazo sin consumir `SP`.

## 5. Fuera de Alcance (Out of Scope)
- Cambio de líder en tiempo real e IA de compañero en escena (se implementan en la siguiente spec P0: `Party Dual y Aliado IA`).
- Efectos activos de `mechanic_flags` sobre combos o hechizos (solo se deja preparada la estructura de datos en `SkillTreeCore`).
- Sistema de misiones completo (solo se expone el método limpio `grant_party_xp(amount)` para que `QuestJournalCore` y combate lo consuman).
