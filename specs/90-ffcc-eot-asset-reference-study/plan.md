# Plan Técnico: Estudio de Referencia de Assets de FFCC Echoes of Time

- **Spec**: `specs/90-ffcc-eot-asset-reference-study/spec.md`
- **Estado**: Borrador (pausado)

## 1. Arquitectura General

Herramienta de línea de comandos **externa al juego Godot**. No toca `game/src/core/` ni `game/src/adapters/`.

```mermaid
flowchart LR
    ROM["cfie.nds (copia en E:/ffcc-ref/rom)"] -->|"ndstool / ndspy"| FS["nitrofs/ (42 archivos)"]
    FS -->|"carve.py (firmas G3D)"| G3D["g3d/*.nsbmd .nsbtx .nsbca ..."]
    G3D -->|"apicula convert"| CONV["converted/*.dae/.glb + .png"]
    CONV -->|"thumbs.py (Blender headless)"| SHEETS["thumbs/sheet_NN.png"]
    SHEETS -->|"revisión visual"| PICK["Clavat mujer identificada"]
    PICK -->|"Blender MCP"| DOC["docs/referencia_ffcc_eot.md"]
```

## 2. Estructura de Carpetas

### Fuera del repo (datos del juego; nunca versionar)
```text
E:\ffcc-ref\
├── rom\cfie.nds          # copia verificada por SHA-1
├── nitrofs\              # extracción de NitroFS (coolres.rsb, movie/, sound/...)
├── g3d\                  # bloques G3D cortados + index.csv
├── converted\            # salida de apicula (.dae/.glb + .png)
├── thumbs\               # hojas de miniaturas
└── reports\              # carve_report.txt, convert_report.txt
```

### Dentro del repo (solo herramientas, sin datos del juego; sujeto a P2)
```text
clone-ffcc\
├── ffcc-ref.cmd                      # punto de entrada Clean CLI: .\ffcc-ref.cmd <fase>
├── tools\ffcc-ref\
│   ├── config.py                     # rutas (ROM origen, E:\ffcc-ref), SHA-1 esperado
│   ├── extract.py                    # copia + verifica SHA-1 + extrae NitroFS (ndspy)
│   ├── carve.py                      # escanea coolres.rsb y corta bloques G3D
│   ├── g3d_header.py                 # parser puro de cabecera G3D (testeable)
│   ├── convert.py                    # llama a apicula por lote, genera reporte
│   ├── thumbs.py                     # render de miniaturas con Blender headless
│   └── tests\
│       ├── fakes.py                  # generador de contenedores sintéticos falsos
│       └── test_carve.py             # pruebas unitarias del cortador
└── docs\referencia_ffcc_eot.md       # conclusiones del estudio (sin datos binarios)
```
`.gitignore`: añadir `ffcc-ref-out/`, `*.nds`, `*.nsb*`, `*.rsb` como protección extra.

## 3. Dependencias Externas
| Herramienta | Uso | Licencia | Instalación |
|---|---|---|---|
| Python 3.11+ | scripts | PSF | ya disponible / `winget` |
| `ndspy` | leer ROM y NitroFS (y LZ10/LZ11) | GPL-3 | `pip install ndspy` |
| apicula | convertir BMD0/BTX0/BCA0 → `.dae`/`.glb` | 0BSD | binario de releases de GitHub (`scurest/apicula`) |
| Blender 4.x | miniaturas headless + estudio (MCP `blender`) | GPL | ya disponible (MCP) |

## 4. Diseño del Cortador (`carve.py` + `g3d_header.py`)
Cabecera común NitroSystem G3D (16 bytes):

| Offset | Tamaño | Campo |
|---|---|---|
| 0x00 | 4 | Magic: `BMD0`, `BTX0`, `BCA0`, `BTA0`, `BTP0`, `BMA0` |
| 0x04 | 2 | BOM `0xFEFF` (little-endian) |
| 0x06 | 2 | Versión |
| 0x08 | 4 | Tamaño total del archivo |
| 0x0C | 2 | Tamaño de cabecera (`0x10`) |
| 0x0E | 2 | Número de bloques |

Algoritmo:
1. Escaneo lineal de `coolres.rsb` buscando los 6 magics.
2. Validar: BOM == `0xFEFF`, header size == `0x10`, `offset + size <= len(file)`, número de bloques entre 1 y 8.
3. Si es válido: cortar `[offset, offset+size)` → `g3d/<idx>_<tipo>.<ext>`, avanzar al final del bloque.
4. Intentar leer nombres internos (diccionario de nombres del primer bloque, p. ej. `MDL0`/`TEX0`) para el `index.csv`.
5. Detectar bloques comprimidos LZ (byte `0x10`/`0x11` + tamaño) que precedan un magic y descomprimir con `ndspy.lz10/lz11`.
6. Tras el escaneo, estudiar la tabla de cabecera del `.rsb` (si existe) para recuperar nombres o agrupación (opcional, solo si aporta).

## 5. Estrategia de Pruebas (Mocks/Fakes)
- **Fake**: `fakes.py` construye en memoria un `.rsb` sintético con bytes basura + 3 bloques G3D falsos válidos + 2 firmas falsas (magic sin BOM; tamaño fuera de rango) + 1 bloque comprimido LZ10. **No usa datos del juego.**
- **`test_carve.py`** (pytest):
  - corta exactamente los 3 bloques válidos con tamaños correctos;
  - ignora las 2 firmas falsas;
  - descomprime el bloque LZ10;
  - `index.csv` tiene columnas y filas esperadas.
- **`g3d_header.py`** se prueba con cabeceras sintéticas (válidas/inválidas).
- Comando: `.\ffcc-ref.cmd test`.
- Verificación real (manual): conteos vs RESEARCH.md (±5%) y apertura de 3 modelos aleatorios en Blender.

## 6. Generación de Miniaturas (`thumbs.py`)
- Blender en modo background: importar cada `.dae`, encuadrar cámara ortográfica frontal, render 128×128 con Workbench, componer hojas de 10×10 con el índice impreso.
- Salida: ~12 hojas para ~1.207 modelos. Revisar las imágenes con `read_file` (~1–2k tokens cada una).

## 7. Plantilla de `docs/referencia_ffcc_eot.md`
Por cada asset estudiado: índice/nombre interno, vértices/triángulos, huesos, materiales, texturas (tamaño, formato/paleta), animaciones (número, frames, fps), altura en unidades y proporción cabeza/cuerpo, observaciones y **cómo aplicarlo** a nuestro pipeline (KayKit/Durazno, shader `retro_nds`).

## 8. Riesgos
| Riesgo | Mitigación |
|---|---|
| `coolres.rsb` con datos cifrados o comprimidos de forma no estándar | RESEARCH.md indica "mostly uncompressed"; si falla, analizar la cabecera del `.rsb` (sesión extra) |
| Modelo con texturas en BTX0 separado | emparejar por nombres de textura en `TEX0` |
| apicula no soporta alguna variante | registrar y continuar; revisar issues de apicula |
| Disco del launcher lento | copiar la ROM una sola vez (RN-05) |

## 9. Estimación
| Sesión | Fases | Peso de tokens |
|---|---|---|
| 1 | T01–T08 (setup, extracción, cortador + tests) | Bajo |
| 2 | T09–T11 (conversión, miniaturas, localizar la Clavat mujer) | Bajo-medio |
| 3 | T12–T14 (estudio en Blender + documentación) | Medio |
