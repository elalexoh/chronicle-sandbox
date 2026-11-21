# Especificación: Perfil Canónico de Mando, Erradicación de Conflictos y Suite de Pruebas Robustas

- **ID**: `34-gamepad-profile-and-test-hardening`
- **Estado**: Completado
- **Fecha**: 2026-11-13

## 1. Objetivo y Resumen
Resolver la problemática en la navegación del menú de configuración con mando (donde el cursor se saltaba opciones debido al doble despacho de eventos entre `_unhandled_input` y `step_menu()`), definir e implementar un **Perfil Canónico de Gamepad unificado y libre de conflictos** donde los sticks y botones tengan funciones claras y aisladas (movimiento exclusivo en gameplay; ajustes técnicos accesibles únicamente desde el Menú de Configuración), e implementar una **Suite Completa de Pruebas de Blindaje (Hardening)** que cubra las 3 áreas críticas identificadas en la auditoría:
1. `GodotPlayerInputAdapter` (prevención de doble despacho, navegación precisa de menú 1:1, multi-dispositivos y deadzone).
2. Magia y Fusiones avanzadas (*Spell Stacking* de `Gravity`, `Holy`, y Tiers 2/3 `Blizzara/ga`, `Thundara/ga`, `Cura/ga`).
3. Mitigación de Daño y Estadísticas RPG (`ClavatStatsCore`: fórmula de defensa, clamping de HP a mínimo 1, bonos de daño melee/magia y curación segura).

---

## 2. Reglas de Negocio / Mecánicas

### 2.1 Perfil Canónico de Controles (Gamepad / Teclado)
- **RN-01 (Aislamiento de Opciones y Gameplay)**: Ningún atajo de depuración (pixelado, colorimetría solar, viento) se activará directamente con botones del mando durante el Gameplay. Todos los ajustes se configuran exclusivamente desde el Menú Clásico de Configuración abierto con `[Start]` / `[ESC]`.
- **RN-02 (Perfil de Gameplay en Mando)**:
  - **Stick Analógico Izquierdo / Cruceta (D-Pad)**: Movimiento determinista del personaje (cuantizado a 8 direcciones o libre 360° según configuración) o desplazamiento del *Target Ring* al canalizar magia.
  - **Botón `(A)` [Sur]**: Salto determinista (`[B]` en NDS).
  - **Botón `(B)` [Este]**: Combo Melee de 3 golpes / mantener para Ataque Cargado Clavat (`[A]` en NDS).
  - **Botón `(X)` [Oeste]**: Magia / Mantener para proyectar y canalizar el *Target Ring* (`[Y]` en NDS).
  - **Botón `(Y)` [Norte]**: *Lift & Carry* (levantar barriles, llaves de cristal, enemigos o lanzar) (`[X]` en NDS).
  - **Bumper `[LB]`**: Fijar Anillo Mágico (*Ring Lock*).
  - **Bumper `[RB]`**: Ciclar esferas de *Magicite* en inventario (`Fire`, `Blizzard`, `Thunder`, `Cure`).
  - **Botón `[Start]`**: Pausar juego y abrir el Menú Clásico de Configuración.
  - **Botón `[Back]` / `[Select]`: Alternar visibilidad de telemetría / HUD.
- **RN-03 (Perfil de Menú de Configuración en Mando - Erradicación de Saltos)**:
  - **D-Pad Arriba / Abajo o Stick Izquierdo Arriba / Abajo**: Mover cursor estrictamente **1 posición por pulsación** (`+1` o `-1`), garantizando que se pueda pasar por todas y cada una de las 10 opciones sin saltos.
  - **D-Pad Izquierda / Derecha o Stick Izquierdo Izquierda / Derecha**: Ajustar el carrusel `◀  Valor  ▶` de la opción seleccionada.
  - **Botón `(A)`**: Confirmar acción (activar carrusel hacia adelante o ejecutar acción como salir al título).
  - **Botón `(B)` o `[Start]`: Cerrar menú y regresar al juego sin modificar opciones.
  - **Despacho Único**: El procesamiento de navegación en el menú debe ocurrir en una única capa autoritativa (`StartMenuCore.step_menu()` consumiendo `PlayerInputPort`), eliminando la duplicación en `_unhandled_input` que causaba el salto doble de opciones.

### 2.2 Blindaje de Pruebas (Test Hardening)
- **RN-04 (Cobertura Directa de `GodotPlayerInputAdapter`)**:
  - Validar detección de flancos `just_pressed` vs botones sostenidos.
  - Validar cálculo del vector de D-Pad combinando teclado digital, botones de cruceta y sticks analógicos con deadzone adecuada.
  - Validar detección agnóstica de múltiples gamepads (`joypad_index > 0`).
  - Validar emisión de comandos de navegación de menú (`is_menu_up_just_pressed`, `is_menu_down_just_pressed`, etc.).
- **RN-05 (Cobertura de Fusiones Mágicas Avanzadas en `MagicSpellConfig`)**:
  - `Thunder + Blizzard = Gravity` (ralentización / daño porcentual).
  - `Thunder + Cure = Holy` y `Blizzard + Cure = Holy`.
  - Tiers avanzados: `Blizzara`, `Blizzaga`, `Thundara`, `Thundaga`, `Cura`, `Curaga`.
  - Límites de Magicite: Altar elemental no debe desbordar la bolsa al llegar a 10 esferas.
- **RN-06 (Mitigación Numérica y Reglas RPG en `ClavatStatsCore`)**:
  - Fórmula de daño: `take_damage(raw)` debe mitigar según la armadura (`maxi(1, raw - def / 3)`) y asegurar que el daño recibido sea al menos 1 HP mientras el personaje viva.
  - Escalado y clamp de `current_hp` al equipar y desequipar armaduras con bono de vida.
  - Métodos de bonos: `get_bonus_melee_damage()` y `get_bonus_magic_damage()`.

---

## 3. Escenarios y Criterios de Aceptación (BDD)

### Escenario 1: Navegación de Menú con Gamepad sin Saltos
- **Dado** que el Menú Clásico de Configuración está abierto en la opción 0 ("Escala de Pixelado").
- **Cuando** el usuario pulsa una vez `D-Pad Abajo` en el mando.
- **Entonces** el cursor se desplaza exactamente a la opción 1 ("Colorimetría").
- **Y** no se salta a la opción 2 ("Viento").

### Escenario 2: Gameplay con Mando sin Conflictos de Debug
- **Dado** que el jugador está en el nivel del Bosque o Mazmorra jugando con Gamepad.
- **Cuando** el jugador pulsa la cruceta `D-Pad Arriba` o `D-Pad Izquierda`.
- **Entonces** el personaje se desplaza en esa dirección en el mundo 3D.
- **Y** la escala de pixelado no cambia.
- **Y** la colorimetría solar no se altera.

### Escenario 3: Verificación de Fusiones Mágicas Avanzadas
- **Dado** dos anillos anclados con `[L]` correspondientes a `Thunder` y `Blizzard`.
- **Cuando** se resuelve la combinación de hechizos en `MagicSpellConfig`.
- **Entonces** el hechizo resultante es `Gravity` con su radio y multiplicador correctos.

### Escenario 4: Mitigación de Daño RPG y Límites de Vida
- **Dado** un Clavat con armadura que otorga 15 de Defensa y 100 HP.
- **Cuando** recibe un impacto crudo de 10 de daño.
- **Entonces** el daño mitigado es `maxi(1, 10 - 15 / 3) = 5 HP`, reduciendo la vida a 95 HP.
- **Y** si recibe un impacto de 2 de daño con 60 de defensa, el daño mitigado es exactamente 1 HP (nunca 0 ni negativo).

---

## 4. Casos Borde y Manejo de Errores
- **Drift de Stick Analógico**: La zona muerta (`deadzone`) debe ser de al menos 0.25 para evitar que sticks desgastados muevan involuntariamente el cursor del menú.
- **Desconexión de Mando en Menú**: Si el mando se desconecta, el menú debe responder inmediatamente a teclado sin bloquearse.
- **Pulsación Rápida de D-Pad**: El flanco `just_pressed` debe procesarse una sola vez por física tick, sin acumular eventos fantasma.

---

## 5. Fuera de Alcance (Out of Scope)
- Reescritura gráfica del menú (la maquetación aprobada de la tabla clásica de Spec 33 se mantiene intacta).
- Adición de nuevas tribus (Yuke, Selkie, Lilty continúan para fases posteriores).
