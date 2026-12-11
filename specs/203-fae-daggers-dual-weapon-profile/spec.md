# Especificación: Importación de Dagas Fae, Perfil Dual-Wield y Trail Direccional Limpio

- **ID**: `203-fae-daggers-dual-weapon-profile`
- **Estado**: Completado
- **Fecha**: 2026-12-11

## 1. Objetivo y Resumen
Exportar la malla de las Dagas Fae (`Dagger_Fae_Standalone`) desde `durazno_animations.blend` hacia `game/assets/models/weapon/Daggers/dagger_fae.glb`, extender el recurso `WeaponVisualProfile` y `GodotCharacterVisualAdapter` para soportar empuñadura dual (*main hand* + *offhand*), crear el recurso **`res://assets/resources/combat/fae_daggers_profile.tres`** y asignarlo por defecto cuando se utiliza el preset de Durazno (manteniendo `executioner_sword_profile.tres` intacto).  
Adicionalmente, ajustar los VFX de combate para mostrar un **trail blanco direccional adelante** acorde a la dirección de cada golpe (derecha→izquierda, izquierda→derecha, frontal/vertical) y **remover los efectos en el suelo** (ondas de impacto, ráfagas de viento y partículas de césped en ataques).

## 2. Reglas de Negocio / Mecánicas

### 2.1 Exportación Model-First y Recurso Dual-Wield
- **RN-01 (Modelo 3D limpio de Daga Fae):** Desde `durazno_animations.blend` (`Dagger_Fae_Standalone`) se exporta `game/assets/models/weapon/Daggers/dagger_fae.glb` a escala real `1:1` (`1u = 1m`), con los materiales PBR/NDS preservados y filtro `nearest` compatible con `retro_nds.gdshader` / `painterly_character.gdshader`.
- **RN-02 (Extensión Dual-Wield en `WeaponVisualProfile`):** `WeaponVisualProfile` mantiene retrocompatibilidad 100% con armas de una mano (`executioner_sword_profile.tres`) y añade propiedades opcionales para mano secundaria (*offhand*):
  - `dual_wield: bool = false`
  - `offhand_weapon_scene: PackedScene = null` (si es `null` en `dual_wield = true`, reutiliza `weapon_scene`)
  - `offhand_attach_bone_name: String = "mixamorig_LeftHand"`
  - `offhand_grip_local_position: Vector3`
  - `offhand_grip_local_rotation_deg: Vector3`
  - `offhand_grip_local_scale: Vector3`
  - `enable_ground_impact_vfx: bool = false` (o configurable en el perfil / por defecto `false` para remover efectos de suelo).
- **RN-03 (Recurso `fae_daggers_profile.tres`):** Se crea `game/assets/resources/combat/fae_daggers_profile.tres` con `dual_wield = true`, apuntando a `dagger_fae.glb` en mano derecha (`mixamorig_RightHand`) e izquierda (`mixamorig_LeftHand`) con los offsets calibrados 1:1 respecto a `Dagger_Fae_R` y `Dagger_Fae_L` en Blender.
- **RN-04 (Default en Durazno sin romper Executioner):** Cuando `GodotPlayerController` o `GodotCharacterVisualAdapter` usa el modelo de Durazno y `weapon_visual_profile == null`, se carga automáticamente `fae_daggers_profile.tres` (por defecto para Durazno). Otros presets (`Kenney`, `KayKit`, `Annia`, `Orc`) o asignaciones explícitas en Inspector siguen usando `executioner_sword_profile.tres` sin cambios.

### 2.2 Visualización Dual en `GodotCharacterVisualAdapter`
- **RN-05 (Pivotes y visibilidad sincronizada):** `GodotCharacterVisualAdapter` instancia tanto el pivote principal (`ClavatSwordPivot`) como el secundario (`ClavatOffhandPivot`) anclados a sus respectivos `BoneAttachment3D` / sockets. Al ocultar armas (ej. postura amistosa `combat_stance_enabled = false`, `PUSH` o `PULL`), ambas dagas se ocultan y muestran juntas.
- **RN-06 (Trail blanco direccional sin efectos de suelo):**
  - En `ATTACK_1`, `ATTACK_2`, `ATTACK_3` y `CHARGE_ATTACK`, se dibuja un **trail blanco direccional adelante** (`SlashArcMesh` con orientación izquierda/derecha/vertical correspondiente a cada golpe y tamaño acorde a las dagas).
  - Se desactivan/remueven los efectos en el suelo durante los ataques y el dash (`GroundImpactShockwaveMesh`, `WindGustRingMesh`, `GrassWindPuffParticles`, `GrassBladesParticles`, `GrassTurfParticles` y `GrassSwirlParticles` no se muestran ni disparan en combate).

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Carga por defecto de Dagas Fae en Durazno
- **Dado** que `GodotPlayerController` se instancia con el preset `DURAZNO` y `weapon_visual_profile == null`
- **Cuando** se inicializa `GodotCharacterVisualAdapter`
- **Entonces** el perfil activo es `fae_daggers` (`dual_wield = true`) y existen ambas mallas de daga ancladas a `mixamorig_RightHand` y `mixamorig_LeftHand` (además de mantener `executioner_sword_profile.tres` funcional si se asigna manualmente o en otro preset).

### Escenario 2: Visibilidad sincronizada al entrar/salir de postura de combate o empujar cajas
- **Dado** que Durazno tiene equipadas las dos dagas Fae
- **Cuando** `set_combat_stance_enabled(false)` o entra en `STATE_PUSH` / `STATE_PULL`
- **Entonces** tanto el arma principal como el arma *offhand* pasan a `visible = false`, y vuelven a `visible = true` al reactivar combate.

### Escenario 3: Trail blanco direccional adelante y cero efectos en suelo
- **Dado** que Durazno ejecuta `ATTACK_1`, `ATTACK_2`, `ATTACK_3` o `CHARGE_ATTACK`
- **Cuando** avanza el progreso del golpe en `GodotCharacterVisualAdapter`
- **Entonces** `SlashArcMesh` se vuelve visible con color blanco y orientación direccional de derecha→izquierda / izquierda→derecha / frontal según el golpe, mientras `_ground_impact_mesh` y `_wind_gust_ring_mesh` permanecen invisibles y sin emitir partículas de suelo/césped.

### Escenario 4: Retrocompatibilidad de Executioner Sword
- **Dado** que se asigna `executioner_sword_profile.tres` o se usa otro preset (`KENNEY_CUBITO`, `KAYKIT`)
- **Cuando** se construye el arma
- **Entonces** `dual_wield` es `false`, se instancia únicamente una espada en `RightHand` y no se crea nodo *offhand*.

## 4. Casos Borde y Manejo de Errores
- **Cambio dinámico de `weapon_visual_profile` en `@tool` / runtime:** `_rebuild_weapon_in_socket()` debe limpiar limpiamente tanto el nodo principal como cualquier nodo *offhand* previo antes de instanciar el nuevo perfil (evitando dagas huérfanas al cambiar de Dagas a Espada o viceversa).
- **Ausencia de `LeftHandSocket` (ej. fallback rig sin socket izquierdo):** si `offhand_socket` es `null`, no crashea y omite de forma segura el spawn del *offhand*.
- **Ausencia temporal de `fae_daggers_profile.tres` en tests unitarios aislados:** fallback seguro a `WeaponVisualProfile.create_default_sword()` sin errores nulos.

## 5. Fuera de Alcance (Out of Scope)
- Registrar las Dagas Fae como ítem comprable/forjable en `ClavatEquipmentCatalog`, `ShopCore`, `BlacksmithCore` o `StartMenuCore`.
- Doble cinta `SwordRibbonTrailMesh` independiente por mano (se usa el arco blanco direccional frontal `SlashArcMesh` limpio).
- Modificación de las animaciones recién exportadas en `durazno_combo_v2.glb`.
