# Game Design Document (GDD): clone-ffcc

> **Rol del documento:** Fuente de verdad única de **diseño de juego, mecánicas, estética y alcance (scope)**.  
> Para arquitectura técnica, reglas de ingeniería, shaders y rutas de código ($O(1)$), consultar [contexto_proyecto.md](file:///e:/www/Deeply/clone-ffcc/docs/contexto_proyecto.md).

---

## 1. Visión, Pilares y Tono
- **Concepto:** Action-RPG cooperativo/party inspirado en *Final Fantasy Crystal Chronicles: Ring of Fates* / *Echoes of Time* (Nintendo DS), reconstruido con estética *Low-Poly Chibi Cozy* y assets 100% propios/CC0.
- **Pilares de Experiencia:**
  1. **Combate táctil y legible a 60 Hz:** combos cortos con peso, *hitstop*, *knockback* y telegrafía clara.
  2. **Magia espacial (*Target Ring* + *Spell Stacking*):** apuntar en el suelo y combinar anillos para escalar hechizos.
  3. **Interacción física con el mundo (*Lift & Carry* + Puzzles):** levantar, apilar y lanzar objetos/entidades; empujar cajas sobre placas de peso.
  4. **Mundo *Cozy* Retro NDS:** proporciones chibi, iluminación cálida sin lavado PBR, cielos pictóricos y prados vivos con viento y parches orgánicos.

---

## 2. Alcance del Vertical Slice (PoC Jugable)
> Referencia detallada de brechas: [auditoria_vertical_slice.md](file:///e:/www/Deeply/clone-ffcc/docs/auditoria_vertical_slice.md).

El **objetivo mínimo jugable (PoC)** es un ciclo cerrado:
**Aldea Tranquila (Hub) → Mazmorra de Ruinas/Cristal → Jefe Final (Wyvern)**

### Dentro del Scope del PoC
1. **Aldea / Hub:** NPCs con diálogo completo (elecciones), dador de misiones, tienda de consumibles y forja de equipo.
2. **Party Dual (`Durazno` + `El Cruzado`):** 2 personajes jugables con cambio de líder en vivo; el compañero no controlado actúa con IA cooperativa (combate y *Spell Stacking*).
3. **Mazmorra:** salas conectadas con puzzles de peso/llaves (incluyendo cajas empujables), cofres, drops físicos en el suelo y 2–3 arquetipos de enemigos.
4. **Jefe Final (`Wyvern`):** combate por fases (*Enrage* < 50% HP), telegrafía en suelo, *Stagger* (1.5× daño con Ataque Cargado o Magia) y barra de vida FFCC, conectado al cierre de la misión principal.
5. **Progresión y Misiones:** ganancia de XP, subida de nivel, árbol de habilidades (pasivas/stats extensibles), 1 misión principal lineal + misiones secundarias con Diario.
6. **Audio mínimo (SFX/BGM)** y **VFX retro esenciales**.

### Experimentos / Sandboxes y Sistemas Reutilizables
- **Sistema Reutilizable de Terreno (`terrain_splat_brush`):** Se construye como una herramienta/plugin desacoplado y reutilizable para pintar terreno y follaje en cualquier nivel (y eventualmente adaptable a otros proyectos). `ForestSplatSandbox` y los niveles de prueba sirven para iterarlo de forma aislada antes de llevarlo a los mapas canónicos del PoC.
- **Congelado hasta cerrar el PoC:** **Arena Roguelike + Compilador Modular de Hechizos (Noita × FFCC)** (`specs/172..174`: oleadas, cartas modulares, shards de XP y level-up roguelike). Se mantiene aislado y no entra al ciclo del PoC.
- **Niveles Sandbox / Prototipo múltiples:** `ForestLevel`, `ForestSplatSandbox`, `VillageDioramaLevel`, `HubTownPrototype`, `RoomDurazno`, `PocSandbox`, `AnimationShowroom`, `SandboxToonHatching`, `SandboxPaintedValley`. *(Falta designar la Aldea y Mazmorra canónicas del PoC).*

---

## 3. Personajes y Party *(Definición Base Cerrada)*
- **Protagonista principal (`Durazno`):**
  - **Arma oficial:** **Daga** (reemplaza a la espada temporal *Executioner*).
  - **Estilo de combate:** combo rápido y corto (menor alcance, mayor velocidad de ataque) + **Embestida / Doble corte** como ataque cargado.
  - **Especialidad mágica:** **mayor daño mágico del grupo**. Controla los elementos ofensivos **`Pyra`**, **`Crio`** y **`Fulgor`** *(y desbloquea **`Gravitas`** al combinar dos elementos ofensivos distintos)*.
  - **Modelo:** base normalizado en Blender (`1.0x`, `~1.17 m`), pendiente modelar/equipar el asset oficial de daga y ajustar alcance/timings.
- **Segundo miembro del Party (`El Cruzado`):**
  - **Rol y arma oficial:** **Paladín con martillo de guerra** (ataques contundentes de mayor daño físico/impacto y resistencia frontal).
  - **Especialidad mágica:** soporte, control y sagrado. Controla **`Vita`**, **`Céfiro`** y **`Lumen`** *(al hacer Spell Stacking cooperativo con `Pyra/Crio/Fulgor` de Durazno + `Vita` de El Cruzado generan `Lumen`)*.
  - **Modelo:** temporal `KayKit Knight` hasta modelar su asset propio en Blender.
- **Cambio de Líder (`C-01`):** `L3` (clic del stick izquierdo) en mando + tecla libre sin colisión en teclado *(a verificar en `GodotPlayerInputAdapter`, ej. `Tab` o `V`)*.
- **Postura contextual:** en zonas pacíficas (Aldea/Hub) las armas en mano se ocultan y el avatar usa pose relajada; en zonas hostiles se muestran arma y postura alerta.
- *(Regla de orden: el Bestiario de mazmorra se definirá una vez implementada/validada la ficha jugable de `Durazno` y `El Cruzado`).*

---

## 4. Mecánicas de Juego (Core Loop)

### 4.1 Locomoción y Salto
- Movimiento a **60 Hz** (`4.5 m/s` base), soporte para cuantización a 8 direcciones o movimiento libre 360° (configurable en menú).
- **Salto métrico estandarizado:** altura objetivo `1.20 m` (pensada para superar bloques unitarios de `1.0 m` con holgura) y *jump leg-tuck* en el collider aéreo.

### 4.2 Combate Cuerpo a Cuerpo
- **Combo de 3 golpes (`[A] → [A] → [A]`):**
  - Golpe 1 y 2: tajos horizontales/cruzados con paso corto hacia adelante y freno *anti-overshoot* cerca de objetivos.
  - Golpe 3 (*Finisher*): corte vertical descendente; cancelable en *recovery* mediante salto `[B]`.
- **Ataque Cargado (mantener `[A]`):** giro 360° con acumulación de energía; rompe postura (*Stagger*) en jefes.
- **Ataque Aéreo (`[B] → [A]`):** tajo en picada con breve *hangtime* e impacto en suelo.
- **Feedback:** *hitstop*, *knockback*, parpadeo de daño, números flotantes retro, estelas de espada y reacciones diferenciadas por superficie (chispas en metal, briznas/polvo en pasto).

### 4.3 Interacción Física (*Lift & Carry* y Puzzles)
- **`[X]` / `[F]`:** levantar objetos (barriles, llaves de cristal) o enemigos ligeros, apilar hasta 3 niveles y lanzarlos en parábola con daño por impacto.
- **Cajas empujables:** desplazamiento sobre el suelo hacia placas de presión / interruptores de peso para abrir puertas o activar pedestales.

### 4.4 Magia (*Target Ring* y 7 Elementos Arcanos)
- **7 Elementos Arcanos propios:**
  1. **Pyra** (Fuego — `#FF5A36`)
  2. **Crio** (Hielo — `#4DD0E1`)
  3. **Fulgor** (Rayo — `#FFD54F`)
  4. **Céfiro** (Viento — `#80E8B6`)
  5. **Vita** (Sanación — `#81C784`)
  6. **Gravitas** (Gravedad/Vacío — `#BA68C8`)
  7. **Lumen** (Luz Sagrada — `#FFF59D`)
- **Flujo:** mantener `[Y]` proyecta el *Target Ring* en el suelo (interactúa con el pasto); `[L]` fija el anillo (*Ring Lock*, hasta 2); soltar `[Y]` detona el hechizo. Superponer anillos produce *Spell Stacking* (Tier 1 → Tier 2 → Tier 3 / combinados).
- *(Nota: el sistema paralelo de "Cartas Modulares Noita × FFCC" está en `specs/172..174` como prototipo congelado hasta cerrar el PoC).*

### 4.5 Progresión, Economía, Misiones y Diálogo
- **Inventario compartido:** Guiles, Bolsa de Magicite (tope `10` por elemento), Pociones y Materiales de forja (tope `99`).
- **Drops físicos:** cofres y enemigos sueltan ítems que rebotan en el suelo con imán de proximidad.
- **Diálogo, Tienda/Forja y Diario:** NPCs con elecciones que abren Tienda, Forja o aceptan/entregan misiones (1 principal + secundarias).

---

## 5. Esquema de Controles Canónico
- **Movimiento:** Stick Izquierdo (mando) / `WASD` (teclado).
- **`[A]` (Ataque):** `J` / Clic Izq / Botón Oeste-Sur según perfil (`JOY_BUTTON_X`/`A` unificado en UI: `A` confirmar, `B` cancelar).
- **`[B]` (Salto):** `Espacio`.
- **`[X]` (Lift & Carry):** `F` / `I` / Clic Der.
- **`[Y]` (Target Ring):** `Shift` / `U`.
- **`[L]` / `[R]`:** Ring Lock / Ciclar Magicite (`Q` / `E`).
- **Cámara:** `[Z]` / `[C]` o `D-Pad ◄/►` para presets (`DEFAULT`, `PANORAMIC`, `ACTION`, `CUSTOM`).
- **Menú Pausa / Configuración:** `[ESC]` / `[Start]`.
- **Pendiente (`C-01`):** definir botón libre sin colisión para **Cambiar de Líder** en Party Dual.

---

## 6. Dirección de Arte, Iluminación y Terreno *Cozy*
- **Estética General:** Low-Poly Chibi NDS (texturas `filter_nearest`, sin *vertex jitter* de PS1), animaciones de locomoción a 15 FPS *stepped* y combate fluido a 60 Hz.
- **Colorimetría y Luz:** Tonemapping `Linear` o `None` (evitar lavado ACES), luz ambiental cálida con baja contribución fría del cielo y *Hue Shifting* en sombras.
- **Sistema de Terreno y Foliaje Actual (`terrain_splat_brush`):**
  - Splatmap pintable por capas (pasto verde, pasto seco con sangrado de color, camino de tierra con borrado de follaje, piedra, arena) con transiciones suaves y paleta natural atenuada.
  - Follaje instanciado (`MultiMesh`) para briznas, hierba alta y flores, más props de prado y árboles con copas sólidas editables.
  - **En iteración actual:** mejorar el "pop" visual del pasto (gradiente raíz→punta con *hue shifting*, *normal blending* hacia arriba, `BACKLIGHT` solar, cuantización *toon* real en luz y olas de viento) manteniendo el enfoque *toon/cozy*.

---

## 7. Brechas por Definir y Desvíos de Scope (Priorizadas)
| Prioridad | Área | Qué falta definir o corregir | Decisión / Siguiente Paso |
| :--- | :--- | :--- | :--- |
| **1 (Hecho)** | **Higiene SDD y Git + Tests en Verde** | Rama consolidada y 3 tests preexistentes corregidos en `development` (`656/656` pasando). | Completado (`feature/178`). |
| **2 (Definido)** | **Diseño: Durazno (Daga)** | Definido: Daga, combo rápido/corto + Embestida/Doble corte cargado. | Pendiente spec `179-...` para asset de daga, timings y stats. |
| **2 (Definido)** | **Diseño: El Cruzado (Paladín)** | Definido: Paladín con martillo de guerra; cambio de líder con `L3` + tecla libre. | Pendiente spec para asset de martillo, stats y binding `L3`. |
| **3 (Media)** | **Diseño: Bestiario de Mazmorra** | Faltan los 2–3 arquetipos definitivos (comportamiento, XP y drops). | **Se trabajará después** de terminar de definir a los personajes principales. |
| **3 (Media)** | **Terreno Reutilizable** | Sistema `terrain_splat_brush` listo funcionalmente; pendiente iteración visual del pasto (*cozy/toon*) y definir mapa canónico donde aplicarlo. | Iterar shader/pasto en `ForestSplatSandbox` tras higiene Git. |
| **Congelado** | **Roguelike Noita × FFCC** | Prototipo de cartas modulares y oleadas (`specs/172..174`). | **Congelado hasta cerrar el PoC.** |
| **Pendiente** | **Audio y VFX mínimos** | Lista mínima de ~10 SFX + 2 BGM (`hito_06`). | Acotar tras cerrar personajes y mazmorra. |
