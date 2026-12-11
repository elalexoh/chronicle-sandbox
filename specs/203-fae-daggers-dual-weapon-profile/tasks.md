# Tareas: Importación de Dagas Fae, Perfil Dual-Wield y Trail Direccional Limpio

- **Spec**: `specs/203-fae-daggers-dual-weapon-profile/spec.md`
- **Plan**: `specs/203-fae-daggers-dual-weapon-profile/plan.md`

## Leyenda de Estado
- `[ ]` Pendiente
- `[/]` En progreso
- `[x]` Completada

## Fase 1: Preparación, Exportación Blender y Recurso
- [x] **T01**: Crear rama Gitflow `feature/203-fae-daggers-dual-weapon-profile` desde `development` mediante `.\gitflow.cmd feature start 203-fae-daggers-dual-weapon-profile`.
- [x] **T02**: Exportar `Dagger_Fae_Standalone` desde `durazno_animations.blend` hacia `game/assets/models/weapon/Daggers/dagger_fae.glb` a escala `1:1` y verificar la malla/materiales exportados.
- [x] **T03**: Extender `WeaponVisualProfile` (`game/src/core/combat/weapon_visual_profile.gd`) con propiedades *dual-wield*, `use_directional_arc_trail`, `enable_ground_impact_vfx` y `create_default_for_model()`, y crear `game/assets/resources/combat/fae_daggers_profile.tres`.

## Fase 2: Implementación en Adaptador Visual
- [x] **T04**: Implementar instanciación, limpieza y sincronización de visibilidad *offhand* en `GodotCharacterVisualAdapter`, usando `create_default_for_model()` cuando no hay perfil explícito.
- [x] **T05**: Implementar renderizado de `SlashArcMesh` blanco direccional adelante (`ATTACK_1/2/3`, `CHARGE_ATTACK`) cuando `use_directional_arc_trail = true` y suprimir efectos de suelo/césped cuando `enable_ground_impact_vfx = false`.

## Fase 3: Pruebas, Documentación y Cierre
- [x] **T06**: Añadir pruebas unitarias en `game/tests/unit/test_melee_combat.gd` cubriendo default dual-wield de Durazno, visibilidad conjunta, retrocompatibilidad con `executioner_sword_profile.tres`, trail blanco frontal y ausencia de VFX en suelo.
- [x] **T07**: Ejecutar `.\test.cmd` completo en verde, actualizar `docs/contexto_proyecto.md` y cerrar la rama mediante `.\gitflow.cmd feature finish 203-fae-daggers-dual-weapon-profile`.
