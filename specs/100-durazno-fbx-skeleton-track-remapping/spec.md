# Especificación: Remapeo Dinámico de Pistas y Esqueleto para Durazno (FBX Blender)

- **ID**: `100-durazno-fbx-skeleton-track-remapping`
- **Estado**: Aprobado
- **Fecha**: 2026-11-21

## 1. Objetivo y Resumen
Permitir que el modelo de **Durazno** exportado desde Blender (`Durazno_Walking.fbx`, cuyo `Skeleton3D` puede quedar anidado bajo `Armature/Skeleton3D` y cuyo clip interno puede llamarse `Armature|...`) funcione de forma transparente con las animaciones externas de Mixamo/Blender (`Durazno_Breathing_Idle.fbx`, `Jumping.fbx`, `durazno_animations.fbx`), sin warnings de `AnimationMixer` ni pérdida de animación de `Idle`, `Walk`, `Jump` o `Land`.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Remapeo de Ruta de `Skeleton3D` para Durazno)**: Al clonar/inyectar animaciones externas en el `AnimationPlayer` de Durazno (`_inject_cloned_animation`), toda pista cuyo nodo objetivo no exista literalmente respecto a `root_node` (por ejemplo, `Skeleton3D:mixamorig_Hips` cuando el esqueleto real está en `Armature/Skeleton3D`) debe remapease automáticamente a la ruta relativa real del `Skeleton3D` activo del modelo.
- **RN-02 (Compatibilidad de Nombres de Huesos `:` vs `_`)**: Si el nombre de hueso en el subnombre de la pista (ej. `mixamorig_Hips` vs `mixamorig:Hips`) no existe literal en el `Skeleton3D` destino, se buscará el hueso equivalente normalizando `:` y `_` (y viceversa) en `Skeleton3D.find_bone(...)`.
- **RN-03 (Detección Flexible de Clip `Walk` en `Durazno_Walking.fbx`)**: Si `Durazno_Walking.fbx` no contiene literalmente `mixamo_com` ni `mixamo.com` (por ejemplo, Blender lo exporta como `Armature|mixamo.com|Layer0`), se seleccionará automáticamente el primer clip esquelético válido (ignorando `RESET` y `Attack_*`) como `Durazno_Walking` y `Walk`.
- **RN-04 (Paridad con `Durazno_Idle`, `Durazno_Jump`, `Durazno_Land` y `Durazno_Charge_Walk`)**: Todas las animaciones derivadas o recortadas para Durazno deben resolver sus pistas sobre el `Skeleton3D` destino sin romper el grounding de caderas (`_ground_animation_hips_to_idle_feet`) ni las poses de combate.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Modelo de Durazno con `Skeleton3D` bajo `Armature/Skeleton3D`
- **Dado** un modelo `Durazno_Walking.fbx` exportado desde Blender con jerarquía `Armature/Skeleton3D`
- **Cuando** `GodotCharacterVisualAdapter` carga `Durazno_Idle` desde `Durazno_Breathing_Idle.fbx` (pistas `Skeleton3D:mixamorig_*`)
- **Entonces** las pistas clonadas quedan remapeadas a `Armature/Skeleton3D:<hueso_real>` y se resuelven contra el `Skeleton3D` activo sin errores.

### Escenario 2: Huesos con distinto separador (`:` vs `_`)
- **Dado** una pista con subnombre `mixamorig_Hips` y un `Skeleton3D` destino cuyo hueso se llama `mixamorig:Hips` (o viceversa)
- **Cuando** se inyecta la animación en Durazno
- **Entonces** el remapeador resuelve el hueso equivalente en `Skeleton3D` y actualiza la pista al nombre exacto del hueso destino.

### Escenario 3: Clip de caminata renombrado por Blender
- **Dado** un `Durazno_Walking.fbx` cuyo clip principal se llama `Armature|mixamo.com|Layer0`
- **Cuando** se inicializa `Durazno_Walking` y `Walk`
- **Entonces** el adaptador detecta y asigna ese clip válido sin requerir el nombre literal `mixamo.com`.

## 4. Casos Borde y Manejo de Errores
- Si el modelo no tiene `Skeleton3D`, el remapeo retorna sin modificar pistas ni lanzar errores.
- Si una pista apunta a un hueso inexistente en ambos formatos (ej. huesos de dedos opcionales `LeftHandThumb2` que no existen en el rig de Durazno), se conserva la ruta remapeada al `Skeleton3D` o se omite sin abortar el resto de las pistas.

## 5. Fuera de Alcance (Out of Scope)
- Modificar el rig o animaciones de otros personajes (`Annia`, `KayKit`, `Kenney`).
- Re-exportar `Durazno_Breathing_Idle.fbx` o `Jumping.fbx` desde Blender.
