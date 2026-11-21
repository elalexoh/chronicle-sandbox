---
name: sdd-init
description: >-
  Inicializa la base de conocimiento del proyecto (`docs/contexto_proyecto.md`) para el flujo
  Spec-Driven Development (SDD). Úsese al iniciar un proyecto nuevo o cuando no exista
  `docs/contexto_proyecto.md`, solicitando primero al usuario la lógica, requerimientos y stack.
---

# SDD Fase 0: Inicialización del Proyecto (`sdd-init`)

Esta skill establece la base de conocimiento inicial de cualquier proyecto bajo la metodología **Spec-Driven Development (SDD)**.

## Cuándo Usar
- Cuando el proyecto no tiene aún el archivo `docs/contexto_proyecto.md`.
- Cuando el usuario solicita iniciar un nuevo proyecto o redefinir su alcance y stack técnico.

## Procedimiento Paso a Paso

### 1. Entrevista de Descubrimiento (No Asumir)
Antes de crear `docs/contexto_proyecto.md` o proponer código:
1. Revisa si hay archivos existentes en el repositorio para entender qué hay configurado.
2. Formula preguntas claras y concisas al usuario para definir:
   - **Propósito y Lógica Principal**: ¿Qué problema resuelve el proyecto o qué mecánicas/funcionalidades principales tendrá?
   - **Stack Tecnológico y Entorno**: Lenguaje, framework, librerías base (ej. C#/.NET + BepInEx + Harmony, Node/TypeScript, Python, etc.).
   - **Estrategia de Pruebas y Mocks**: Framework de testing unitario/integración y enfoque de aislamiento (mocks/fakes/stubs).
   - **Restricciones o Convenciones**: Reglas de arquitectura, compatibilidad o empaquetado.

### 2. Generación de `docs/contexto_proyecto.md`
Una vez respondidas las preguntas del usuario, crea o actualiza `docs/contexto_proyecto.md` con la siguiente estructura:

```markdown
# Contexto del Proyecto: <Nombre del Proyecto>

## 1. Visión y Lógica de Negocio / Dominio
- Resumen ejecutivo y reglas principales del dominio.

## 2. Stack Tecnológico y Dependencias
- Lenguaje / Runtime:
- Frameworks / Librerías clave:
- Herramientas de compilación / empaquetado:

## 3. Arquitectura y Estructura de Carpetas
- Organización de módulos, capas y responsabilidades.

## 4. Matriz Canónica de Navegación Rápida (Grafo de Módulos O(1))
- Tabla de subsistemas mapeando directamente cada módulo con su ruta canónica (Core, Adaptadores, Puertos y Tests) para acceso inmediato sin búsquedas en disco.

## 5. Estrategia de Testing y Mocks
- Framework de pruebas:
- Convención de mocks / dobles de prueba:

## 6. Historial de Especificaciones (`specs/`)
- Lista de features especificadas e implementadas (`01-...`, `02-...`).
```

### 3. Transición a la Primera Especificación
Una vez creado `docs/contexto_proyecto.md`, invita al usuario a definir la primera feature con `sdd-specify` (que creará `specs/01-<feature>/spec.md`).
