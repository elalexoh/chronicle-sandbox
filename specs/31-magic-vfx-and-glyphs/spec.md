# Especificación: Sistema de Efectos Visuales y Glifos Rúnicos de Magia (VFX)

- **ID**: `31-magic-vfx-and-glyphs`
- **Estado**: Completado
- **Fecha**: 2026-11-13

## 1. Objetivo y Resumen
Reemplazar los aros y mallas geométricas preliminares del sistema de magia (`TorusMesh` y cilindros alámbricos) por un pipeline visual rico en animaciones retro 2D/3D (flipbooks/spritesheets de `assets/VFX/`).
El sistema comprende tres capas visuales coordinadas:
1. **Aura/Glifo de Canalización en el Personaje**: Calcomanía rúnica animada en el suelo bajo los pies del Clavat mientras sostiene el botón `[Y]` en postura de casteo.
2. **Glifo Móvil de Selección (Target Ring)**: Calcomanía rúnica animada proyectada plana sobre el suelo (`Effect_EldenRing`) que se desplaza libremente en 8 direcciones al mover el stick o cruceta.
3. **Anillos Fijados (`Ring Lock` con `[L]`)**: Persistencia del glifo rúnico en el suelo con escala aumentada a **1.25x** para diferenciación visual inequívoca frente al anillo móvil.
4. **Detonación de Hechizo (Spell Burst)**: Animación de explosión/impacto mágico animado (`Effect_Explosion2`) en el suelo/área objetivo al soltar el botón de casteo.

---

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Proyección en el Suelo - Calcomanía Rúnica)**:
  - Los glifos (aura del jugador, target ring y anillos bloqueados) se renderizan proyectados planos en el suelo (plano horizontal XZ con leve elevación para evitar *z-fighting* con la geometría del nivel).
  - La orientación de la calcomanía no rota con la cámara (no billboard vertical), manteniéndose como un tapete místico sobre el piso.
- **RN-02 (Aura del Jugador en Canalización)**:
  - Mientras `MagicCasterCore.is_casting()` sea verdadero, se activa un glifo de aura animado (`CastingAuraGlyph`) en las coordenadas de los pies del jugador (`player.position`).
  - Al soltar el casteo o cancelarse, el aura se oculta de inmediato.
- **RN-03 (Glifo Móvil - Target Ring)**:
  - El anillo móvil activo renderiza la animación de glifo rúnico (`Effect_EldenRing`) a 60 FPS o cuantizado a la velocidad retro del juego.
  - Sigue la posición calculada por `MagicCasterCore.get_active_ring_position()`.
  - Mantiene el color base del asset VFX original sin modulaciones forzadas en esta fase.
- **RN-04 (Diferenciación de Anillos Fijados - Escala 1.25x)**:
  - Cada anillo bloqueado con `[L]` (`Ring Lock`) instancia el glifo rúnico con un factor de escala de `1.25` respecto al anillo activo.
  - Permanece reproduciéndose en bucle en su posición fija hasta que se detone o consuma el hechizo.
- **RN-05 (Detonación de Hechizo - Spell Burst)**:
  - Al emitirse `on_spell_cast()`, se instancia en la posición del impacto un efecto animado de estallido mágico (`Effect_Explosion2`) con duración acorde a sus frames, limpiándose automáticamente de la memoria al finalizar (`queue_free`).

---

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Activación del Aura del Jugador y Glifo Móvil
- **Dado** que el jugador tiene Magicite disponible en su inventario.
- **Cuando** presiona y mantiene presionado `[Y]` para canalizar magia.
- **Entonces** aparece un glifo rúnico animado bajo los pies del jugador en el suelo.
- **Y** aparece el glifo rúnico móvil en el suelo frente al jugador, respondiendo al desplazamiento en 8 direcciones.

### Escenario 2: Fijación de Anillo (Ring Lock) con Escala 1.25x
- **Dado** que el glifo móvil está activo en el mundo.
- **Cuando** el jugador pulsa `[L]`.
- **Entonces** se fija un anillo en esa posición en el suelo.
- **Y** el anillo fijado adquiere una escala de `1.25x` respecto al tamaño base del anillo móvil.
- **Y** el jugador puede mover un nuevo anillo activo con escala estándar `1.0x`.

### Escenario 3: Detonación del Hechizo al Soltar `[Y]`
- **Dado** que hay un anillo activo o combinación de anillos fijados.
- **Cuando** el jugador suelta el botón `[Y]`.
- **Entonces** el glifo móvil y los anillos fijados desaparecen.
- **Y** el aura bajo los pies del jugador desaparece.
- **Y** en la coordenada del objetivo se reproduce la animación de explosión mágica (`Effect_Explosion2`) de principio a fin antes de liberarse.

---

## 4. Casos Borde y Manejo de Errores
- **Interrupción o Daño**: Si el jugador sufre *knockback* o se cancela el casteo sin disparar el hechizo, tanto el aura del jugador como el glifo activo deben desaparecer limpiamente sin dejar nodos huérfanos.
- **Superficies Irregulares / Desniveles**: El glifo debe renderizarse a una altura offset segura (`Y + 0.04m` a `0.06m`) para evitar parpadeos de profundidad (*z-fighting*) sobre suelos de madera, hierba o piedra.
- **Liberación de Memoria**: Las instancias de animación de impacto (`SpellBurstEffect`) deben eliminarse del SceneTree tras reproducir su último frame, evitando cualquier fuga de memoria (0 ObjectDB leaks).

---

## 5. Fuera de Alcance (Out of Scope)
- Parametrización dinámica de colores elementales por shader (se mantiene el color base del asset VFX original según indicación del usuario).
- Flipbooks de impactos de armas melee (se abordarán en el siguiente paso de VFX).
- Deformación por shader sobre geometría no plana (malla de terreno curvada).
