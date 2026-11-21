# Especificación: 7 Hechizos Arcanos y Altar Oficial de Crónica

- **ID**: `specs/37-seven-arcane-spells-and-chronicle-altar`
- **Estado**: Aprobado
- **Fecha**: 2026-11-13

## 1. Objetivo y Resumen
1. **Eliminación del Cristal Estático Duplicado**: En `forest_level.tscn` existe un nodo estático `Crystal` instanciado a mano en `(-6.87, 0.68, 3.26)` que convive con el `DeeplyChronicleProp` dinámico en `(3.5, 0.0, 3.0)`, generando confusión visual. Se eliminará el nodo estático para que solo exista un único cristal/altar activo, animado y funcional.
2. **Consagración del Altar Oficial**: Reemplazar la esfera básica genérica del Altar (`MagicElementalAltar`) en el Tutorial y en el Bosque por el modelo `deeply_chronicle.glb` potenciado con `GodotChronicleProp` (levitación senoidal, rotación continua y luciérnagas).
3. **Migración a los 7 Elementos Arcanos Propios**: Reemplazar la nomenclatura de Final Fantasy por un sistema arcano original de 7 elementos:
   - 🔥 **Pyra** (*Fuego / Calor*) - `#FF5A36`
   - ❄️ **Crio** (*Hielo / Escarcha*) - `#4DD0E1`
   - ⚡ **Fulgor** (*Rayo / Tormenta*) - `#FFD54F`
   - 🌪️ **Céfiro** (*Viento / Vórtice*) - `#A7F3D0`
   - 💚 **Vita** (*Sanación / Vitalidad*) - `#81C784`
   - 🌌 **Gravitas** (*Gravedad / Vacío*) - `#BA68C8`
   - ✨ **Lumen** (*Luz Divina / Resplandor*) - `#FFF59D`
4. **Ciclo Completo de 7 Magicites**: El inventario del jugador contendrá los 7 magicites individuales y se podrá ciclar fluidamente entre todos ellos con [E / R1].

## 2. Reglas de Negocio / Mecánicas
- **RN-01 (Unicidad en Escena)**: En `ForestLevel` no debe existir ningún nodo de malla estática `Crystal` huérfano. La escena solo contendrá la instancia oficial de `GodotChronicleProp` gestionada por el controlador del nivel.
- **RN-02 (7 Magicites Arcanos)**: `MagicSpellConfig` y `InventoryCore` definirán los 7 tipos canónicos: `PYRA`, `CRIO`, `FULGOR`, `CEFIRO`, `VITA`, `GRAVITAS`, `LUMEN` (con IDs `magicite_pyra`, `magicite_crio`, etc.).
- **RN-03 (Paridad de Resonancia 7-Elemental)**: `ChronicleCore` y `GodotChronicleProp` responderán con sus 7 colores dedicados y sus mensajes de resonancia correspondientes:
  - `PYRA` -> *"¡Resonancia de Pyra!"* (Naranja/Rojo)
  - `CRIO` -> *"¡Resonancia de Crio!"* (Cian glacial)
  - `FULGOR` -> *"¡Resonancia de Fulgor!"* (Amarillo eléctrico)
  - `CEFIRO` -> *"¡Resonancia de Céfiro!"* (Verde menta esmerilado)
  - `VITA` -> *"¡Resonancia de Vita!"* (Verde vital)
  - `GRAVITAS` -> *"¡Resonancia de Gravitas!"* (Púrpura abisal)
  - `LUMEN` -> *"¡Resonancia de Lumen!"* (Blanco dorado)
- **RN-04 (Altar Oficial en Tutorial y Bosque)**: El Altar de Magia del Stage 5 del tutorial y del Bosque utilizará `GodotChronicleProp` como su representación visual única, interactuando con los 7 elementos.

## 3. Escenarios y Criterios de Aceptación (Gherkin / BDD)
### Escenario 1: Un solo cristal en el bosque
- **Dado** que se carga la escena `ForestLevel`.
- **Cuando** se inspeccionan los nodos 3D hijos de `World`.
- **Entonces** existe exactamente un único nodo de cristal (`DeeplyChronicleProp`), sin instancias estáticas duplicadas de `deeply_chronicle.glb`.

### Escenario 2: Ciclo entre los 7 Magicites Arcanos
- **Dado** que el jugador tiene inicializado su inventario en modo desarrollo.
- **Cuando** presiona la acción de ciclar Magicite ([E] en teclado o [R1] en gamepad) 7 veces consecutivas.
- **Entonces** el Magicite activo rota en orden: `PYRA` -> `CRIO` -> `FULGOR` -> `CEFIRO` -> `VITA` -> `GRAVITAS` -> `LUMEN` -> `PYRA`.

### Escenario 3: Resonancia de los 7 Elementos en el Altar de Crónica
- **Dado** que el Altar de Crónica se encuentra en el mundo.
- **Cuando** recibe el impacto de cualquiera de los 7 hechizos elementales.
- **Entonces** su color, sus luciérnagas y su mensaje flotante cambian al tono y texto representativo de dicho elemento.

## 4. Casos Borde y Manejo de Errores
- Hechizos de impacto nulo o elementos no reconocidos deben caer en el preset neutro ámbar (`Color(0.95, 0.82, 0.40)`).
- `ForestLevel` debe limpiar de forma defensiva cualquier nodo residual `"Crystal"` si existiera en la escena antes de instanciar el prop dinámico.

## 5. Fuera de Alcance (Out of Scope)
- Recetas complejas de fusión de anillos para los 7 hechizos (se difiere a la fase de alquimia avanzada).
