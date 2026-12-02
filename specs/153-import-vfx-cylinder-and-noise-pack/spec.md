# Especificación: Importación de Modelo Cilindro VFX y LeLu's Noise Pack

- **ID**: `153-import-vfx-cylinder-and-noise-pack`
- **Estado**: Completado
- **Fecha**: 2026-12-02

## 1. Objetivo y Resumen
Importar el modelo 3D `sm_cylinder.obj` y el paquete de texturas de ruido `LeLu's Noise Pack` dentro de la estructura de recursos del proyecto Godot (`game/assets/`) para habilitar el desarrollo manual de shaders y efectos visuales (VFX) por parte del usuario.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Ubicación del Modelo)**: El archivo `sm_cylinder.obj` desde `D:\Frederick\Documentos Respaldo\Blender Projects\sm_cylinder.obj` debe copiarse en `game/assets/models/vfx/sm_cylinder.obj`.
- **RN-02 (Ubicación del Pack de Texturas)**: Las texturas de `D:\Frederick\Documentos Respaldo\Blender Projects\Godot Resources\LeLu's Noise Pack` deben copiarse en `game/assets/textures/noise/lelu_noise_pack/`, preservando la estructura de subcarpetas si existiera.
- **RN-03 (Filtrado de Archivos de Textura)**: Solo se copian archivos con extensiones de textura soportadas (`.png`, `.tga`, `.exr`, `.jpg`), excluyendo archivos de texto o metadatos no gráficos (ej. `.txt`).
- **RN-04 (Configuración Manual en Editor)**: No se generan ni alteran archivos `.import` personalizados ni shaders/escenas en esta iteración; el usuario realizará los ajustes de importación y configuración de shaders manualmente desde el editor de Godot.
- **RN-05 (Verificación Headless)**: Debe existir una prueba automatizada en `game/tests/unit/` ejecutada por `.\test.cmd` que verifique la existencia en disco (`FileAccess` / `DirAccess` en `res://assets/...`) del modelo y de las texturas importadas.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Modelo `sm_cylinder.obj` disponible en ruta VFX
- **Dado** el archivo fuente `D:\Frederick\Documentos Respaldo\Blender Projects\sm_cylinder.obj`
- **Cuando** se completa la importación de recursos
- **Entonces** existe `res://assets/models/vfx/sm_cylinder.obj` con contenido válido no vacío.

### Escenario 2: Texturas de `LeLu's Noise Pack` disponibles en ruta de ruido
- **Dado** el directorio fuente `D:\Frederick\Documentos Respaldo\Blender Projects\Godot Resources\LeLu's Noise Pack` con 49 archivos de textura (37 `.png` y 12 `.jpg`) y 1 `.txt`
- **Cuando** se completa la importación filtrada
- **Entonces** existen exactamente las 49 texturas en `res://assets/textures/noise/lelu_noise_pack/` y no se copia el archivo `.txt`.

### Escenario 3: Suite de pruebas headless en verde
- **Dado** el proyecto con los assets copiados y el test unitario de verificación
- **Cuando** se ejecuta `.\test.cmd`
- **Entonces** todas las pruebas pasan sin errores ni regresiones.

## 4. Casos Borde y Manejo de Errores
- **Directorios destino inexistentes**: Crear `game/assets/models/vfx/` y `game/assets/textures/noise/lelu_noise_pack/` automáticamente si no existen.
- **Archivos no-textura en origen**: Ignorar `.txt` u otros formatos fuera de `{.png, .tga, .exr, .jpg}`.
- **Modo Headless sin `.import`**: En headless sin editor previo, `ResourceLoader.load()` sobre assets recién copiados puede requerir `.import` generado por el editor; por ello la prueba automatizada valida existencia y tamaño > 0 vía `FileAccess`/`DirAccess` sin depender de `.import` pre-generado.

## 5. Fuera de Alcance (Out of Scope)
- Configuración de `.import` de Godot (Nearest, Repeat, Mipmaps, Compress).
- Creación de `.gdshader`, materiales (`.tres`) o escenas de prueba.
- Ejecución de `godot --import` para generar cachés `.godot/imported/`.
