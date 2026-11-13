---
name: sdd-plan
description: >-
  Fase 2 de Spec-Driven Development (SDD): diseña la arquitectura técnica, contratos,
  mocks/fakes y estrategia de pruebas en `specs/<NN-feature>/plan.md` a partir de un `spec.md`.
---

# SDD Fase 2: Planificación Técnica (`sdd-plan`)

Esta skill traduce los requerimientos funcionales de `specs/<NN-feature>/spec.md` en un diseño técnico verificable en `specs/<NN-feature>/plan.md`.

## Prerrequisitos
- Existencia de `docs/contexto_proyecto.md`.
- Existencia de `specs/<NN-feature>/spec.md`.

## Procedimiento Paso a Paso

### 1. Análisis de Impacto en el Código
1. Revisa el código actual del proyecto para identificar qué clases, módulos, configuraciones o hooks se crearán o modificarán.
2. Diseña la separación entre lógica pura (fácilmente testeable con tests unitarios) e integraciones externas/motor (cubiertas mediante interfaces, mocks o adaptadores).

### 2. Generación de `specs/<NN-feature>/plan.md`
Crea `specs/<NN-feature>/plan.md` con la siguiente estructura:

```markdown
# Plan Técnico: <Título de la Funcionalidad>

- **Spec Asociada**: `specs/<NN-feature>/spec.md`
- **Fecha**: <YYYY-MM-DD>

## 1. Arquitectura y Diseño de Solución
Explicación del enfoque técnico, patrones utilizados y flujo de datos.

## 2. Archivos a Crear / Modificar
| Archivo | Acción (Crear/Modificar) | Responsabilidad |
| :--- | :--- | :--- |
| `path/to/file` | Crear | Descripción breve |

## 3. Contratos, Modelos e Interfaces
Definición de firmas, estructuras de datos, configuraciones o parches necesarios.

## 4. Estrategia de Pruebas y Mocks (Obligatorio)
- **Mocks / Fakes requeridos**: Qué dependencias se abstraen o simulan para aislar la lógica.
- **Casos de prueba unitarios**: Qué escenarios de `spec.md` se validarán automáticamente.
- **Verificación manual / integración**: Cómo comprobar el funcionamiento en el entorno destino.

## 5. Riesgos y Consideraciones Técnicas
Compatibilidad, rendimiento o limitaciones técnicas.
```

### 3. Siguiente Paso
Una vez generado `plan.md`, procede a desglosar las tareas ejecutables con `sdd-tasks` (`specs/<NN-feature>/tasks.md`).
