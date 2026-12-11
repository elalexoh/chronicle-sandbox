---
name: blender-combat-ik-qa
description: Rigging IK nativo (IK Constraint + Pole Targets + Limit Rotation), validación articular anti-inversión de brazos y estándares de animación Action-RPG a 60 Hz en Blender 5.x para personajes de CoralBone (Durazno/Mixamo -> Godot). Úsese al crear o pulir animaciones de combate en Blender.
---

# Blender Combat IK & Arm QA Guardrails

Estándar de ingeniería de animación de combate en Blender 5.x diseñado para evitar codos invertidos, saltos de signo (`±180°`) en antebrazos, posturas comprimidas o ritmos ilegibles.

## Reglas Obligatorias de Rigging y Brazos (Anti-Inversión)

1. **Prohibido calcular torsión axial discontinua frame a frame por cuaterniones sueltos:**
   - Calcular `rot_about_axis_angle` independiente por fotograma provoca saltos de signo cuando la mano cruza el plano frontal/dorsal, invirtiendo el codo o torciendo el guante.
2. **Usar `IK Constraint` nativo de Blender (`chain_count=2`) + `Pole Target` real (o verificación temporal continua):**
   - Cada brazo (`Arm` -> `ForeArm`) debe resolver mediante un target de muñeca (`Hand_IK`) y un `Pole Target` detrás del codo (`+Y` en Blender / atrás-afuera respecto al pecho), calibrando `pole_angle` **una sola vez en la pose de descanso**.
   - El antebrazo **solo debe doblarse en su eje bisagra anatómico** (`0°` a `135°`, ideal `22°–105°` en combate). Queda prohibida la hiperextensión (`< 12°`) o doblez negativo.
3. **Límites anatómicos de torsión y muñeca:**
   - Torsión de hombro/brazo: `±20°` máx.
   - Pronación/supinación de antebrazo: `±28°` máx, interpolada suavemente sin saltos entre fotogramas (`|delta_frame| < 25°`).
   - Desviación de muñeca: `±25°` máx respecto al antebrazo (mantener línea natural mano-antebrazo).
4. **Alcance y postura sin compresión:**
   - Mantener los targets de mano dentro de `65%–90%` de `(L_UPPER + L_FORE)` para preservar siempre curva natural de codo.
   - No apilar ángulos de inclinación en `Hips + Spine + Spine1 + Spine2`: interpolar desde `hips_rot` hacia `chest_rot` para evitar encorvamiento comprimido.

## Verificación Obligatoria Anti-Inversión (Script Gate)

Antes de recargar cualquier animación al Blender vivo, todo script de *bake* debe ejecutar un barrido sobre **todos los fotogramas** del clip verificando:
1. **Ángulo de codo válido (`15° <= elbow_deg <= 135°`):** Ningún brazo bloqueado totalmente recto ni invertido.
2. **Codo apuntando al hemisferio posterior anatómico:** El vector `(Elbow - MidPoint(Shoulder, Hand))` proyectado sobre el plano posterior del torso debe ser positivo (`dot(elbow_back, chest_back) > -0.15`), garantizando que ningún codo apunte al frente como bisagra invertida.
3. **Continuidad de cuaterniones (`q_prev.dot(q_curr) > 0`)** en `Arm`, `ForeArm` y `Hand` para evitar saltos `±180°` en curvas Bezier.

## Ritmo Action-RPG a 60 FPS (`blender-animation` + `combat-animation.md`)

- **Light 1 / Opener:** `40–48f` (`~0.70s` @ 60 Hz): `8–10f` anticipación -> `10–12f` barrido activo -> `4–6f` impacto/retención -> `14–18f` recuperación.
- **Light 2 / Chain:** `46–54f` (`~0.80s` @ 60 Hz) con traslape limpio desde Light 1.
- **Finisher / Spin:** `58–68f` (`~1.00s` @ 60 Hz): anticipación clara + giro legible (`20–26f`) + aterrizaje firme.
- **Charge / Dash:** `52–60f` (`~0.90s` @ 60 Hz): carga baja legible + desplazamiento + corte y frenado.
- Siempre revisar visualmente en *contact sheet* headless **y** `blender:look` en el *viewport* activo; usar `scripts/stress_poses.py` de `blender-character-rigging` ante cualquier sospecha de deformación.
