---
name: sdd-specify
description: >-
  Fase 1 de Spec-Driven Development (SDD): levanta requerimientos de una nueva funcionalidad,
  realiza preguntas aclaratorias y genera `specs/<NN-feature>/spec.md`. Úsese antes de planificar
  o programar cualquier nueva feature o cambio funcional.
---

# SDD Fase 1: Especificación Funcional (`sdd-specify`)

Esta skill transforma una idea o requerimiento del usuario en una especificación funcional completa y sin ambigüedades antes de diseñar o escribir código.

## Reglas Clave
1. **Verificar Contexto**: Asegúrate de haber leído `docs/contexto_proyecto.md`. Si no existe, ejecuta primero `sdd-init`.
2. **Preguntas Aclaratorias Primero**: En el primer turno de una nueva feature, identifica ambigüedades, casos borde o decisiones de diseño y pregunta al usuario antes de cerrar la especificación.
3. **Nomenclatura Automática (Sin Preguntar Nombre de Carpeta)**: Calcula automáticamente el siguiente número incremental de dos dígitos en `specs/` (ej. `specs/01-nombre-kebab`, `specs/02-otro-feature`).
4. **Rama Gitflow (`feature/<NN-feature>`)**: Tras definir `<NN-feature>` y antes de pasar a implementación, asegúrate de estar en la rama `feature/<NN-feature>` creada desde `development` con `.\gitflow.cmd feature start <NN-feature>`.

## Procedimiento Paso a Paso

### 1. Clarificación de Requerimientos
Analiza la solicitud del usuario e identifica:
- Flujo principal esperado (inputs, acciones, outputs).
- Casos límite o condiciones de error.
- Interacción con sistemas o componentes existentes del proyecto.
Si falta información crítica, haz preguntas concretas al usuario.

### 2. Creación de `specs/<NN-feature>/spec.md`
Con los requerimientos claros, genera `specs/<NN-feature>/spec.md` con esta plantilla:

```markdown
# Especificación: <Título de la Funcionalidad>

- **ID**: `<NN-feature>`
- **Estado**: Borrador | Aprobado
- **Fecha**: <YYYY-MM-DD>

## 1. Objetivo y Resumen
Descripción clara de qué hace la funcionalidad y por qué es necesaria.

## 2. Reglas de Negocio / Mecánicas
- **RN-01**: ...
- **RN-02**: ...

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: <Nombre>
- **Dado** ...
- **Cuando** ...
- **Entonces** ...

## 4. Casos Borde y Manejo de Errores
- Qué ocurre ante entradas inválidas, estados nulos o fallos externos.

## 5. Fuera de Alcance (Out of Scope)
- Qué NO incluye esta iteración.
```

### 3. Siguiente Paso
Presenta el resumen de `spec.md` al usuario para confirmar y pasar a `sdd-plan` (`specs/<NN-feature>/plan.md`).
