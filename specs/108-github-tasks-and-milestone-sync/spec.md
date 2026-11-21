# Especificación: Gestión de Planificación y Avances con GitHub Issues/Projects (SDD)

- **ID**: `108-github-tasks-and-milestone-sync`
- **Estado**: Completado
- **Fecha**: 2026-11-21

## 1. Objetivo y Resumen
Establecer un sistema gratuito, sin límites de volumen de tareas y compatible con agentes de IA para gestionar la planificación, hitos y avances de `clone-ffcc` en el repositorio `elalexoh/chronicle-sandbox` mediante **GitHub Milestones, GitHub Issues y GitHub Projects**.
Esta especificación incluye la definición del flujo operativo SDD-to-GitHub y una **prueba piloto real con el Primer Hito del proyecto**, documentado hasta el nivel de tareas atómicas.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Jerarquía de Planificación)**:
  - **Hito (Milestone)**: Representa un bloque del Vertical Slice (ej. *Hito 1: Aldea / Hub Jugable* o el primer hito activo definido).
  - **Spec / Feature (Issue Padre)**: Cada `specs/<NN-feature>/` activa se registra como Issue vinculado al Milestone correspondiente.
  - **Tarea Atómica (Sub-issue / Issue Hijo)**: Cada tarea de `tasks.md` se documenta como ítem atómico rastreable (con ID único `[NN-Txx]`, criterio de verificación y estado), enlazado al Issue padre y al Milestone.
- **RN-02 (Trazabilidad SDD <-> GitHub)**: Los archivos `spec.md`, `plan.md` y `tasks.md` en `specs/` permanecen como fuente técnica en Git. GitHub Issues/Projects refleja el estado vivo (`Todo`, `In Progress`, `Done`) para consulta visual y coordinación multi-sesión.
- **RN-03 (Operabilidad por Agentes de IA y Clean CLI)**: Toda consulta, creación o actualización hacia GitHub se realiza mediante la CLI oficial `gh` (o script corto del repositorio que la encapsule), manteniendo comandos auditables de una sola línea y cero credenciales en archivos del repo.
- **RN-04 (Idempotencia)**: La sincronización o creación de Milestones/Issues debe verificar existencia previa por título o identificador (`[NN-Txx]`) para evitar duplicados al re-ejecutar.
- **RN-05 (Etiquetado Estándar)**: Se utilizarán etiquetas consistentes para organización en GitHub Projects:
  - Nivel: `sdd:feature`, `sdd:task`
  - Capa/Área: `area:core`, `area:adapters`, `area:scenes`, `area:tooling`
- **RN-06 (Prueba Piloto del Primer Hito)**: Validar el flujo creando en GitHub el Milestone del Primer Hito del Vertical Slice junto con sus Features y Tareas Atómicas documentadas.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Creación y desglose del Primer Hito hasta tareas atómicas
- **Dado** que `gh` CLI está autenticado contra `elalexoh/chronicle-sandbox`
- **Cuando** se ejecuta la sincronización del Primer Hito definido en la planificación
- **Entonces** se crea (o actualiza) el Milestone en GitHub, los Issues padre de cada Feature/Spec y los Issues/sub-tareas atómicas con sus criterios de aceptación y etiquetas correspondientes.

### Escenario 2: Actualización de avance durante `sdd-implement`
- **Dado** una tarea atómica `[NN-Txx]` completada y verificada con `.\test.cmd` en verde
- **Cuando** el agente actualiza el progreso de la spec
- **Entonces** la tarea se marca `[x]` en `tasks.md` y el Issue correspondiente en GitHub se cierra (o pasa a `Done`) con referencia al resultado de pruebas.

### Escenario 3: Consulta rápida de estado al iniciar sesión (Austeridad de Tokens)
- **Dado** un agente que inicia una nueva sesión de trabajo
- **Cuando** consulta los hitos y tareas pendientes del proyecto
- **Entonces** obtiene la lista resumida de Milestones abiertos y sus próximas tareas atómicas en `Todo`/`In Progress` sin necesidad de leer historiales previos.

## 4. Casos Borde y Manejo de Errores
- **`gh` CLI no instalado o sin autenticar**: El sistema/agente debe detectar el fallo (`gh auth status`), informar explícitamente al usuario que instale/autentique `gh` (`gh auth login`) y detener la sincronización remota sin corromper los archivos locales `specs/`.
- **Sin conexión o rate-limit de GitHub API**: Los cambios se conservan en `tasks.md` local y se re-sincronizan en el siguiente turno con conexión aplicando idempotencia (RN-04).
- **Permisos insuficientes en GitHub Projects V2**: Si el token de `gh` no tiene scope `project`, se debe informar qué scope falta (`gh auth refresh -s project`) mientras Milestones e Issues continúan operando normalmente.

## 5. Fuera de Alcance (Out of Scope)
- Migrar o crear retrospectivamente issues individuales para las 107 specs históricas ya completadas (opcionalmente solo se referencia su estado base en la descripción del proyecto).
- Integración o sincronización con Jira, Linear o ClickUp en esta iteración.
- Cambios en la lógica de gameplay de Godot (`game/src/`).
