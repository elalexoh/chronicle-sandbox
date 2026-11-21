# Tareas: Crónica Mística Flotante, Luciérnagas y Reacción Elemental a la Magia

- **Spec**: `specs/36-floating-chronicle-prop-and-magic-reactions/spec.md`
- **Plan**: `specs/36-floating-chronicle-prop-and-magic-reactions/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

---

## Fase 1: Núcleo de Lógica Pura
- [x] **T01**: Crear `ChronicleCore` (`game/src/core/props/chronicle_core.gd`) implementando el ciclo de tiempo para flotación senoidal, rotación angular continua y la máquina de estados de color/resonancia elemental (`apply_magic_hit`).

## Fase 2: Adaptador 3D con Modelo `.glb`, Luciérnagas y `@export`
- [x] **T02**: Crear `GodotChronicleProp` (`game/src/adapters/props/godot_chronicle_prop.gd`) en modo `@tool` con:
  - Carga e instanciación de `deeply_chronicle.glb`.
  - Sistema de partículas `CPUParticles3D` de luciérnagas mágicas aditivas.
  - `@export_group` para todos los parámetros de flotación, velocidad de giro, radio de luciérnagas y color elemental.
  - Métodos reactivos `receive_magic_impact(element: String)` con cambio de tinte visual, emisión y texto flotante.

## Fase 3: Integración en el Juego (Bosque y Tutorial)
- [x] **T03**: Integrar `GodotChronicleProp` en `ForestLevel` (`game/levels/forest/forest_level.gd`) conectando la detonación de magia de `MagicCasterCore` para teñir la crónica al impactarla.
- [x] **T04**: Integrar `GodotChronicleProp` en el `Tutorial` (`game/src/scenes/main.gd`) con la misma reactividad elemental.

## Fase 4: Pruebas Automatizadas y Cierre
- [x] **T05**: Crear la suite de pruebas unitarias `test_chronicle_prop.gd` (`game/tests/unit/test_chronicle_prop.gd`) validando el núcleo y la escena 3D.
- [x] **T06**: Ejecutar `.\test.cmd`, verificar 100% en verde y actualizar `docs/contexto_proyecto.md`.
