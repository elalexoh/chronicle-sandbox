# Plan Técnico: 7 Hechizos Arcanos y Altar Oficial de Crónica

- **ID**: `specs/37-seven-arcane-spells-and-chronicle-altar`
- **Fase**: Planificación Técnica
- **Fecha**: 2026-11-13

## 1. Arquitectura y Módulos Afectados
El sistema se apoya en la arquitectura limpia hexagonal existente:
- **Core Puro**:
  - `MagicSpellConfig`: Registra los 7 elementos canónicos (`PYRA`, `CRIO`, `FULGOR`, `CEFIRO`, `VITA`, `GRAVITAS`, `LUMEN`), sus colores de glifo, radio de burst y nombres mostrados en HUD.
  - `ChronicleCore`: Actualiza su mapa de resonancia elemental para albergar las 7 claves con sus colores representativos y mensajes evocadores.
  - `InventoryCore`: Soporte para los 7 magicites canónicos en inicialización de pruebas (`ensure_minimum_magicite_for_testing`).
- **Adaptadores y Vistas**:
  - `forest_level.tscn`: Eliminación de la instancia estática `Crystal` en `(-6.87, 0.68, 3.26)`.
  - `forest_level.gd`: Limpieza defensiva en `_ready()` de cualquier nodo estático `"Crystal"` residual y posicionamiento estelar de `_chronicle_prop`.
  - `GodotCombatArenaAdapter`: Integración de `GodotChronicleProp` como nodo visual del Altar Mágico, suprimiendo la esfera básica de prueba (`orb_sphere`).
- **Pruebas Automatizadas**:
  - `test_seven_arcane_spells.gd`: Suite dedicada a los 7 elementos, ciclo de magicite, resonancia de la Crónica y unicidad en la escena del bosque.

## 2. Mapa Canónico de los 7 Elementos Arcanos
| Elemento ID | Nombre Visible | Magicite ID | Color Primario Hex | Mensaje de Resonancia |
|---|---|---|---|---|
| `PYRA` | Pyra | `magicite_pyra` | `#FF5A36` | *"¡Resonancia de Pyra!"* |
| `CRIO` | Crio | `magicite_crio` | `#4DD0E1` | *"¡Resonancia de Crio!"* |
| `FULGOR` | Fulgor | `magicite_fulgor` | `#FFD54F` | *"¡Resonancia de Fulgor!"* |
| `CEFIRO` | Céfiro | `magicite_cefiro` | `#80E8B6` | *"¡Resonancia de Céfiro!"* |
| `VITA` | Vita | `magicite_vita` | `#81C784` | *"¡Resonancia de Vita!"* |
| `GRAVITAS` | Gravitas | `magicite_gravitas` | `#BA68C8` | *"¡Resonancia de Gravitas!"* |
| `LUMEN` | Lumen | `magicite_lumen` | `#FFF59D` | *"¡Resonancia de Lumen!"* |

## 3. Estrategia de Verificación y Pruebas
1. **Unicidad en Escena**: Verificar que al instanciar `ForestLevel` solo exista 1 nodo cuyo nombre o script sea `GodotChronicleProp`, y que no existan nodos hermanos `Crystal` estáticos.
2. **Ciclo de 7 Magicites**: Verificar que ciclar 7 veces retorne a `PYRA` pasando por cada uno de los elementos.
3. **Resonancia de 7 Elementos**: Disparar `receive_magic_impact` para cada uno de los 7 elementos y verificar color y texto emitidos.
4. **Regresión Completa**: Ejecución limpia de `.\test.cmd` garantizando 0 fallos.
