# Plan Técnico: Sincronización de Animaciones de Combate, Giro 360° Fluido y Ajuste de Suelo

- **Spec Asociada**: `specs/45-combat-animation-sync-and-spin-polish/spec.md`
- **Fecha**: 2026-11-13

## 1. Arquitectura y Diseño de Solución

1. **Actualización Fluida a 60 Hz para Combate en `CharacterVisualCore`**:
   - Modificar `update_visuals` en `game/src/core/character_visual_core.gd`:
     - Si el estado actual es de combate (`ATTACK_1`, `ATTACK_2`, `ATTACK_3`, `CHARGE_ATTACK`, `JUMP_ATTACK`), emitir `apply_animation_state` con el tiempo continuo acumulado `_raw_time_accumulator` en cada tick (60 Hz) en lugar de esperar al paso de 15 FPS.
     - Para `IDLE`, `RUN` y `JUMP_FALL`, se preserva la cuantización a 15 FPS stepped para mantener intacto el estilo NDS retro.
   - Esto transforma el spin attack de un salto brusco de 6 cuadros (180° por cuadro) a una rotación sedosa a 60 cuadros por segundo.

2. **Control Procedural de Brazo y Espada en `GodotCharacterVisualAdapter`**:
   - Cachear la referencia al nodo del brazo derecho (`_right_arm_node = target_root.find_child("arm-right")`) y brazo izquierdo (`_left_arm_node = target_root.find_child("arm-left")`).
   - Detener activamente el `AnimationPlayer` (`_anim_player.pause()` o omitir `play("idle")`) durante los estados de ataque sin animación nativa, para que no fuerce los brazos a la pose de reposo.
   - En `_apply_combat_weapon_and_slash_pose`:
     - `ATTACK_1`:
       - `_right_arm_node.rotation`: barre de `Vector3(-0.2, -0.6, 0.4)` a `Vector3(0.5, 0.9, -0.3)`.
       - `_sword_pivot.rotation`: barre de `Vector3(0.0, -0.9, 0.3)` a `Vector3(0.0, 1.2, -0.4)`.
       - `_character_root.rotation.y`: torsión del cuerpo acompañando el golpe (`lerpf(-0.35, 0.45, w)`).
     - `ATTACK_2`:
       - Barrido diagonal inverso con brazo extendido desde la izquierda hacia arriba a la derecha.
     - `ATTACK_3` / `JUMP_ATTACK`:
       - Brazo derecho elevado verticalmente (`rotation.x = lerpf(-1.9, 0.6, w)`), espada apuntando hacia abajo en el golpe descendente.
     - `CHARGE_ATTACK`:
       - Brazo extendido lateralmente (`rotation = Vector3(0.0, 0.0, deg_to_rad(-75.0))`), hoja horizontal cortando el aire en $360^\circ$.
     - Al salir del estado de ataque: restaurar la rotación base de los brazos y espada a `Vector3.ZERO`.

3. **Rediseño del Disco Torbellino 360° (`SpinAttackDiscMesh`)**:
   - Malla de disco de corte horizontal limpio con `ArrayMesh` de 32 segmentos.
   - Altura alineada con la espada del personaje ($Y = 0.45\text{m}$).
   - Textura/gradiente de borde cortante con transparencia suave hacia el centro.

4. **Alineación de Suelo en `AnimationShowroomLevel`**:
   - En `_setup_environment_and_platform`:
     - `platform.position = Vector3(0.0, -0.2, 0.0)` con `CylinderMesh` de altura 0.4m (cara superior en $Y = 0.0$).
     - La forma de colisión `CylinderShape3D` con altura 0.4m se posiciona exactamente en `Vector3(0.0, 0.0, 0.0)` relativa a la plataforma (cara superior en $Y = 0.0$).
     - Esto garantiza que los pies del personaje reposen exactamente sobre el césped sin ningún hundimiento.

## 2. Archivos a Crear / Modificar

| Archivo | Acción (Crear/Modificar) | Responsabilidad |
| :--- | :--- | :--- |
| `game/src/core/character_visual_core.gd` | Modificar | Sincronización continua a 60 Hz para estados de combate manteniendo 15 FPS para locomoción. |
| `game/src/adapters/godot_character_visual_adapter.gd` | Modificar | Cache de `_right_arm_node`, articulación procedural de brazo y espada, y pulido del disco 360°. |
| `game/src/scenes/showroom/animation_showroom_level.gd` | Modificar | Corrección de la colisión física de la plataforma para coincidir con $Y = 0.0$. |
| `game/tests/unit/test_combat_animation_sync.gd` | Crear | Pruebas unitarias para fluidez a 60 Hz en combate, rotación de brazo derecho y altura de pies. |
| `docs/contexto_proyecto.md` | Modificar | Registrar la especificación 45 y actualizar la Matriz Canónica. |

## 3. Contratos, Modelos e Interfaces

En `CharacterVisualCore`:
```gdscript
func is_combat_state(state_name: String) -> bool
```

En `GodotCharacterVisualAdapter`:
```gdscript
var _right_arm_node: Node3D
var _left_arm_node: Node3D
```

## 4. Estrategia de Pruebas y Mocks (Obligatorio)

- **Pruebas Unitarias (`test_combat_animation_sync.gd`)**:
  - Test 1: Verificar que `CharacterVisualCore` emite `apply_animation_state` en cada frame continuo cuando está en un estado de combate (`ATTACK_1`, etc.), mientras que en `RUN` preserva los pasos cuantizados a 15 FPS.
  - Test 2: Verificar que durante `ATTACK_1`, `_right_arm_node` y `_sword_pivot` adoptan rotaciones amplias y sincronizadas con el progreso del corte.
  - Test 3: Verificar que en `CHARGE_ATTACK`, la rotación del cuerpo avanza suavemente con el tiempo continuo y el disco de giro 360° está centrado y activo.
  - Test 4: Verificar que en `AnimationShowroomLevel`, la colisión de suelo coincide exactamente con la superficie visual en $Y = 0.0$.
- **Ejecución**: `.\test.cmd` para verificar que la suite completa pase al 100%.
