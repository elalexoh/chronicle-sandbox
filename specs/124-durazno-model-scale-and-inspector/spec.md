# Spec 124: Ajuste de Escala de Durazno y Exposición en Inspector

## Contexto y Problema
Actualmente `GodotCharacterVisualAdapter._build_character_rig()` fija la escala de Durazno en `Vector3(0.55, 0.55, 0.55)` (~1.30 m), lo que hace que se perciba demasiado pequeña frente al entorno del bosque y respecto a la cápsula de colisión (`1.40 m`), además de no estar expuesta en el Inspector.

## Requerimientos Funcionales
- **RF-01 (Nueva escala base de Durazno):** Elevar la escala por defecto de Durazno de `0.55` a `0.68` (~1.60 m de altura) en `CharacterVisualConfig.durazno_model_scale` y aplicarla en `GodotCharacterVisualAdapter._build_character_rig()`.
- **RF-02 (Editor-First / Exposición en Inspector):** Exponer `@export_range(0.3, 1.5, 0.01) var durazno_model_scale: float = 0.68` en `GodotPlayerController` bajo `@export_group("Character Model & Collider")`, con setter reactivo que actualice la escala en tiempo real tanto en el Editor (`@tool`) como en ejecución.
- **RF-03 (Agnóstico a la escena):** Al vivir en `CharacterVisualConfig` / `GodotPlayerController`, la escala `0.68` aplica de forma uniforme en todas las escenas (`Hub`, `Bosque`, `Tutorial`, `Showroom`, `PoC Sandbox`).

## Criterios de Aceptación
1. `CharacterVisualConfig.durazno_model_scale` y `GodotPlayerController.durazno_model_scale` valen `0.68` por defecto.
2. Cambiar `durazno_model_scale` en `GodotPlayerController` actualiza `_model_instance.scale` de `DuraznoCharacter` inmediatamente.
3. `.\test.cmd` pasa al 100% en verde.
