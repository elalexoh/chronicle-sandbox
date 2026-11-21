# Tareas: Estudio de Referencia de Assets de FFCC Echoes of Time

- **Spec**: `specs/90-ffcc-eot-asset-reference-study/spec.md`
- **Plan**: `specs/90-ffcc-eot-asset-reference-study/plan.md`
- **Estado**: Pausado. Al retomar, responder primero las Preguntas Abiertas P1–P4 de `spec.md` §6.

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 0: Investigación (hecha)
- [x] **T00**: Identificar la instalación (FFCCEOT-Recomp 0.3.1-alpha, ROM `data\game\cfie.nds`), confirmar que es un recomp y no un decomp, y leer `docs/RESEARCH.md` del repo (formatos G3D dentro de `coolres.rsb`, lógica a 30 Hz).

## Fase 1: Preparación, Contratos y Fakes (Sesión 1)
- [ ] **T01**: Responder P1–P4 y actualizar `spec.md` a "Aprobado".
- [ ] **T02**: Crear `E:\ffcc-ref\` con subcarpetas (`rom`, `nitrofs`, `g3d`, `converted`, `thumbs`, `reports`) y añadir protecciones a `.gitignore` (`*.nds`, `*.nsb*`, `*.rsb`).
- [ ] **T03**: Instalar dependencias: `pip install ndspy pytest`, descargar apicula a `E:\ffcc-ref\bin\`. Verificar con `apicula --version`.
- [ ] **T04**: Crear `ffcc-ref.cmd` (fases: `extract`, `carve`, `convert`, `thumbs`, `test`) y `tools/ffcc-ref/config.py`.
- [ ] **T05**: Crear `tools/ffcc-ref/tests/fakes.py` (contenedor sintético con bloques válidos, firmas falsas y un bloque LZ10).

## Fase 2: Implementación (Sesiones 1–2)
- [ ] **T06**: `extract.py`: copiar la ROM a `E:\ffcc-ref\rom\`, verificar SHA-1 (RN-03) y extraer NitroFS. Verificar: 42 archivos y `coolres.rsb` de ~51,5 MiB.
- [ ] **T07**: `g3d_header.py` + `carve.py`: escaneo, validación de cabecera, corte, LZ y `index.csv`.
- [ ] **T08**: `tests/test_carve.py`: pruebas del cortador contra el fake. `.\ffcc-ref.cmd test` en verde.
- [ ] **T09**: Ejecutar `carve` sobre la ROM real; comparar conteos con RESEARCH.md (±5%) y guardar `reports/carve_report.txt`.
- [ ] **T10**: `convert.py`: lote con apicula → `converted/` + `reports/convert_report.txt`. Abrir 3 modelos aleatorios en Blender para validar.
- [ ] **T11**: `thumbs.py`: hojas de miniaturas 10×10; revisarlas e **identificar la Clavat mujer** (y anotar el índice de sus animaciones BCA0).

## Fase 3: Estudio y Documentación (Sesión 3)
- [ ] **T12**: Importar la Clavat mujer en Blender (MCP) con texturas y animaciones; medir polígonos, huesos, texturas, animaciones y proporciones.
- [ ] **T13**: Crear `docs/referencia_ffcc_eot.md` con las mediciones y lecciones aplicables (sin datos binarios, RN-02).
- [ ] **T14**: Actualizar `docs/contexto_proyecto.md` (Matriz Canónica: herramienta `tools/ffcc-ref/`, doc de referencia y la nota de 30 Hz) y revisar con `godot-code-review` que `game/` no se tocó.
