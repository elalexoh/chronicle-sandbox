# Especificación: Aislamiento Estricto de Caminata e Integración de Idle para Durazno

- **ID**: `61-durazno-idle-and-combat-animation-isolation`
- **Estado**: Aprobado
- **Fecha**: 2026-11-15

---

## 1. Objetivo y Resumen

Corregir la fuga de la animación de caminar en el personaje "Durazno", asegurando que el clip de marcha (`Durazno_Walking`) **solo y exclusivamente** se reproduzca cuando el personaje está en movimiento activo (`STATE_WALK` o `STATE_RUN`).

Asimismo, integrar la nueva animación de reposo (`Durazno_Breathing_Idle.fbx`) añadida por el usuario para que el avatar respire en reposo (`STATE_IDLE`) y mantenga una postura base limpia y natural durante la carga del ataque giratorio (`STATE_CHARGING`), lanzamiento de hechizos (`STATE_CASTING_STANCE`) y combos de espada, con paridad de comportamiento respecto al modelo del Cubo (Kenney Character).

---

## 2. Reglas de Negocio y Requerimientos

- **RN-01 (Aislamiento Exclusivo de la Animación de Caminar)**:
  - La animación de caminar (`Durazno_Walking`, `Walk`, `Dwarf_Walk`, etc.) NUNCA debe ser seleccionada como fallback por `_resolve_clip_name()` para estados que no sean de locomoción activa (`STATE_WALK` o `STATE_RUN`).
  - Se elimina el fallback indiscriminado `return list[0]` que provocaba que estados de combate o magia seleccionaran la caminata al ser el único clip registrado en el reproductor.

- **RN-02 (Carga e Inyección de `Durazno_Breathing_Idle.fbx`)**:
  - `CharacterVisualConfig` debe definir `durazno_idle_animation_path` apuntando a `res://assets/models/characters/durazno/Durazno_Breathing_Idle.fbx` (con fallback secundario a `Durazno_Idle.fbx`).
  - En `_load_external_animations_if_present()`, se debe extraer e inyectar el clip de reposo de Mixamo en el `AnimationPlayer` con nombres canónicos `"Durazno_Idle"` e `"Idle"` con `Animation.LOOP_LINEAR`.

- **RN-03 (Comportamiento Base en Combate y Magia idéntico al Cubo)**:
  - Cuando el personaje entra en estados de combate melee (`ATTACK_1`, `ATTACK_2`, `ATTACK_3`, `CHARGE_ATTACK`), carga de giro (`CHARGING`, `CHARGE_READY`) o canalización de magia (`CASTING_STANCE`), y no cuenta con un clip de animación esquelética de ataque dedicado:
    - Debe reproducir la animación de reposo (`Idle` / `Durazno_Idle`) en el cuerpo para mantener la estabilidad del avatar.
    - Las armas, inclinaciones de torso, espadazos, círculos de impacto, estelas y auras de carga se procesan de forma procedural desacoplada (igual que en el modelo del Cubo).
  - El rebote vertical ($Y$) de paso de caminata (`bob`) debe ser exactamente $0.0$ en cualquier estado que no sea `STATE_WALK` o `STATE_RUN`.

- **RN-04 (Eliminación de la Animación Huérfana `mixamo_com` como Candidato Global)**:
  - Eliminar `"mixamo_com"` de la lista de candidatos de `STATE_IDLE`, `STATE_CASTING_STANCE`, `STATE_CHARGING`, etc., para evitar que Mixamo asigne por defecto clips de marcha con dicho nombre genérico.

---

## 3. Criterios de Aceptación (BDD)

### Escenario 1: Reposo con Animación de Idle
- **Dado** el modelo de Durazno cargado en el Showroom o en cualquier nivel.
- **Cuando** el personaje está detenido en `STATE_IDLE`.
- **Entonces** se reproduce la animación `"Durazno_Idle"` / `"Idle"` (`Durazno_Breathing_Idle.fbx`) en bucle continuo y no la de caminar.

### Escenario 2: Carga de Ataque Giratorio sin Caminata Falsa
- **Dado** el personaje Durazno con espada en mano.
- **Cuando** el jugador mantiene presionado el botón `[A]` para cargar el ataque giratorio (`STATE_CHARGING` / `STATE_CHARGE_READY`).
- **Entonces** el cuerpo adopta la postura de reposo/respiración (`Idle`) y la animación de caminar NO se reproduce.
- **Y** el desplazamiento vertical $Y$ permanece en $0.0$.

### Escenario 3: Lanzamiento de Habilidades Mágicas
- **Dado** el personaje Durazno canalizando un hechizo con Target Ring (`STATE_CASTING_STANCE`).
- **Cuando** apunta el glifo en el suelo.
- **Entonces** las piernas y cuerpo permanecen en postura de reposo sin pasos de caminata.

### Escenario 4: Caminata Activa Exclusiva
- **Dado** que el jugador se desplaza con la cruceta/stick en 8 direcciones o presiona `[W]` en el Showroom.
- **Cuando** el estado cambia a `STATE_WALK` o `STATE_RUN`.
- **Entonces** se reproduce fluidamente la animación de marcha (`Durazno_Walking` a velocidad `0.82x`) y el rebote armónico de pisada se reactiva.

---

## 4. Fuera de Alcance
- Modificar el sistema de colisiones o el árbol de nodos de niveles.
