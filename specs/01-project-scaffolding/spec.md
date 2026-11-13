# Especificación: Scaffolding Inicial del Proyecto Godot 4

- **ID**: `01-project-scaffolding`
- **Estado**: Completado
- **Fecha**: 2026-10-25

## 1. Objetivo y Resumen
Establecer la estructura base del proyecto en **Godot 4.x** dentro del directorio `game/`, aplicando una arquitectura limpia que separe la lógica pura del dominio (`src/core/`) de los adaptadores y nodos del motor (`src/adapters/`, `src/scenes/`), junto con la configuración del framework de pruebas unitarias **GUT (Godot Unit Test)** y los scripts cortos de línea de comandos (`status.cmd` y `test.cmd`) con resolución automática y configurable del ejecutable de Godot.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Separación Core / Motor)**: Toda clase en `game/src/core/` debe heredar de `RefCounted` o `Resource` y no depender directamente de nodos activos en el `SceneTree` (ej. `Node3D`, `CharacterBody3D`), permitiendo su instanciación directa en tests unitarios.
- **RN-02 (Uso Obligatorio de Contratos y Fakes)**: La comunicación entre la lógica de dominio (`src/core/`) y el motor (`src/adapters/`) debe realizarse a través de contratos/puertos verificables mediante dobles de prueba (`Fake`/`Mock`) ubicados en `game/tests/fakes/`.
- **RN-03 (Ejecución Headless y Clean CLI)**: Los scripts `status.cmd` y `test.cmd` en la raíz del repositorio deben resolver el ejecutable de Godot 4 buscando primero en un archivo de configuración local opcional (`.godot_path`), luego en el `PATH` del sistema y finalmente en rutas comunes de Windows, ejecutando las pruebas en una sola línea legible.
- **RN-04 (Validación de Arranque del Scaffolding)**: El scaffolding debe incluir un módulo base de verificación de arquitectura en `src/core/` (ej. `GameBootstrap` / `EngineClockPort`) con su respectivo `Fake` y suite de pruebas unitarias en `game/tests/unit/` para validar que el pipeline de testing funciona de punta a punta.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Estructura del proyecto Godot 4 válida
- **Dado** el repositorio inicializado con `01-project-scaffolding`
- **Cuando** se inspecciona el directorio `game/`
- **Entonces** existe un archivo `game/project.godot` válido para Godot 4.x y los directorios `src/core/`, `src/adapters/`, `src/scenes/`, `assets/`, `tests/unit/` y `tests/fakes/`.

### Escenario 2: Ejecución de pruebas unitarias con Fakes
- **Dado** el módulo base del dominio en `game/src/core/` y su doble de prueba en `game/tests/fakes/`
- **Cuando** se ejecuta `.\test.cmd` desde la raíz del proyecto
- **Entonces** el runner ejecuta la suite de pruebas unitarias en modo headless y reporta todos los casos exitosos sin requerir interfaz gráfica.

### Escenario 3: Diagnóstico de entorno con `status.cmd`
- **Dado** que el usuario ejecuta `.\status.cmd`
- **Cuando** el script verifica el entorno local
- **Entonces** informa de manera clara si el ejecutable de Godot 4 fue detectado (por `.godot_path`, `PATH` o rutas comunes), la existencia de `game/project.godot` y el estado de Git.

### Escenario 4: Manejo claro cuando Godot no se encuentra
- **Dado** un sistema donde Godot 4 no está en `PATH`, ni en rutas comunes, ni configurado en `.godot_path`
- **Cuando** se ejecuta `.\test.cmd` o `.\status.cmd`
- **Entonces** el script muestra un mensaje de error claro indicando cómo definir la ruta del ejecutable en el archivo `.godot_path` y termina con código de salida distinto de cero en `test.cmd`.

## 4. Casos Borde y Manejo de Errores
- **Rutas con espacios en Windows**: Los scripts `test.cmd` y `status.cmd` deben manejar correctamente rutas de Godot con espacios (ej. `C:\Program Files\Godot\...`).
- **Ejecutable de Godot estándar vs consola**: En Windows, Godot suele distribuirse con un binario de consola (`*_console.exe`) y otro estándar (`.exe`). Los scripts deben priorizar el binario de consola cuando exista para capturar la salida estándar en CLI sin bloquear la terminal.
- **Archivos locales ignorados en Git**: El archivo `.godot_path` y la carpeta `.godot/` deben estar incluidos en `.gitignore` para no contaminar el control de versiones con configuraciones locales.

## 5. Fuera de Alcance (Out of Scope)
- Scripts en Python para extracción de ROM NDS (`tools/`), que se abordarán en una especificación posterior.
- Mecánicas jugables de combate, movimiento 3D o carga de modelos `.glb`, que tendrán sus propias especificaciones incrementales.
