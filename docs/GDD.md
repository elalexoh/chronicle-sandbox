# Game Design Document (GDD): CoralBone

> **Rol del documento:** Fuente de verdad única de **diseño de juego, mecánicas, estética y alcance (scope)**.  
> Para arquitectura técnica, reglas de ingeniería, shaders y rutas de código ($O(1)$), consultar [contexto_proyecto.md](file:///e:/www/Deeply/clone-ffcc/docs/contexto_proyecto.md).

---

## 1. Visión, Pilares y Tono
- **Concepto:** Secuela espiritual Action-RPG cooperativa/party en estética *Low-Poly Chibi Cozy* y assets 100% propios/CC0, inspirada en el estilo táctil de Nintendo DS (*Ring of Fates* / *Echoes of Time*) pero con identidad y mundo propios.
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
1. **Aldea / Hub *(escena canónica por elegir)*:** contendrá **4 NPCs esenciales** (Sabia/Dadora de Misión Principal, Tendero, Herrero, Guardián del Cristal/Posada + Bibliotecario/Misión Secundaria), una **Biblioteca del Pueblo** (3–5 libros interactuables con lore feérico, pistas del Wyvern y *easter eggs* del mundo propio), Cristal de curación/guardado y salida hacia la Mazmorra (`target_spawn_id`).
2. **Party Dual (`Durazno` + `El Cruzado`):** 2 personajes jugables con cambio de líder en vivo; el compañero no controlado actúa con IA cooperativa (combate y *Spell Stacking*).
3. **Mazmorra (Ruinas/Cristal — 4 salas + Arena):**
   - Sala 1: Entrada con Cristal de curación/guardado.
   - Sala 2: Combate inicial con enemigos de mazmorra.
   - Sala 3: Puzzles de cajas empujables + placa de peso + Llave de Cristal.
   - Sala 4: Antesala con cofre de recompensa y acceso al Jefe.
   - Sala 5 (Arena): **Jefe Final (`Wyvern Joven`)** con fases (*Enrage* < 50% HP), telegrafía en suelo, *Stagger* (1.5× daño con Ataque Cargado o Magia) y barra de vida clásica, conectado al cierre de la misión principal. *(El **Wyvern Anciano** consciente y el CoralBone pertenecen al último tier del juego completo, post-PoC).*
4. **Flujo de Inicio y Audio PoC:**
   - **Pantalla de Título minimalista:** `Nueva Partida` / `Continuar` (desde `user://save_poc.json`) / `Opciones` antes de entrar a la Aldea.
   - **Audio:** 3 pistas BGM (Título/Aldea, Mazmorra, Boss Wyvern) + ~10 SFX esenciales (pasos, daga, martillo, magia, impacto, pickup, UI).
5. **Progresión y Misiones:** ganancia de XP, subida de nivel, árbol de habilidades, **1 misión principal lineal** (*Investigar las Ruinas del Cristal y derrotar al Wyvern*) + **1–2 misiones secundarias** (materiales/caza) con Diario.

### Experimentos / Sandboxes y Sistemas Reutilizables
- **Sistema Reutilizable de Terreno (`terrain_splat_brush`):** Se construye como una herramienta/plugin desacoplado y reutilizable para pintar terreno y follaje en cualquier nivel (y eventualmente adaptable a otros proyectos). `ForestSplatSandbox` y los niveles de prueba sirven para iterarlo de forma aislada antes de llevarlo a los mapas canónicos del PoC.
- **Congelado hasta cerrar el PoC:** **Arena Roguelike + Compilador Modular de Hechizos (Noita × FFCC)** (`specs/172..174`: oleadas, cartas modulares, shards de XP y level-up roguelike). Se mantiene aislado y no entra al ciclo del PoC.
- **Niveles Sandbox / Prototipo múltiples:** `ForestLevel`, `ForestSplatSandbox`, `VillageDioramaLevel`, `HubTownPrototype`, `RoomDurazno`, `PocSandbox`, `AnimationShowroom`, `SandboxToonHatching`, `SandboxPaintedValley`. *(Falta designar la Aldea y Mazmorra canónicas del PoC).*

---

## 3. Mundo, Razas y Party *(Definición Base Cerrada)*
- **Razas conscientes del mundo:** **Humes** (humanos), **Duendes**, **Kobolds**, **Ninfas**, **Goblins**, **Imps** y **Elfos**. Los **Wyverns** son bestias que, al volverse **ancianos**, despiertan conciencia propia.
- **Temática del grupo:** ambos protagonistas son seres feéricos.
- **Protagonista principal (`Durazno`):**
  - **Raza / Concepto:** **Duende silvestre, parte planta**.
  - **Arma oficial:** **Daga** (reemplaza a la espada temporal *Executioner*).
  - **Estilo de combate:** combo rápido y corto (menor alcance, mayor velocidad de ataque) + **Embestida / Doble corte** como ataque cargado.
  - **Especialidad mágica:** **mayor daño mágico del grupo**. Controla los elementos ofensivos **`Pyra`**, **`Crio`** y **`Fulgor`** *(y desbloquea **`Gravitas`** al combinar dos elementos ofensivos distintos)*.
  - **Modelo:** base normalizado en Blender (`1.0x`, `~1.17 m`), pendiente modelar/equipar el asset oficial de daga y ajustar alcance/timings.
- **Segundo miembro del Party (`El Cruzado`):**
  - **Raza / Concepto:** **Goblin**.
  - **Rol y arma oficial:** **Paladín con martillo de guerra** (ataques contundentes de mayor daño físico/impacto y resistencia frontal).
  - **Especialidad mágica:** soporte, control y sagrado. Controla **`Vita`**, **`Céfiro`** y **`Lumen`** *(al hacer Spell Stacking cooperativo con `Pyra/Crio/Fulgor` de Durazno + `Vita` de El Cruzado generan `Lumen`)*.
  - **Modelo:** temporal `KayKit Knight` hasta modelar su asset propio en Blender.
- **Progresión en Party Dual:** niveles `1–10` con árbol de 3 ramas; la **XP obtenida se divide entre ambos** (50% / 50%). Los nodos finales (Tier 3) otorgan efectos mecánicos reales:
  - **Durazno:** `dur_c3` (*Golpe de Espinas*: doble corte rápido en 3er golpe/embestida + menor recovery), `dur_s3` (*Velo Silvestre*: más *i-frames* + regeneración pasiva fuera de combate), `dur_m3` (*Síntesis de Hechizos*: pre-fusionar cápsulas de **Nácar** en inventario para castear `Pyra II`/`Crio II`/`Fulgor II`/`Gravitas` directo con `[Y]`).
  - **El Cruzado:** `cru_c3` (*Impacto Sísmico*: onda expansiva en Ataque Cargado con alto *knockback*/ruptura de postura), `cru_s3` (*Regeneración Antinatural*: autorrevive 1 vez por combate/sala a los `2.5 s` con `35% HP`), `cru_m3` (*Aura de Santuario*: `Vita`/`Lumen` deja zona temporal en suelo con `+DEF` y curación).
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
- **Inventario compartido:** **Plata** (dinero), **Bolsa de Nácar** *(material sintético que almacena la magia silvestre, reemplaza a "Magicite"; tope `10` por elemento)*, Consumibles y Materiales de forja (tope `99`: **Wolframio** como tope del PoC y **CoralBone** como mineral mítico exclusivo de Wyverns ancianos del último tier del juego).
- **Catálogo de Equipo PoC (3 Tiers por rol):**
  - **Durazno (Dagas):** Tier 1 (Inicial), Tier 2 (Hierro — Tienda), Tier 3 (**Wolframio** / Feérica — Forja).
  - **El Cruzado (Martillos de guerra):** Tier 1 (Inicial), Tier 2 (Hierro — Tienda), Tier 3 (**Wolframio** / Pesado — Forja).
  - **Armaduras / Accesorios:** 2–3 piezas para el PoC.
- **Tienda y Forja:** Tienda vende **consumibles** (**Poción** de HP y **Antídoto / Tónico temporal** de ATK/DEF) y equipo Tier 2; Forja craftea/mejora el equipo Tier 3 usando **Plata + Materiales (hasta Wolframio)**.
- **Drops físicos:** cofres y enemigos sueltan ítems que rebotan en el suelo con imán de proximidad.
- **Diálogo y Diario:** NPCs con elecciones que abren Tienda, Forja o aceptan/entregan misiones (1 principal + secundarias).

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

## 7. Sistemas Transversales *(Reglas Globales)*

### 7.1 Muerte, Revivir y *Game Over* (Party Dual)
- **Caída del líder (con compañero vivo):** cambio automático de control al compañero vivo; el personaje caído queda inconsciente.
- **Cómo revivir:** únicamente mediante magia **`Vita`**, consumible (**Poción / Fénix**) o al interactuar con un **Cristal de curación / Aldea**.
- **Game Over (ambos miembros en `0 HP`):** retorno al último Cristal/Aldea o inicio de Mazmorra conservando XP, nivel y objetos recogidos.

### 7.2 Enrutamiento de Escenas y Estado Global
- **Spawns por ID de destino:** todo portal o puerta declara `target_scene` y `target_spawn_id` para posicionar al jugador exactamente frente a la salida/entrada correspondiente.
- **Estado persistente de partida:** misiones (`QuestJournalCore`), inventario, XP/niveles, cofres abiertos y estado de switches/puzzles persisten al viajar entre Aldea y Mazmorra durante la partida.

### 7.3 Guardado, Carga y Preferencias (`Save / Load` & `Settings`)
- **Guardado híbrido (1 ranura para PoC):** autoguardado al entrar/salir de Aldea o tocar Cristales + opción manual **Guardar** en el menú de pausa.
- **Preferencias persistentes (`user://settings.json`):** escala de pixelado, modo 8-dir/360°, preset de cámara y volúmenes de audio persisten entre sesiones.

### 7.4 Cámara en Party Dual, Atmósfera, Audio y Cambio de Líder
- **Cámara en Party Dual:** sigue siempre al **líder activo**; si el compañero IA queda rezagado fuera de rango, se teletransporta cerca del líder.
- **Sol y Colorimetría:** cada nivel/bioma fija su atmósfera e iluminación en gameplay; el control manual del sol queda reservado para editor, sandboxes y modo debug.
- **Audio Global (`AudioManager`):** BGM por zona (Aldea / Mazmorra / Wyvern) con *crossfade* suave + bus de SFX compartidos, con volúmenes persistidos en `user://settings.json`.
- **Cambio de Líder:** `L3` (clic del stick izquierdo) en mando + tecla libre sin colisión en teclado (verificada en `InputDeviceCore` / `GodotPlayerInputAdapter`).

---

## 8. Brechas por Definir y Desvíos de Scope (Priorizadas)
| Prioridad | Área | Qué falta definir o corregir | Decisión / Siguiente Paso |
| :--- | :--- | :--- | :--- |
| **1 (Hecho)** | **Higiene SDD y Git + Tests en Verde** | Rama consolidada y 3 tests preexistentes corregidos en `development` (`656/656` pasando). | Completado (`feature/178`). |
| **2 (Definido)** | **Diseño: Durazno & El Cruzado** | Definido: Duende silvestre (Daga, magia ofensiva, Síntesis) + Goblin Paladín (Martillo, soporte, Autorrevivir), XP 50/50, `L3`, 6 nodos Tier 3. | Listo para pasar a spec SDD (`180-...`) tras/junto al pasto. |
| **3 (Pendiente)** | **Diseño: Bestiario de Mazmorra** | 2–3 arquetipos de enemigos, XP y drops. | **Se definirá después** de cerrar la implementación de Durazno y El Cruzado. |
| **3 (En pausa)** | **Terreno Reutilizable (`179`)** | Spec `179-cozy-toon-grass-polish` creada en 3 incrementos; pendiente implementar Incremento 1. | Retomar cuando indiques. |
| **3 (Pendiente)** | **Aldea Canónica** | Contenido ya definido (4 NPCs, Cristal, salida); falta elegir la escena base (`village_diorama` / `hub_town_prototype` / otra). | Decidir al ensamblar la Aldea del PoC. |
| **Congelado** | **Roguelike Noita × FFCC** | Prototipo de cartas modulares y oleadas (`specs/172..174`). | **Congelado hasta cerrar el PoC.** |
