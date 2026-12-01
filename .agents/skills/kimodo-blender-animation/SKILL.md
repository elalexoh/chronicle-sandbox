---
name: kimodo-blender-animation
description: >-
  Flujo local de generación de animaciones 3D desde texto con kimodo.cpp (GGML/Vulkan, 0 tokens)
  y retargeting + recorte temporal hacia rigs Mixamo/Durazno en Blender siguiendo las reglas
  de combate Action-RPG NDS (WINDUP -> ACTIVE -> RECOVERY en 26-32 frames).
---

# Skill: Animación Procedural Local con `kimodo.cpp` y Blender (`kimodo-blender-animation`)

Esta skill estandariza cómo generar animaciones 3D offline con **Kimodo** (`localai-org/kimodo.cpp`) en `E:` y transferirlas limpiamente a personajes del proyecto en **Blender** sin romper el ritmo de combate NDS.

## 1. Entorno Local Instalado (100% Offline, 0 Tokens)
* **Repositorio compilado (Vulkan Release):** `E:\www\AI\kimodo\kimodo.cpp`
* **Generador CLI:** `E:\www\AI\kimodo\kimodo.cpp\build\Release\kmd-generate.exe`
* **Modelo de movimiento (SOMA30):** `E:\www\AI\kimodo\kimodo.cpp\models\kimodo-soma-rp-v1.1-f32.gguf`
* **Encoder de texto (`Q4_K_M` + tokenizer):** `E:\www\AI\kimodo\kimodo.cpp\Llama-3-Kimodo-Q4_K_M.gguf` (junto a `tokenizer.gguf`)
* **Exportador a `.glb`:** `E:\www\AI\kimodo\kimodo.cpp\scripts\export_glb.py` (Python 3.12)
* **Caché HF:** `E:\www\AI\hf_cache` (`HF_HOME`) — **nunca usar `C:` para modelos o cachés.**

### Limitación conocida de `kimodo.cpp`
`kimodo.cpp` solo acepta **prompts de texto** en inglés (o secuencias multi-prompt con `--sequence`). No implementa entrada de poses/animaciones previas (*constraint input*) para refinar clips existentes.

## 2. Regla de Generación y Recorte para Combate Action-RPG NDS
Kimodo genera a **30 FPS** partiendo siempre de una pose neutra y suele consumir los primeros **~15–25 frames** en armar la postura inicial:
1. **Generar largo (`90–100` frames):** Pedir `90` frames (3.0s) con prompts explícitos de acción completa (armado + ejecución + retorno a guardia) para evitar que el golpe quede cortado.
2. **Recortar y acelerar en Blender (`26–32` frames):**
   - Eliminar los frames iniciales de transición desde pose neutra para que la acción empiece directo en `WINDUP` $\rightarrow$ `ACTIVE` $\rightarrow$ `RECOVERY` (alineado con `action-rpg-combat-and-physics`).
   - Reescalar temporalmente el rango activo a **`26–32` frames** (equivalente a ~0.9–1.05s a 30 FPS) para mantener combos ágiles con *Cancel Windows* responsivos.
   - Para ataques en sitio, opcionalmente anclar `mixamorig:Hips` en X/Y (o conservar solo un avance corto controlado).
   - En Godot, el clip se muestrea **stepped a 15 FPS** con `blend = 0.0` al entrar en ataque y en `WINDUP -> ACTIVE` (`nds-retro-3d-and-shaders`).

## 3. Pipeline de Comandos
```powershell
# 1. Generar movimiento raw (.f32)
E:\www\AI\kimodo\kimodo.cpp\build\Release\kmd-generate.exe `
  E:\www\AI\kimodo\kimodo.cpp\models\kimodo-soma-rp-v1.1-f32.gguf `
  E:\www\AI\kimodo\kimodo.cpp\Llama-3-Kimodo-Q4_K_M.gguf `
  E:\www\AI\kimodo\kimodo.cpp\prompts\mi_prompt.txt 90 30 101 E:\www\AI\kimodo\kimodo.cpp\out_clip

# 2. Exportar a .glb (30 FPS, esqueleto soma30)
python E:\www\AI\kimodo\kimodo.cpp\scripts\export_glb.py `
  --motion-dir E:\www\AI\kimodo\kimodo.cpp\out_clip `
  --output E:\www\AI\kimodo\kimodo.cpp\out_clip\clip.glb
```

## 4. Retargeting SOMA30 $\rightarrow$ Mixamo (`Armature`) en Blender
Al importar `clip.glb` en el `.blend` del personaje (ej. Durazno con huesos `mixamorig:*`):
* **Nunca copiar `rotation_quaternion` directo:** SOMA30 y Mixamo tienen distinta *rest pose* local en sus huesos.
* **Usar delta en espacio mundo (orden padre $\rightarrow$ hijo):**
  $$\Delta R_{\text{world}} = R_{\text{src,pose}} \cdot R_{\text{src,rest}}^{-1}, \qquad R_{\text{dst,pose}} = \Delta R_{\text{world}} \cdot R_{\text{dst,rest}}$$
* **Mapeo base SOMA30 $\rightarrow$ Mixamo:**
  `Hips -> mixamorig:Hips`, `Spine1 -> mixamorig:Spine`, `Spine2 -> mixamorig:Spine1`, `Chest -> mixamorig:Spine2`, `Neck1 -> mixamorig:Neck`, `Head -> mixamorig:Head`, `LeftShoulder/Arm/ForeArm/Hand -> mixamorig:Left*`, `RightShoulder/Arm/ForeArm/Hand -> mixamorig:Right*`, `LeftLeg/Shin/Foot/ToeBase -> mixamorig:LeftUpLeg/LeftLeg/LeftFoot/LeftToeBase`, `RightLeg/Shin/Foot/ToeBase -> mixamorig:RightUpLeg/RightLeg/RightFoot/RightToeBase`.
* **Buenas prácticas en el `.blend`:**
  - Resetear todos los huesos de `Armature` a rest antes de insertar keyframes en la nueva `Action`.
  - Activar `action.use_fake_user = True` para no perder la acción al cambiar de clip.
  - Eliminar los objetos temporales `KimodoSkin`, `KimodoSkinnedMesh` y acciones temporales tras el *bake*.
