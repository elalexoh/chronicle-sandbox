# Spec 169: Cluster de Complementos de Prado en Blender (`terrain_meadow_props_cluster.blend`)

## 1. Propósito
Crear un archivo `.blend` dedicado (`blender/terrain_meadow_props_cluster.blend`) con complementos estilizados Low-Poly Nintendo DS para poblar el prado y el terreno del proyecto, manteniendo paleta atenuada/cel-shaded coherente con el follaje y suelo del plugin.

## 2. Catálogo de Activos a Modelar
Cada asset es un objeto limpio (o jerarquía unida en una única malla por variante) con pivote en su base (`Z = 0.0`), escala real en metros y transformación aplicada (`Scale = 1, 1, 1`):

1. **Arbustos (3 variantes, ~0.70–0.95 m alto)**:
   - `bush_green`: arbusto frondoso de cúmulos Low-Poly en paleta verde atenuada (`#4C634C` / `#586E52`).
   - `bush_flowers`: variante con ramilletes de flores pequeñas amarillas/blancas/rosadas incrustadas en la copa.
   - `bush_berries`: variante con racimos de moras violáceo-azuladas oscuras (`#3A2D4F` / `#4E3D6B`) y hojas de contraste.
2. **Hongos / Setas (2 variantes, ~0.25–0.38 m alto)**:
   - `mushroom_red_cluster`: grupo de 3 hongos estilizados de sombrero rojo atenuado con motas crema y tallos claros.
   - `mushroom_forest_cluster`: grupo de 3 hongos de bosque en tonos ocre/beige suave.
3. **Piedras Altas de Prado (3 variantes, ~0.55–1.10 m alto)**:
   - `rock_tall_a`, `rock_tall_b`, `rock_tall_c`: rocas/monolitos estilizados facetados (Low-Poly) más altos que anchos, en gris pizarra cálido atenuado con variación sutil de musgo en la base o facetas superiores.
4. **Lechugas y Manzanas (2–3 variantes, ~0.22–0.35 m)**:
   - `lettuce_head`: cabeza de lechuga/col Low-Poly con hojas exteriores abiertas y corazón verde claro.
   - `apple_single`: manzana estilizada roja atenuada con tallo y hojita verde.
   - `apple_cluster`: pequeño grupo de 3 manzanas caídas en el suelo listas para dispersar.

## 3. Criterios de Aceptación
- Archivo guardado en `e:\www\Deeply\clone-ffcc\blender\terrain_meadow_props_cluster.blend`.
- Todos los objetos organizados en una colección dedicada `Terrain_Meadow_Props`, alineados en fila para inspección cómoda, con pivote en `Z = 0` (`min_z ≈ 0.0`) y escala aplicada.
- Materiales estilizados mate/cel-shaded (`Roughness = 1.0`, `Specular = 0.0`) en paleta atenuada coherente con el prado.
- Verificación visual mediante captura de viewport (`look`) en Blender.
