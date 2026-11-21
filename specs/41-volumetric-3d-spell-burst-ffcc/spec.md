# Especificación: Detonación Mágica Volumétrica 3D Estilo FFCC (Opción C)

## 1. Contexto y Problema
Actualmente, la detonación de hechizos (`SpellBurstEffect`) proyecta una animación de sprites (`Effect_Explosion2`) acostada horizontalmente sobre el suelo (`axis = Vector3.AXIS_Y` a $Y = 0.07\text{m}$), asemejando una calcomanía o pegatina plana 2D pegada a la tierra. El usuario solicita transformar esta explosión en un efecto 3D volumétrico real estilo FFCC con altura de $2.0\text{m}$, tintado con el color elemental del hechizo, y compuesto por:
1. Un pilar/columna vertical de impacto de luz elemental.
2. El sprite animado de explosión en billboard vertical elevado del suelo.
3. Un sistema de chispas/partículas 3D radiales que se expanden tridimensionalmente.

## 2. Requerimientos Funcionales
- **RF-01: Sprite de Explosión en Billboard Vertical Elevado**:
  - `RetroVFXSprite3D` en la detonación no debe ser un quad horizontal sobre el piso.
  - Debe orientarse verticalmente hacia la cámara (`billboard = BaseMaterial3D.BILLBOARD_ENABLED` o `axis = Vector3.AXIS_Z`), con su pivote ajustado para que la base nazca en el suelo ($Y = 0$) y alcance aproximadamente $2.0\text{m}$ de altura.
  - Reproducción ONESHOT a 45 FPS con destrucción automática al finalizar.
- **RF-02: Columna Vertical de Luz Elemental (Pilar Mágico)**:
  - Una malla cilíndrica/cónica de luz translúcida con sombreado aditivo (`BLEND_MODE_ADD` o `TRANSPARENCY_ALPHA`), que surge en el centro del impacto con altura de $2.5\text{m} - 3.0\text{m}$ y radio proporcional al stack.
  - La columna se desvanece suavemente a lo largo de la duración de la explosión (~$0.65\text{s}$).
- **RF-03: Sistema de Partículas/Chispas 3D Radiales**:
  - Componente de partículas 3D (`CPUParticles3D` para máxima compatibilidad headless y ligera) que expulsa chispas/escombros mágicos radialmente en un domo semiesférico hacia arriba y hacia afuera.
  - Gravedad sutil hacia abajo para que las chispas caigan tridimensionalmente hacia el suelo.
  - Modo `one_shot = true`, `explosiveness = 0.95`.
- **RF-04: Modulación y Tinte Cromático Elemental**:
  - Todo el conjunto (sprite de explosión, columna vertical y partículas 3D) debe teñirse con el color elemental del hechizo detonado:
    - Pyra = Naranja Fuego (`#FF5A36`)
    - Crio = Azul Escarcha (`#4DD0E1`)
    - Fulgor = Amarillo Rayo (`#FFD54F`)
    - Céfiro = Verde Vórtice (`#80E8B6`)
    - Vita = Verde Sanación (`#81C784`)
    - Gravitas = Púrpura Gravedad (`#BA68C8`)
    - Lumen = Dorado Sacro (`#FFF59D`)
- **RF-05: Escalado por Spell Stacking**:
  - Al detonar un hechizo combinado (Stack 2x o 3x), la escala de la columna, el sprite y la cantidad/velocidad de partículas se amplifican proporcionalmente ($+35\%$ por nivel de stack).

## 3. Criterios de Aceptación
1. Al soltar la magia, la explosión se eleva verticalmente con presencia volumétrica 3D hasta $2.0\text{m}$ de altura.
2. No queda ninguna calcomanía o disco plano pegado al suelo.
3. El pilar vertical, el sprite billboard y las chispas comparten armoniosamente el color elemental del hechizo.
4. Las chispas 3D vuelan hacia afuera y caen con gravedad.
5. Los recursos de la explosión se destruyen de forma limpia en memoria al culminar los 0.65s.
6. La suite completa de pruebas unitarias pasa al 100% con `.\test.cmd`.
