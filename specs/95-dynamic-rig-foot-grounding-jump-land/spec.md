# Especificación: Alineación Dinámica de Pies al Suelo por Rig en Salto y Aterrizaje

- **ID**: `95-dynamic-rig-foot-grounding-jump-land`
- **Estado**: Completado
- **Fecha**: 2026-11-18

## 1. Objetivo y Resumen
Corregir la elevación residual (`+0.42 m` a `+0.61 m`) heredada del recorte de `Jumping.fbx` en `Durazno_Jump`, `Durazno_Land`, `Annia_Jump` y `Annia_Land`, calculando dinámicamente el desplazamiento vertical de `Hips` sobre el `Skeleton3D` propio de cada personaje respecto a su pose de suelo en `Idle`. De este modo, sin importar la estatura, escala o proporciones del rig, el apoyo inicial/final del salto y la postura de aterrizaje apoyan los pies exactamente sobre `y ≈ 0`, mientras la flexión aérea de rodillas (`~0.25–0.30 m`) queda alineada de forma natural con `jump_collider_tuck`.

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Medición Dinámica por Esqueleto sin Hardcoding)**:
  - Al preparar las animaciones de un personaje humanoide/Mixamo en `GodotCharacterVisualAdapter`, se evalúa dinámicamente la altura mínima de sus huesos de pies (`Foot` / `ToeBase`) en `Idle` (`idle_foot_y`).
- **RN-02 (Aterrizaje Apoyado en Suelo en `Land`)**:
  - En los clips de aterrizaje (`Durazno_Land`, `Annia_Land`), la pista `TYPE_POSITION_3D` de `Hips` se desplaza verticalmente de forma que el punto más bajo de los pies durante el clip coincida con `idle_foot_y` (eliminando la flotación de `+0.42–0.61 m`).
- **RN-03 (Salto In-Place con Flexión Natural en `Jump`)**:
  - En los clips de salto (`Durazno_Jump`, `Annia_Jump`), la pista `TYPE_POSITION_3D` de `Hips` mantiene el anclaje *in-place* (sin desplazamiento horizontal ni vertical acumulado), pero ajustado verticalmente para que la extensión mínima de los pies (inicio/fin del salto) coincida con `idle_foot_y`, dejando la flexión de rodillas en el punto medio del salto en torno a `+0.20–0.32 m`.
- **RN-04 (Compatibilidad Multi-Personaje y Escala)**:
  - El cálculo considera la escala del `Skeleton3D` / nodo modelo respecto a `PlayerCharacter`, funcionando automáticamente para Durazno, Annia y futuros personajes de distinta estatura.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Pies apoyados al inicio/fin de `Durazno_Jump` y flexión natural en el ápice
- **Dado** un `PlayerCharacter` con preset `DURAZNO`
- **Cuando** se evalúa `Durazno_Jump` en `t = 0.0` y `t = length`
- **Entonces** la altura mínima de los pies coincide con `idle_foot_y` (diferencia `< 0.05 m`) y en el punto medio sube de forma natural por la flexión de rodillas (`> 0.15 m` y `< 0.40 m`), manteniendo `Hips` anclado *in-place*.

### Escenario 2: Pies apoyados en `Durazno_Land`
- **Dado** un `PlayerCharacter` con preset `DURAZNO`
- **Cuando** se evalúa `Durazno_Land` en su punto de apoyo mínimo
- **Entonces** la altura mínima de los pies coincide con `idle_foot_y` (diferencia `< 0.05 m`), sin flotar en el aire.

### Escenario 3: Preservación en personajes sin pista Mixamo (`KENNEY_CUBITO` / `ORC_WARRIOR`)
- **Dado** un personaje sin huesos Mixamo de pies o sin clip `Idle`/`Jump` separado
- **Cuando** se construye el rig
- **Entonces** no falla ni altera posiciones válidas.

## 4. Casos Borde y Manejo de Errores
- Si el `Skeleton3D` no tiene huesos `Foot` o `ToeBase`, o si `Idle` no existe aún, el sistema omite el ajuste de forma segura (`no-op`).
- La compensación se divide entre la escala acumulada en `Y` del esqueleto respecto a `PlayerCharacter` (protegida contra división por cero).

## 5. Fuera de Alcance (Out of Scope)
- Edición destructiva de los archivos fuente `.fbx`.
