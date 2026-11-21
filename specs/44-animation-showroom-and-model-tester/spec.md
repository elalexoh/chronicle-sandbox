# Especificación: Showroom de Animaciones, Cámara Orbital y Filtro de Escenas en Boot

- **ID**: `44-animation-showroom-and-model-tester`
- **Estado**: Aprobado
- **Fecha**: 2026-11-13

## 1. Objetivo y Resumen
1. **Limpieza del Selector de Arranque (`BootSelector`)**:
   - Reducir las opciones visibles a únicamente tres:
     1. `[ 1 ] Mazmorra Tutorial / Test Arena`
     2. `[ 2 ] Nivel Bosque`
     3. `[ 3 ] Showroom de Animaciones y Modelos`
   - Ocultar las escenas de sandbox auxiliares (transiciones, cielos, etc.) para mantener el menú limpio y directo.
2. **Tercer Mapa: Showroom de Animaciones y Modelos (`AnimationShowroomLevel`)**:
   - Escena con las configuraciones gráficas y ambientales idénticas al Bosque (suelo con hierba, iluminación, colorimetría, shader retro NDS, cielo y post-proceso).
   - El personaje permanece ubicado en el centro de la pantalla sin desplazarse por el mundo (`no se podra mover estara en el centro`), pero con control total de sus estados de animación:
     - Ataques y combos cuerpo a cuerpo ([A]).
     - Ataque cargado con giro 360° (Mantener [A]).
     - Salto ([B]).
     - Postura mágica / Target Ring ([Y]).
   - **Cámara Orbital e Inspección Libre**:
     - Orbitar 360° en torno al personaje usando arrastre de ratón (clic derecho o izquierdo) y stick derecho de Gamepad.
     - Zoom in / Zoom out suave usando la rueda del ratón y gatillos [L2 / R2] del Gamepad para acercar y alejar la cámara.
   - **Control de Tiempo y Visualización**:
     - HUD minimalista con atajos para pausar / congelar fotograma, avanzar frame a frame o alternar cámara lenta (slow-motion).
   - **Selector Dinámico de Modelos Humanoides**:
     - Botón / atajo para conmutar en caliente entre todos los modelos humanoides disponibles en el proyecto:
       1. Kenney Character ("Cubito")
       2. Annia (Mixamo FBX con animaciones)
       3. KayKit Knight (Caballero)
       4. KayKit Skeleton Warrior (Guerrero Esqueleto)
       5. KayKit Skeleton Minion (Minion Esqueleto)
       6. Kenney Orc (Orco)

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Menú de Arranque Limpio)**:
  - `BootSelector` únicamente renderiza 3 botones de selección principal con soporte para Teclado, Gamepad y Ratón.
- **RN-02 (Showroom con Ambiente Bosque)**:
  - El Showroom hereda los shaders, vegetación y paleta de colores del bosque (`ForestColorimetryCore`, `grass_billboard.gdshader`, `ground_shader.gdshader`).
- **RN-03 (Personaje Anclado en el Centro)**:
  - La posición $XZ$ del personaje se mantiene en $(0, 0, 0)$. No hay locomoción de traslación horizontal, pero la máquina de combate y físicas verticales (salto) responden a los controles de combate para reproducir las animaciones completas y estelas de ataque.
- **RN-04 (Cámara Orbital e Inspección 3D)**:
  - La cámara pivota en coordenadas esféricas alrededor del centro del personaje:
    - Pitch (elevación vertical): acotado entre $-15^\circ$ y $80^\circ$ para evitar inversión de cámara.
    - Yaw (rotación horizontal): giro continuo de $360^\circ$.
    - Distancia (Zoom): configurable entre $1.2\text{m}$ (primer plano de rostro/torso) y $8.0\text{m}$ (vista lejana).
- **RN-05 (Catálogo de Modelos Humanoides)**:
  - Permite alternar ciclicamente entre los 6 modelos humanoides con tecla [TAB] o botón en pantalla, adaptando automáticamente la escala e inicializando los sockets de espada y escudo.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Navegación Limpia en Selector de Arranque
- **Dado** que se inicia el juego en `BootSelector`
- **Cuando** se visualiza la interfaz
- **Entonces** únicamente se muestran las opciones de Tutorial [1], Bosque [2] y Showroom [3].

### Escenario 2: Inspección y Zoom de Cámara
- **Dado** que el usuario carga el Showroom
- **Cuando** arrastra el ratón con clic derecho o acciona el stick derecho
- **Entonces** la cámara orbita suavemente alrededor del personaje sin perderlo de vista.
- **Cuando** gira la rueda del ratón
- **Entonces** la distancia de la cámara disminuye (zoom in) hasta $1.2\text{m}$ o aumenta (zoom out) hasta $8.0\text{m}$.

### Escenario 3: Personaje en el Centro con Combate Activo
- **Dado** que el usuario presiona [A] o las teclas de ataque
- **Cuando** se ejecuta el combo de 3 golpes o el ataque giratorio cargado
- **Entonces** se despliegan las animaciones, latigazo elástico y estelas de espada, mientras los pies del personaje permanecen anclados al centro de la sala.

### Escenario 4: Conmutación de Modelos Humanoides
- **Dado** que el usuario presiona [TAB] o el botón de cambiar modelo en el HUD
- **Cuando** se cicla el modelo activo
- **Entonces** el personaje se reemplaza de inmediato por el siguiente modelo del catálogo (Kenney -> Annia -> KayKit Knight -> Skeleton -> etc.), conservando la cámara y el estado de animación.

## 4. Casos Borde y Manejo de Errores
- Si un modelo no posee animaciones horneadas (ej. orco o esqueletos), el adaptador utiliza la pose procedural y sockets sin lanzar errores ni crashes.
- Si el usuario acerca la cámara al límite mínimo ($1.2\text{m}$), se aplica un clamp estricto para evitar colisión con el interior de la malla del personaje.
