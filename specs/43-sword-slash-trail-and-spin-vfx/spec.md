# Especificación: Estela de Espada (Slash Trail), Torbellino 360° y Latigazo Elástico

- **ID**: `43-sword-slash-trail-and-spin-vfx`
- **Estado**: Aprobado
- **Fecha**: 2026-11-13

## 1. Objetivo y Resumen
Dotar al combate cuerpo a cuerpo del personaje (especialmente con el modelo actual cubito de Kenney) de un feedback visual dinámico, legible y contundente al atacar:
1. Arcos de corte visual blanco estilizado (*Slash Trail Arcs*) para los ataques del combo 1-2-3 (estilo Zelda Wind Waker).
2. Disco torbellino de corte 360° (*Spin Attack Trail Disc*) para el ataque giratorio cargado (estilo Link Spin Attack / Kirby).
3. Curva de movimiento de latigazo elástico (anticipación rápida, corte explosivo y amortiguación con inercia) que elimina la tosquedad del movimiento procedural.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Arcos de Estela en Combo 1-2-3)**:
  - Al ejecutar `ATTACK_1`, se despliega un arco blanco curvo horizontal en el plano frontal que acompaña la trayectoria de la espada y se desvanece suavemente en su tercio final.
  - Al ejecutar `ATTACK_2`, se despliega un arco diagonal invertido que barre de izquierda a derecha.
  - Al ejecutar `ATTACK_3` o `JUMP_ATTACK`, se despliega un arco vertical descendente de gran amplitud.
- **RN-02 (Disco Torbellino 360° en Ataque Cargado)**:
  - Al liberar `CHARGE_ATTACK`, se expande instantáneamente un disco/anillo horizontal de corte de $1.8\text{m}$ de radio con textura/sombreado de vórtice blanco brillante centrado en la base del personaje que gira durante los fotogramas del spin attack.
- **RN-03 (Curva de Latigazo y Easing Elástico)**:
  - Sustituir la interpolación puramente lineal `lerpf` por una curva de aceleración tipo latigazo:
    - 0% a 20% de tiempo: Anticipación rápida hacia atrás (tensión previa al corte).
    - 20% a 55% de tiempo: Tajo explosivo a máxima velocidad angular.
    - 55% a 100% de tiempo: Freno con rebote elástico e inercia.
- **RN-04 (Autonomía y Desacoplamiento)**:
  - La estela debe funcionar tanto sobre mallas con rig básico (cubito Kenney) como en rigs complejos.
  - El material de las estelas utiliza sombreado no iluminado (`SHADING_MODE_UNSHADED`), transparencia alfa y mezcla aditiva (`BLEND_MODE_ADD`), garantizando que se aprecie nítidamente en cualquier condición de iluminación y pixelado.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Estela en Ataque Básico 1
- **Dado** que el jugador presiona atacar estando en tierra
- **Cuando** se inicia el estado `ATTACK_1`
- **Entonces** el arco de estela horizontal se hace visible con opacidad completa y se desvanece conforme progresa el corte.

### Escenario 2: Disco de Giro en Ataque Cargado (Spin Attack)
- **Dado** que el jugador cargó su ataque hasta `CHARGE_READY`
- **Cuando** suelta el botón y entra en `CHARGE_ATTACK`
- **Entonces** el disco torbellino de 360° aparece activo, rota junto al cuerpo y se disipa al concluir los giros.

### Escenario 3: Latigazo Elástico en la Espada
- **Dado** que el modelo cubito no posee animación GLTF de ataque horneada
- **Cuando** avanza `stepped_time` durante `ATTACK_1`
- **Entonces** la espada adopta una postura inicial de retroceso antes de cruzar explosivamente el arco frontal con deceleración elástica.

## 4. Casos Borde y Manejo de Errores
- Si la animación se interrumpe (por daño recibido o salto repentino), las mallas de estela se ocultan inmediatamente (`visible = false`).
- Si la cámara rota o el personaje gira bruscamente, la estela permanece fijada al pivote del personaje sin desfasarse en el espacio del mundo.

## 5. Fuera de Alcance (Out of Scope)
- Deformación de malla por física de telas o fluidos.
- Texturas de estela comerciales o dependientes de plugins cerrados.
