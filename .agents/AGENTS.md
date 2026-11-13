# Regla: Inicialización y Contexto del Proyecto

1. **Descubrimiento Inicial (`docs/contexto_proyecto.md`)**: Cada proyecto tiene su propia lógica, dominio, stack tecnológico y requerimientos. Al iniciar un proyecto nuevo (cuando no exista `docs/contexto_proyecto.md`), el agente DEBE preguntar al usuario sobre el objetivo del proyecto, las mecánicas/lógica de negocio, el stack técnico y la estrategia de pruebas antes de asumir tecnologías o escribir código.
2. **Base de Conocimiento Viva**: Toda decisión de arquitectura, stack, convenciones y estado general del proyecto se documenta y mantiene actualizada en `docs/contexto_proyecto.md`.

# Regla: Proceso y Estructura SDD (Spec-Driven Development)

1. **Flujo Obligatorio SDD**: Todo desarrollo debe realizarse siguiendo las fases y skills de SDD (`sdd-init` -> `sdd-specify` -> `sdd-plan` -> `sdd-tasks` -> `sdd-implement`). NO ejecutes cambios de código directamente sin planificación previa. En el primer turno de cada nueva funcionalidad, haz preguntas aclaratorias sobre los requisitos antes de elaborar la especificación y el plan.
2. **Convención de Nombres de Specs (No Preguntar Nombres)**: La carpeta de especificación en `specs/` se nombra automáticamente calculando el siguiente número incremental con formato de dos dígitos y descripción en kebab-case (ej. `specs/01-core-plugin-setup`, `specs/02-custom-items`). NO preguntar al usuario sobre la nomenclatura de la carpeta.
3. **Archivos Obligatorios**: Toda especificación dentro de `specs/<NN-feature>/` debe contar con:
   - `spec.md`: Requerimientos funcionales, reglas de negocio, casos borde y criterios de aceptación.
   - `plan.md`: Diseño técnico, arquitectura, archivos afectados y estrategia de verificación.
   - `tasks.md`: Lista secuencial de tareas atómicas con estado (`[ ]`, `[/]`, `[x]`).
4. **Pruebas y Mocks/Fakes Obligatorios**: Todo desarrollo debe incorporar las pruebas automatizadas y dobles de prueba (mocks/stubs/fakes) correspondientes al stack tecnológico definido en `docs/contexto_proyecto.md`, sin preguntar si deben agregarse.

# Regla: Comandos de Terminal Legibles para Humanos (Clean CLI)

1. **Una Sola Acción Legible por Comando**: Al usar `run_command`, NUNCA propongas bloques largos de varias líneas, variables de entorno encadenadas (`$env:...`), ni tuberías complejas difíciles de auditar visualmente.
2. **Uso de Alias / Scripts Cortos**: Encapsula rutas largas o configuraciones de entorno dentro de scripts cortos del proyecto (ej. `.\test.cmd`, `.\build.cmd`, `.\status.cmd`) para que el comando propuesto al usuario sea de una sola línea clara y autoexplicativa.

# Regla: Finalización de Sesión (Session Teardown)

Cuando el usuario indique finalizar la sesión (por ejemplo: "finaliza esta sesión", "terminamos la sesión"), el agente debe actuar de la siguiente forma:

1. **Resumen de Trabajo**: Proporcionar un resumen de las tareas completadas, archivos creados/modificados y estado de Git.
2. **Siguiente Comando (Prompt)**: Entregar de forma directa e independiente el comando SDD correspondiente para retomar el trabajo en la siguiente sesión (ej. `/sdd-implement en specs/<NN-feature>`).

# Regla: Prompt de Continuación Optimizado (Token-Saving)

Para maximizar el ahorro de tokens y garantizar la continuidad, el prompt generado para la siguiente sesión debe seguir este formato ultra-compacto y optimizado:

```text
Iniciamos nueva sesión de trabajo.
0. Resumen anterior: [Resumen ultra-compacto de cambios e hitos]
1. Leer base de conocimiento en `docs/contexto_proyecto.md` antes de responder.
2. Modo 'Austeridad de Tokens': Solo opera con la base de conocimiento cargada y el contexto inmediato. No busques historiales de chat previos ni infieras datos fuera del scope.
3. Siguiente paso: [Siguiente paso del TODO / Comando SDD sugerido]
4. Proceso Obligatorio SDD: Todo desarrollo debe hacerse usando obligatoriamente las herramientas y skills de SDD (planificación previa con specify, plan y tasks). NO ejecutes cambios directamente. En el primer turno, haz preguntas aclaratorias sobre los requisitos del siguiente paso antes de elaborar el plan.
```
