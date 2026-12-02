# Regla: Inicialización y Contexto del Proyecto

1. **Descubrimiento Inicial (`docs/contexto_proyecto.md`)**: Cada proyecto tiene su propia lógica, dominio, stack tecnológico y requerimientos. Al iniciar un proyecto nuevo (cuando no exista `docs/contexto_proyecto.md`), el agente DEBE preguntar al usuario sobre el objetivo del proyecto, las mecánicas/lógica de negocio, el stack técnico y la estrategia de pruebas antes de asumir tecnologías o escribir código.
2. **Base de Conocimiento Viva**: Toda decisión de arquitectura, stack, convenciones y estado general del proyecto se documenta y mantiene actualizada en `docs/contexto_proyecto.md`.
3. **Matriz Canónica y Grafo de Módulos Obligatorio (Zero-Search Architecture)**: Toda base de conocimiento `docs/contexto_proyecto.md` DEBE incluir y mantener actualizada una Matriz Canónica / Grafo de Módulos que mapee directamente cada subsistema con sus rutas exactas de Core, Adaptadores/Vistas y Tests. Queda prohibido hacer búsquedas dinámicas a ciegas en terminal (`grep`, `Select-String`, recorridos recursivos) para ubicar código ya documentado: el agente debe consultar la matriz para acceso directo $O(1)$ y actualizarla al añadir nuevas funcionalidades en SDD.

# Regla: Proceso y Estructura SDD (Spec-Driven Development)

1. **Flujo Obligatorio SDD**: Todo desarrollo debe realizarse siguiendo las fases y skills de SDD (`sdd-init` -> `sdd-specify` -> `sdd-plan` -> `sdd-tasks` -> `sdd-implement`). NO ejecutes cambios de código directamente sin planificación previa. En el primer turno de cada nueva funcionalidad, haz preguntas aclaratorias sobre los requisitos antes de elaborar la especificación y el plan.
2. **Convención de Nombres de Specs (No Preguntar Nombres)**: La carpeta de especificación en `specs/` se nombra automáticamente calculando el siguiente número incremental con formato de dos dígitos y descripción en kebab-case (ej. `specs/01-core-plugin-setup`, `specs/02-custom-items`). NO preguntar al usuario sobre la nomenclatura de la carpeta.
3. **Archivos Obligatorios**: Toda especificación dentro de `specs/<NN-feature>/` debe contar con:
   - `spec.md`: Requerimientos funcionales, reglas de negocio, casos borde y criterios de aceptación.
   - `plan.md`: Diseño técnico, arquitectura, archivos afectados y estrategia de verificación.
   - `tasks.md`: Lista secuencial de tareas atómicas con estado (`[ ]`, `[/]`, `[x]`).
4. **Pruebas y Mocks/Fakes Obligatorios**: Todo desarrollo debe incorporar las pruebas automatizadas y dobles de prueba (mocks/stubs/fakes) correspondientes al stack tecnológico definido en `docs/contexto_proyecto.md`, sin preguntar si deben agregarse.

# Regla: Comportamiento y Mecánicas Agnósticas a la Escena (Scene-Agnostic Gameplay Architecture)

1. **Invariabilidad de Mecánicas entre Escenas**: El comportamiento del personaje, sus físicas (movimiento, salto determinista), combate melee, magia, canalización de Target Ring, gestión de inventario, atajos, configuraciones de teclado/ratón/gamepad y menús DEBEN ser 100% agnósticos a la escena donde se encuentre.
2. **Prohibición de Lógica de Personaje Fragmentada**: Queda estrictamente prohibido duplicar, cablear ad-hoc o reimplementar el bucle de entrada, físicas o magia dentro de scripts individuales de escenas (`main.gd`, `forest_level.gd`, aldea o mazmorras). Toda escena debe delegar el ciclo del jugador en adaptadores y orquestadores universales compartidos para garantizar paridad 1:1 inmediata.

# Regla: Prioridad de Accesibilidad para Game Design en Editor (Editor-First & Designer-Friendly Architecture)

1. **Exposición Obligatoria en el Inspector (`@export`)**: Toda variable estética, parámetro de ajuste fino (tuning), color, velocidad, umbral, densidad o selección de presets DEBE exponerse como `@export` tipado en los adaptadores y controladores de nivel. El Game Designer / Level Designer que no programa debe contar con autonomía total para ajustar la experiencia sin editar código.
2. **Organización Estructurada en el Inspector**: Agrupar parámetros relacionados mediante `@export_group`, `@export_subgroup`, `@export_range`, `@export_enum` y selectores de color descriptivos para mantener el panel de propiedades limpio, legible e intuitivo.
3. **Modo `@tool` / Live Preview Responsivo**: Los adaptadores visuales y de nivel deben implementar modo `@tool` y setters reactivos que apliquen inmediatamente los cambios de color, material, luz y entorno directamente en el editor 3D de Godot, protegiendo los ciclos de física con `if not Engine.is_editor_hint():`.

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

# Regla: Paridad Blender-Godot en Modelos y Animaciones (Model-First, No Remapeo por Código)

1. **Ajustes en el Modelo, No por Programación**: Todo ajuste de escala, orientación, pivote, altura al suelo o *rest pose* de modelos 3D y animaciones DEBE hacerse directamente en el archivo fuente/Blender y exportarse limpio a Godot. Queda prohibido compensar desajustes de modelos o esqueletos mediante remapeos/parches en código GDScript, salvo que el usuario lo autorice explícitamente.
2. **Paridad 1:1 Blender <-> Godot**: Los archivos `.fbx`/`.glb` de mallas y de animaciones deben compartir exactamente la misma *rest pose* y escala para que se comporten y se vean idénticos tanto en Blender como en Godot.

# Regla: Flujo Gitflow Workflow Integrado con SDD

1. **Ramas Permanentes Protegidas**: `main` (hitos estables/releases) y `development` (integración continua). Queda prohibido implementar funcionalidades directamente sobre `main` o `development`.
2. **1 Rama `feature/<NN-feature>` por Spec SDD**: Al iniciar una nueva especificación (`sdd-specify`), crear y trabajar en `feature/<NN-feature>` desde `development` ejecutando `.\gitflow.cmd feature start <NN-feature>`.
3. **Cierre con Compuerta de Pruebas (`--no-ff`)**: Al finalizar `sdd-implement` (con todos los cambios commiteados), cerrar la rama ejecutando `.\gitflow.cmd feature finish <NN-feature>`. El script ejecuta `.\test.cmd`, realiza `git merge --no-ff` a `development` y elimina la rama local.
4. **Releases y Hotfixes**:
   - Estabilización de hito: `.\gitflow.cmd release start <version>` y `.\gitflow.cmd release finish <version>` (merge `--no-ff` a `main` + tag `v<version>` + back-merge a `development`).
   - Corrección urgente en `main`: `.\gitflow.cmd hotfix start <slug>` y `.\gitflow.cmd hotfix finish <slug>` (merge `--no-ff` a `main` + back-merge a `development`).
