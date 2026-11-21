# Especificación: Calibración de Impulsos de Combo Melee y Animaciones Chibi NDS

- **ID**: `15-melee-combo-and-animations`
- **Estado**: Completado
- **Fecha**: 2026-11-12

## 1. Objetivo y Resumen
Refinar las mecánicas de combate cuerpo a cuerpo y la respuesta visual del combo básico de 3 golpes del Clavat según el game feel original de *Final Fantasy Crystal Chronicles: Ring of Fates* (NDS):
1. **Curva de Impulso Frontal Progresiva**:
   - **Golpe 1 (Slash 1)**: Completamente estático en el sitio (`step_fx32 = 0`). El personaje corta sin desplazarse.
   - **Golpe 2 (Slash 2)**: Impulso frontal ligero/moderado hacia adelante (`step_fx32 > 0`).
   - **Golpe 3 (Finisher)**: Gran impulso frontal hacia adelante (*Lunge*, significativamente mayor al segundo).
2. **Encadenamiento y Reseteo por Ventana Temporal (Combo Buffering)**:
   - Solo se encadenan los golpes 2 y 3 si el jugador presiona `[A]` dentro de la ventana de buffer activa del golpe previo (~12-16 frames a 60 Hz).
   - Si los golpes se realizan distanciados (se expira la ventana sin pulsar `[A]`), el personaje se recupera a `IDLE` y el siguiente ataque vuelve a ser el Golpe 1 estático.
3. **Calibración Visual y Animación en Modelo Chibi (`kenney_character.glb`)**:
   - Calibrar la velocidad y reproducción stepped a 15 FPS escalada a la duración real del ataque (`progress * length`) para que los cortes no se sientan toscos ni lentos, sino ágiles, directos y con impacto contundente estilo NDS, conservando el modelo chibi activo.

---

## 2. Reglas de Negocio / Mecánicas

- **RN-01 (Impulso Frontal Progresivo FX32)**:
  - `attack_1_step_fx32 = 0`: Al ejecutar el primer ataque desde suelo o reposo, la velocidad frontal adicional aportada por el combo debe ser exactamente cero (`0.0 m/s`).
  - `attack_2_step_fx32 = 650`: Al conectar el segundo golpe dentro de la ventana de combo, el personaje da un paso frontal moderado (~`9.5 m/s` durante sus frames de paso).
  - `attack_3_step_fx32 = 1800`: El tercer golpe (finisher) ejecuta una estocada/tajo con gran impulso frontal (~`26.3 m/s` durante sus frames de avance, notablemente superior al segundo).
- **RN-02 (Encadenamiento Estricto y Reseteo a Golpe 1)**:
  - Cada golpe tiene una ventana de buffer durante su fase activa/recuperación. Si no se registra una pulsación de `[A]` antes de que finalice el ataque, el estado del combo se reinicia a neutral (`STATE_IDLE`).
  - Cualquier pulsación posterior iniciará exclusivamente `STATE_ATTACK_1` sin conservar memoria del combo anterior.
- **RN-03 (Animaciones Nativas KayKit y Sockets)**:
  - El modelo por defecto debe ser `kaykit_knight.glb` (o asegurar que el adaptador mapee de forma fluida a las animaciones de KayKit cuando esté seleccionado).
  - La reproducción stepped a 15 FPS debe sincronizarse con los frames activos del golpe para que el corte coincida exactamente con la apertura del hitbox y el efecto visual de estela retro.

---

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: El primer golpe es completamente estático en el sitio
- **Dado** que el Clavat está en reposo sobre el suelo,
- **Cuando** presiona `[A]` una sola vez,
- **Entonces** entra en `STATE_ATTACK_1` y la velocidad de desplazamiento por paso frontal es `Vector3.ZERO`.

### Escenario 2: El segundo golpe se impulsa moderadamente hacia adelante
- **Dado** que el Clavat está ejecutando `STATE_ATTACK_1`,
- **Cuando** presiona `[A]` dentro de la ventana de buffer,
- **Entonces** transiciona a `STATE_ATTACK_2` y genera un impulso frontal mayor a cero en la dirección del personaje.

### Escenario 3: El tercer golpe se impulsa fuertemente hacia adelante
- **Dado** que el Clavat está ejecutando `STATE_ATTACK_2`,
- **Cuando** presiona `[A]` dentro de la ventana de buffer,
- **Entonces** transiciona a `STATE_ATTACK_3` y el impulso frontal es significativamente mayor que el del segundo golpe.

### Escenario 4: Ataques distanciados resetean a Golpe 1 estático
- **Dado** que el Clavat ejecuta `STATE_ATTACK_1` y no presiona `[A]` durante la ventana de combo,
- **Cuando** el ataque finaliza sus frames totales y vuelve a IDLE, y luego el jugador presiona `[A]`,
- **Entonces** se ejecuta nuevamente `STATE_ATTACK_1` estático y no el segundo golpe.

---

## 4. Casos Borde y Manejo de Errores
- **Hitstop durante el golpe**: Si el golpe impacta contra un enemigo y entra en hitstop, el avance por impulso debe pausarse congelando la posición hasta que expire el hitstop.
- **Ataque cargado interrumpiendo combo**: Si el jugador mantiene presionado `[A]` durante el Golpe 1 o Golpe 2, el sistema debe derivar a la postura de carga (`STATE_CHARGING`) si se supera el umbral de carga.
- **Caída de plataforma durante el impulso**: Si el avance empuja al personaje fuera de un borde, la física debe permitir la caída manteniendo el estado de ataque aéreo o aterrizaje seguro.

---

## 5. Fuera de Alcance (Out of Scope)
- Combos específicos para otras armas (lanzas, martillos, bastones).
- Animaciones de otras tribus (Selkie, Yuke, Lilty).
