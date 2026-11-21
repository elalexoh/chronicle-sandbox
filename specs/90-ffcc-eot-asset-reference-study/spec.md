# Especificación: Estudio de Referencia de Assets de FFCC Echoes of Time

- **ID**: `90-ffcc-eot-asset-reference-study`
- **Estado**: Borrador (pausado; pendiente de retomar y responder preguntas abiertas)
- **Fecha**: 2026-11-17

## 1. Objetivo y Resumen
Extraer y convertir, **solo para estudio local**, los modelos 3D, texturas y animaciones de la copia propia del usuario de *Final Fantasy Crystal Chronicles: Echoes of Time* (DS, USA `CFIE`) para analizar cómo fueron construidos (presupuesto de polígonos, UVs, tamaños de textura, rig, cadencia de animación) y calibrar con datos reales los assets CC0 del proyecto.

Primer objetivo concreto: **localizar y abrir en Blender el modelo de la Clavat mujer**.

### Contexto investigado (2026-11-17)
- El usuario tiene instalado **FFCCEOT-Recomp 0.3.1-alpha** vía Quiver Launcher en
  `C:\Users\alexa\Desktop\QuiverLauncher-win-Portable\Apps\FinalFantasyCrystalChroniclesEchoesOfTime-FFCCEOTRecomp\`.
- Es un **recomp** (recompilación estática ARM→C, GPL-3, repo `JonathanDC64/FFCCEOT-Recomp`), **no un decomp**: no trae código legible del juego ni assets convertidos. La ROM está en `data\game\cfie.nds` (128 MiB).
- Según `docs/RESEARCH.md` §2.2 del repo del recomp:
  - NitroFS tiene 42 archivos. Los assets 3D están en `coolres.rsb` (51,5 MiB, contenedor propio del motor *Pollux* de Square Enix).
  - Dentro hay **formatos NitroSystem G3D estándar**, casi todos sin comprimir: ~1.207 BMD0 (modelos), 99 BTX0 (texturas), 987 BCA0 (animación esquelética), 704 BTA0, 123 BTP0, 961 BMA0.
  - Videos: `movie/*.mods` (Mobiclip, decodificable con FFmpeg). Audio: `sound/*.sdat`.
  - **La lógica del juego corre a 30 Hz** (intervalo de 2 VBlanks, paso fijo sin delta time).
  - Hay ~500 nombres de clases C++ en la ROM (`COSM*` máquinas de estado, `CAI*` IA, `CCD*` colisión, `CEA*` eventos).
  - El repo incluye `game/config/cfie/functions.txt` (~16k funciones con dirección/tamaño; algunas con nombre de SDK).

## 2. Reglas de Negocio / Reglas del Estudio
- **RN-01 (Aislamiento legal)**: Ningún dato extraído de la ROM (binarios, `.glb`, `.png`, `.dae`) entra al repositorio `clone-ffcc`. Todo el material extraído vive en `E:\ffcc-ref\` (fuera del repo). Se respeta la Política de Recursos de `docs/contexto_proyecto.md` §1.
- **RN-02 (Solo conclusiones al repo)**: Al repo solo se suben conclusiones escritas y mediciones (números, proporciones, observaciones) en `docs/referencia_ffcc_eot.md`, más los scripts de herramientas que **no contienen datos del juego**.
- **RN-03 (Copia propia)**: Solo se trabaja con la ROM del usuario, verificada por SHA-1 `1df23d5a3a655bdd587c360b581202931d0f66e1` (USA).
- **RN-04 (Austeridad de tokens)**: Los scripts emiten resúmenes (conteos, índices CSV, hojas de miniaturas), nunca volcados binarios ni listados masivos en terminal.
- **RN-05 (Disco rápido)**: La ROM se copia una sola vez a `E:\ffcc-ref\rom\`; nunca se trabaja directamente sobre la carpeta del launcher (disco lento, ~2,5 min por listado).
- **RN-06 (Clean CLI)**: Cada fase se ejecuta con un único comando corto (`.\ffcc-ref.cmd <fase>`).

## 3. Escenarios y Criterios de Aceptación

### Escenario 1: Extracción del sistema de archivos
- **Dado** que la ROM del usuario existe y su SHA-1 coincide
- **Cuando** ejecuto `.\ffcc-ref.cmd extract`
- **Entonces** `E:\ffcc-ref\nitrofs\` contiene los 42 archivos de NitroFS, incluido `coolres.rsb`.

### Escenario 2: Separación del contenedor `coolres.rsb`
- **Dado** `coolres.rsb` extraído
- **Cuando** ejecuto `.\ffcc-ref.cmd carve`
- **Entonces** `E:\ffcc-ref\g3d\` contiene archivos individuales `.nsbmd/.nsbtx/.nsbca/.nsbta/.nsbtp/.nsbma`, con conteos aproximados a los documentados (±5%), y un `index.csv` (offset, tipo, tamaño, nombre interno si existe).

### Escenario 3: Conversión a formatos abiertos
- **Dado** los archivos G3D separados
- **Cuando** ejecuto `.\ffcc-ref.cmd convert`
- **Entonces** apicula genera `.dae`/`.glb` + `.png` en `E:\ffcc-ref\converted\`, y un reporte con éxitos/fallos por archivo.

### Escenario 4: Localización de la Clavat mujer
- **Dado** los modelos convertidos
- **Cuando** ejecuto `.\ffcc-ref.cmd thumbs`
- **Entonces** se generan hojas de miniaturas (≈100 modelos por imagen, con su índice) y se identifica visualmente el modelo de la Clavat mujer y sus animaciones asociadas.

### Escenario 5: Estudio y documentación
- **Dado** el modelo identificado
- **Cuando** se importa en Blender (MCP `blender`)
- **Entonces** `docs/referencia_ffcc_eot.md` documenta: polígonos/vértices, número de huesos, tamaño y formato de texturas, materiales, número y duración de animaciones, altura relativa (proporción chibi) y lecciones aplicables a KayKit/Durazno.

## 4. Casos Borde y Manejo de Errores
- **SHA-1 no coincide** (ROM EUR `18f7004f…` u otra): abortar con mensaje claro; la EUR se podría soportar más adelante.
- **Firmas falsas positivas** en `coolres.rsb` (bytes `BMD0` dentro de otros datos): validar cabecera G3D (BOM `0xFEFF`, tamaño coherente y dentro del archivo) antes de cortar.
- **Bloques comprimidos** (minoría según RESEARCH.md): detectar LZ10/LZ11 y descomprimir; si falla, registrarlo en el reporte y continuar.
- **Texturas separadas del modelo**: si un BMD0 no trae texturas, intentar emparejarlo con un BTX0 por nombre de material/textura; registrar los no emparejados.
- **apicula falla en un archivo**: registrar y continuar; no detener el lote.
- **Sin nombres en el contenedor**: identificación visual por miniaturas (Escenario 4).

## 5. Fuera de Alcance
- Usar assets de la ROM dentro de `game/` o distribuirlos.
- Decompilar o analizar el código del juego (`functions.txt`, `ffcc.pdb`): podría ser un spec futuro.
- Audio (`.sdat`) y videos (`.mods`).
- Soporte para la ROM EUR/JPN y la versión de Wii.
- Cambiar el tick del proyecto de 60 Hz a 30 Hz (ver Pregunta Abierta P4).

## 6. Preguntas Abiertas (responder al retomar)
- **P1**: ¿Ruta final de trabajo `E:\ffcc-ref\` o prefieres otra?
- **P2**: ¿Los scripts de herramientas (sin datos del juego) se versionan en el repo (`tools/ffcc-ref/`) o viven también fuera?
- **P3**: ¿Alcance del estudio después de la Clavat mujer? (otras tribus, enemigos, escenarios, UI).
- **P4**: Tras confirmar que el original corre a 30 Hz, ¿quieres revisar la decisión de 60 Hz de `contexto_proyecto.md` §2.2? (spec aparte).
