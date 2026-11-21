# Especificación: Sincronización de Animaciones de Combate, Giro 360° Fluido y Ajuste de Suelo

- **ID**: `45-combat-animation-sync-and-spin-polish`
- **Estado**: Aprobado
- **Fecha**: 2026-11-13

## 1. Objetivo y Resumen
Resolver los 3 problemas de feedback visual y animación reportados por el usuario:
1. **Sincronización real del cuerpo y la espada con los cortes**:
   - Evitar que el `AnimationPlayer` sobreescriba y congele los brazos/huesos en la pose de `idle` durante los ataques.
   - Animar procedimentalmente el brazo derecho (`arm-right`), el brazo izquierdo y el torso para realizar un barrido amplio y creíble en cada golpe del combo:
     - `ATTACK_1`: Tajo horizontal amplio (brazo retrocede y cruza el pecho de derecha a izquierda).
     - `ATTACK_2`: Tajo diagonal invertido ascendente (de cadera izquierda a hombro derecho).
     - `ATTACK_3` / `JUMP_ATTACK`: Tajo vertical descendente a dos manos o brazo elevado que desciende con fuerza.
2. **Giro 360° fluido y after-image de corte de alta fidelidad**:
   - Desacoplar la rotación del giro cargado (`CHARGE_ATTACK`) y las animaciones de ataque del salto a 15 FPS discreto: en combate activo, la interpolación visual debe actualizarse a 60 Hz continuos para eliminar los trompicones de 180° y lograr un giro perfectamente fluido.
   - Rediseñar el disco de corte (*Spin Attack Disc*) con geometría de aspa de corte nítida, radio de $1.8\text{m}$ a la altura de la espada extendida, borde brillante y estela de viento centrífuga estilizada (estilo Zelda Spin Attack / Kirby).
3. **Corrección de colisión de suelo en Showroom**:
   - Alinear con precisión milimétrica la superficie de colisión física con la cara superior de la plataforma visual en $Y = 0.0$, eliminando el hundimiento de los pies del personaje en la hierba.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Desacoplamiento de 15 FPS en Combate)**:
  - Mientras que la locomoción (`IDLE`, `RUN`, `JUMP_FALL`) se preserva a 15 FPS para la estética stepped de Nintendo DS, los estados de ataque cuerpo a cuerpo (`ATTACK_1`, `ATTACK_2`, `ATTACK_3`, `CHARGE_ATTACK`, `JUMP_ATTACK`) actualizan su pose y estelas a 60 Hz continuos para garantizar fluidez y sincronía de corte.
- **RN-02 (Articulación del Brazo Derecho y Espada)**:
  - En modelos sin clips horneados de ataque (Kenney cubito / orcos), se controla la rotación de `arm-right` y `_sword_pivot`:
    - `ATTACK_1`: Arco de barrido de $120^\circ$ en torno al eje frontal, extendiendo la hoja hacia adelante y acompañando la estela.
    - `ATTACK_2`: Golpe cruzado diagonal con rotación combinada $X/Y/Z$.
    - `ATTACK_3`: Elevación vertical a $-110^\circ$ y descenso explosivo a $+45^\circ$.
    - `CHARGE_ATTACK`: Brazo extendido lateralmente a $90^\circ$ manteniendo la espada horizontal en plano de corte giratorio.
- **RN-03 (Disco de Giro 360° Suave)**:
  - El disco torbellino acompaña la rotación continua del cuerpo a 60 Hz, con fade out suave y borde luminoso aditivo que simula la estela circular de Link/Kirby.
- **RN-04 (Paridad de Suelo)**:
  - El contacto de pies con el suelo en el Showroom debe ocurrir exactamente en $Y = 0.0$, sin solapamiento con la malla.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Movimiento Visible del Brazo y Espada en Ataque 1
- **Dado** que el personaje ejecuta `ATTACK_1`
- **Cuando** avanza el tiempo de ataque
- **Entonces** el brazo derecho y la espada barren visiblemente de derecha a izquierda en sincronía con la estela blanca.

### Escenario 2: Giro Continuo a 60 Hz en Ataque Cargado
- **Dado** que el jugador libera el ataque cargado (`CHARGE_ATTACK`)
- **Cuando** transcurre la animación de giro
- **Entonces** la rotación se actualiza de forma suave y continua a 60 Hz sin saltos discretos de 180°, con el disco de remolino centrado en la espada.

### Escenario 3: Pies Firmes en el Suelo
- **Dado** que el personaje está en el Showroom
- **Cuando** se encuentra en reposo o tras aterrizar de un salto
- **Entonces** la base de sus pies toca la superficie superior del suelo sin hundirse dentro de la geometría.

## 4. Casos Borde y Manejo de Errores
- Al concluir cualquier ataque o ser interrumpido, los brazos y el torso regresan suavemente a su posición base sin saltos bruscos.
- Si el modelo posee animaciones GLTF de ataque (ej. Annia), se respeta la animación horneada sin aplicar override procedural.
