# Especificación: Auditoría y Alineación del Concepto Vertical Slice (PoC)

- **ID**: `112-vertical-slice-concept-audit`
- **Estado**: Aprobado
- **Fecha**: 2026-11-21

## 1. Objetivo y Resumen
Precisar y auditar los sistemas y mecánicas del concepto del juego (**Vertical Slice / Proof of Concept**) frente al estado real documentado en `docs/contexto_proyecto.md` y el roadmap de hitos (`docs/roadmap/`), para identificar qué está implementado, qué falta, qué cambia respecto al plan original y en qué orden de prioridad debe construirse antes de iniciar nuevas features.

## 2. Reglas de Negocio / Definición del PoC
- **RN-01 (Combate, Party Dual y Jefe Final)**:
  - El PoC se centra en **2 personajes jugables**: **Durazno** y **El Cruzado**.
  - El jugador puede cambiar de líder en tiempo real entre ambos; el personaje no controlado pasa automáticamente a modo **Aliado IA** (combate, seguimiento, cooperación y *Spell Stacking*).
  - El jefe final del PoC es el **Wyvern** (reemplazando al Golem Gigante como requisito de cierre del PoC).
- **RN-02 (Inventario y Economía)**:
  - Incluye equipamiento visual 3D, consumibles, *Magicite*, Guiles y materiales de forja, junto con tienda de consumibles y forja en la aldea.
- **RN-03 (Progresión: Niveles y Árbol de Habilidades)**:
  - Los personajes ganan **XP** al derrotar enemigos y completar misiones.
  - La subida de niveles y el árbol de habilidades otorgan inicialmente **mejoras pasivas y de estadísticas**, con diseño extensible para desbloquear modificaciones que habiliten nuevas mecánicas en el futuro.
- **RN-04 (Misiones y Diario)**:
  - Sistema formal con **1 misión principal lineal** (hilo conductor del PoC: Aldea → Mazmorra → Wyvern) y **misiones secundarias**, con registro en **Diario** y seguimiento de objetivos.
- **RN-05 (Diálogo Completo e Integración)**:
  - Sistema de diálogo con NPCs que soporte **elecciones del jugador** e integración directa con **tienda/forja** y **misiones** (aceptar, avanzar y entregar).
- **RN-06 (Exploración, Puzzles y Mundo)**:
  - Mantiene las mecánicas base ya establecidas (locomoción 8-dir, salto métrico, *Lift & Carry*, interruptores/pedestales, cámara isométrica y menús universales) e incorpora **puzzles de empujar/mover cajas hacia sensores de peso**, integrados en un flujo jugable Aldea → Mazmorra → Jefe Wyvern.

## 3. Escenarios y Criterios de Aceptación (BDD)

### Escenario 1: Matriz de Estado y Brechas por Categoría
- **Dado** el inventario de módulos documentados en `docs/contexto_proyecto.md` y `docs/roadmap/`
- **Cuando** se audita cada categoría del PoC (Combate, Inventario, Progresión, Misiones, Diálogo y Exploración/Mundo)
- **Entonces** cada subsistema queda clasificado con su estado exacto (`Implementado`, `Parcial`, `Pendiente` o `Nuevo`), su cobertura de tests y la brecha concreta respecto al PoC definido.

### Escenario 2: Detección de Conflictos y Dependencias de Diseño
- **Dado** el esquema de controles actual (`[L]` = Ring Lock, `[R]` = Ciclar Magicite) y la arquitectura actual de escenas/hitos
- **Cuando** se contrasta con los nuevos requisitos del PoC (cambio de líder Durazno/El Cruzado, XP, Diálogo completo, Misiones y Wyvern como jefe final)
- **Entonces** se documentan explícitamente las decisiones pendientes o conflictos (ej. mapeo de cambio de líder, transición de hitos en `docs/roadmap/` y dependencias entre Misiones ↔ Diálogo ↔ XP/Tienda).

### Escenario 3: Priorización y Hoja de Ruta del Vertical Slice
- **Dado** el diagnóstico de brechas y dependencias
- **Cuando** se define el orden de ejecución
- **Entonces** se entrega un ranking priorizado de qué construir primero (ruta crítica hacia un PoC jugable) y se actualiza `docs/contexto_proyecto.md` para reflejar la visión alineada.

## 4. Casos Borde y Manejo de Errores
- **Cero suposiciones fuera de archivo**: Todo estado de implementación reportado debe verificarse directamente contra `docs/contexto_proyecto.md`, `docs/roadmap/` y los archivos reales del repositorio (incluyendo ejecución de `.\test.cmd` para conocer el estado real de la suite).
- **Inconsistencias de documentación**: Si `docs/contexto_proyecto.md` o `docs/roadmap/` contradicen la decisión actual del PoC (ej. Golem Gigante vs Wyvern, 4 tribus vs Durazno + El Cruzado), debe registrarse la discrepancia explícita en la auditoría antes de sobreescribirla.

## 5. Fuera de Alcance (Out of Scope)
- Implementar código de gameplay o UI de los sistemas faltantes (Party IA, XP/Árbol de Habilidades, Misiones/Diario, Diálogo completo, Tienda/Forja). Cada uno se desarrollará posteriormente en su propia especificación SDD.
