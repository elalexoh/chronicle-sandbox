---
name: godot-headless-and-gdscript
description: >-
  Estándares de ingeniería en GDScript 2.0 (Godot 4.7+), tipado estático estricto, arquitectura
  limpia Core (`RefCounted`) vs Adaptadores (`Node3D`), gestión de recursos y flujo de validación
  en modo headless (`.\test.cmd`). Úsese al diseñar o implementar cualquier script `.gd`.
---

# Skill: GDScript 2.0 y Flujo Headless en Godot 4.7 (`godot-headless-and-gdscript`)

Esta skill define las reglas técnicas inspiradas en `vl4dt/godot-skills` y `jwynia/agent-skills` para escribir código GDScript 2.0 limpio, determinista y 100% compatible con ejecución headless en Godot 4.x.

## 1. Estándares de Tipado Estático (GDScript 2.0)
1. **Tipado Explícito Obligatorio**:
   - Todas las variables de clase, constantes, parámetros de función y valores de retorno DEBEN declarar su tipo explícitamente (`var _speed: float = 0.0`, `func compute(delta: float) -> Vector3:`).
   - En variables locales, usar inferencia tipada `:=` siempre que el tipo sea evidente (`var offset := Vector3.ZERO`), o tipo explícito cuando provenga de variantes/diccionarios.
2. **Prohibición de `Variant` Implícito**:
   - Evitar métodos sin retorno tipado (`-> void` es obligatorio cuando no retorna valor).
   - Usar `Array[Tipo]` tipado siempre que sea posible.

## 2. Arquitectura Limpia: `src/core/` vs `src/adapters/`
1. **Regla de Oro de `game/src/core/`**:
   - Todas las clases de `src/core/` heredan de `RefCounted` o `Resource`.
   - **PROHIBIDO** usar en `src/core/`: `Node`, `Node3D`, `CharacterBody3D`, `Area3D`, `SceneTree`, `Input`, `Engine.get_main_loop()`, `get_node()`, `$Ruta` o `await get_tree()`.
   - Toda comunicación con el motor entra o sale mediante puertos (`*Port` en `src/core/`) inyectados por constructor o método `setup()`.
2. **Responsabilidad de `game/src/adapters/`**:
   - Los adaptadores heredan de nodos de Godot (`CharacterBody3D`, `Node3D`, `CanvasLayer`, etc.) o implementan un `*Port`.
   - Construyen o conectan nodos hijos de forma programática o segura, delegando toda decisión matemática/lógica a su contraparte `*Core`.

## 3. Gestión de Recursos y Ejecución Headless (`.\test.cmd`)
1. **Carga Defensiva en Headless**:
   - Al cargar modelos `.glb`/`.gltf` o texturas externas en un adaptador, verificar siempre `ResourceLoader.exists(path)` y proveer un fallback procedural/geométrico para que las pruebas unitarias corran sin depender de la caché `.godot/imported/` del editor gráfico.
2. **Ciclo de Vida y Memoria**:
   - Las clases `RefCounted` (incluyendo Core y Fakes) se liberan automáticamente al salir de alcance; evitar referencias circulares entre dos `RefCounted`.
   - Si un test instancia un `Node`, debe liberarlo al finalizar (`free()` o `queue_free()`).
3. **Clean CLI**:
   - Ejecutar siempre las pruebas mediante `.\test.cmd` y verificar estado con `.\status.cmd`. Nunca encadenar comandos largos de PowerShell.
