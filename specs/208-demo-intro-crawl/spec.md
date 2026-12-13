# Especificación: Pantalla de Introducción Narrativa (Intro Crawl)

- **ID**: `208-demo-intro-crawl`
- **Estado**: Aprobado
- **Fecha**: 2026-12-13

## 1. Objetivo y Resumen
Añadir una pantalla intermedia de introducción narrativa entre la **Pantalla de Título** (`demo_title_screen.tscn`) y el **Stage 1** (`poc_dungeon_level.tscn`). El texto introductorio aparece desde la parte inferior y se desplaza suavemente hacia arriba sobre fondo oscuro, con BGM a volumen bajo y opción para saltar la introducción en cualquier momento.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Texto introductorio oficial):** Mostrar el texto corregido:
  > En la edad antigua, los elfos otorgaron conciencia a las criaturas de Stratus.
  > Los kobolds fueron los primeros; luego los duendes, y así algunos más.
  >
  > Siglos después nacería el primer reino, y con él las disputas entre razas.
  >
  > Cuando las siete grandes razas despertaron, los elfos se retiraron a sus grandes ciudades y fueron vistos cada vez menos.
  > Hoy ya solo son leyendas, pero sus ciudades magníficas siguen atrayendo a aventureros y bandidos deseosos de robar sus secretos.
  >
  > Durazno, una ninfa del Pueblo Neblinoso, intenta adentrarse en esas ruinas...
- **RN-02 (Animación de desplazamiento vertical):** El texto inicia debajo del área visible y sube de manera continua y uniforme durante ~19 segundos (configurable por `@export`), con una breve pausa al finalizar antes de transicionar a `poc_dungeon_level.tscn`.
- **RN-03 (Botón / Atajo para saltar):** Mostrar un aviso discreto en la esquina inferior derecha (`[Enter / Espacio]` o `[A]` en mando: `Saltar`) que permita omitir la intro en cualquier momento y transicionar suavemente al Stage 1.
- **RN-04 (Audio a volumen bajo):** Reproducir un BGM suave del catálogo (`bgm_dungeon`) con atenuación baja configurable (`bgm_attenuation_db = -12.0` sobre el volumen de sesión) y hacer `fade_out_bgm` al finalizar o saltar.
- **RN-05 (Flujo desde Pantalla de Título):** Al pulsar **Empezar partida** en `demo_title_screen.tscn`, se transiciona a `demo_intro_crawl.tscn`, la cual al completar o saltarse transiciona a `poc_dungeon_level.tscn` (manteniendo `set_skip_demo_title_once(true)`).

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Reproducción completa de la intro
- **Dado** que el jugador pulsa `Empezar partida` en la Pantalla de Título
- **Cuando** carga `demo_intro_crawl.tscn`
- **Entonces** el texto sube suavemente desde abajo con BGM suave y, al terminar el recorrido, transiciona con fade a `poc_dungeon_level.tscn`.

### Escenario 2: Saltar la intro
- **Dado** que la intro se está reproduciendo
- **Cuando** el jugador pulsa `Enter`, `Espacio`, `JOY_BUTTON_A` o hace clic en el botón `Saltar`
- **Entonces** se atenúa el audio y se transiciona de inmediato a `poc_dungeon_level.tscn` sin repetir la acción dos veces.

## 4. Casos Borde y Manejo de Errores
- Pulsaciones repetidas de `Saltar` durante el fade de salida deben ser ignoradas (`_is_transitioning`).
- Al salir de la intro, el volumen del bus BGM de `AudioDirectorCore` debe restaurarse al porcentaje de sesión del jugador para que la mazmorra suene al volumen normal.

## 5. Fuera de Alcance (Out of Scope)
- Ilustraciones o cinemáticas con sprites/3D detrás del texto.
- Locución / voz en off.
