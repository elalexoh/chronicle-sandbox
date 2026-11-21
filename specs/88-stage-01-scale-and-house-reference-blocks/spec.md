# Especificación: Zona de Referencia de Escalas Cyclops y Casa de 2 Pisos en Stage 1

- **ID**: `88-stage-01-scale-and-house-reference-blocks`
- **Estado**: Completado
- **Fecha**: 2026-11-16

## 1. Objetivo y Resumen
Ampliar el **Stage 1 (`stage_01_movement.tscn`)** hacia el Este (`X > 2`) con una **Zona de Referencia de Escalas en Bloques Cyclops** que materialice todos los casos de diseño de niveles basados en la unidad estándar de Cyclops (`1 unidad = 1 metro = 1 bloque saltable`):
1. **Escalera de Plataformeo Urbano (`1u -> 2u -> 3u`)**:
   - `Block_Crate_1u` (`1 u` de alto: caja/barril).
   - `Block_Awning_2u` (`2 u` de alto: toldo/carro).
   - `Block_Balcony_3u` (`3 u` de alto: balcón del 2do piso).
2. **Casa de 2 Pisos en Escala Canónica (`6 × 6 u` de planta, `8 u` de altura total)**:
   - **Puerta Estándar (`2 u` de alto × `2 u` de ancho)**: Flanqueada por muros frontales de `3 u` (`Block_House_Wall_Front_Left`, `Block_House_Wall_Front_Right`) y dintel superior (`Block_House_Door_Lintel_2u` de `Y = 2` a `Y = 3`), permitiendo entrar caminando a la planta baja.
   - **1er Piso (`3 u` de alto, `Y = 0..3`)**: Con interior hueco caminable y suficiente altura libre para saltar sin chocar con el techo.
   - **2do Piso (`3 u` de alto, `Y = 3..6`)**: Suelo del segundo piso (`Block_House_Floor_2F` con tope en `Y = 3.0`), conectado al balcón de `3 u`, con escalones de acceso al tejado (`Block_Step_To_Roof_4u`, `Block_Step_To_Roof_5u`) y cuerpo superior (`Block_House_Wall_2F_Back`).
   - **Tejado (`2 u` de alto, `Y = 6..8`)**: Base de tejado (`Block_House_Roof_Base_7u`) y cumbrera a **`8 unidades`** (`Block_House_Roof_Ridge_8u`).
3. **Área Caminable (`stage_floor_main`) Expandida sin Muros Invisibles**:
   - Expandir `stage_floor_main` (`FloorAreaMarker`) a `size_xz = Vector2(17, 8)` centrado en `Vector3(6.5, 0, 0)` (cubriendo desde `X = -2` hasta `X = +15` y `Z = -4` hasta `Z = +4`) para permitir recorrer y saltar libremente toda la zona sin topes invisibles.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Pureza Cyclops)**: Todos los volúmenes de la zona de escalas deben ser nodos `CyclopsBlock` hijos de `Decor/CyclopsBlocks` con `mesh_vector_data` convexo de 8 vértices válido.
- **RN-02 (Progresión de Salto 1 Unidad)**: Cada peldaño de la ruta (`0u -> 1u -> 2u -> 3u -> 4u -> 5u -> 6u -> 7u -> 8u`) tiene una diferencia de altura exacta de `1.0 unidad` (`1.0 m`), superable con el salto métrico estándar del jugador (`target_jump_height = 1.20 m`).
- **RN-03 (Cobertura Total de `stage_floor_main`)**: El marcador `stage_floor_main` debe abarcar tanto la arena inicial `4x4` como el patio Este y la huella completa de la casa de 2 pisos (`X in [-2, 15], Z in [-4, 4]`).

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)

### Escenario 1: Presencia de todos los bloques de escala en Stage 1
- **Dado** `stage_01_movement.tscn` cargado por `GodotStageMapReader`.
- **Cuando** se inspecciona `Decor/CyclopsBlocks`.
- **Entonces** existen los bloques de `1u`, `2u`, `3u`, el vano de puerta de `2u`, el 1er piso (`3u`), el 2do piso (`6u`) y la cumbrera del tejado (`8u`), todos como `CyclopsBlock`.

### Escenario 2: Ausencia de muro invisible en la zona Este
- **Dado** `ArenaLayoutConfig` aplicado con la definición de `stage_01_movement.tscn`.
- **Cuando** el jugador se desplaza desde `X = 0` hasta `X = 14.0` y `Z = [-3.0, 3.0]`.
- **Entonces** `resolve_wall_collisions()` no bloquea el avance en `X = 2.0` y permite recorrer toda la zona de referencia.
