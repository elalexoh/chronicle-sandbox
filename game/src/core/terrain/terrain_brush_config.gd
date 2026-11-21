class_name TerrainBrushConfig
extends RefCounted
## Configuración y catálogo de brochas del pincel Splatmap para diseño de mapas.

enum BrushType {
	GRASS = 0,       ## Base: limpia R/G/B/A hacia 0.0 (restaura suelo y pasto verde)
	DIRT_ROAD = 1,   ## Canal R: Camino de tierra (suprime pasto)
	STONE_PATH = 2,  ## Canal G: Empedrado / piedra (suprime pasto)
	DRY_GRASS = 3,   ## Canal B: Pasto seco / otoñal (tiñe pasto sin suprimirlo)
	SAND_SHORE = 4,  ## Canal A: Arena / orilla de agua (suprime pasto)
}

const DEFAULT_RADIUS: float = 2.5
const DEFAULT_STRENGTH: float = 0.85
const DEFAULT_HARDNESS: float = 0.45
const DEFAULT_RESOLUTION: int = 256
const MIN_RADIUS: float = 0.35
const MAX_RADIUS: float = 20.0

const BRUSH_TARGETS: Dictionary = {
	BrushType.GRASS: Color(0.0, 0.0, 0.0, 0.0),
	BrushType.DIRT_ROAD: Color(1.0, 0.0, 0.0, 0.0),
	BrushType.STONE_PATH: Color(0.0, 1.0, 0.0, 0.0),
	BrushType.DRY_GRASS: Color(0.0, 0.0, 1.0, 0.0),
	BrushType.SAND_SHORE: Color(0.0, 0.0, 0.0, 1.0),
}

const BRUSH_LABELS: Dictionary = {
	BrushType.GRASS: "Pasto Verde",
	BrushType.DIRT_ROAD: "Camino Tierra",
	BrushType.STONE_PATH: "Empedrado",
	BrushType.DRY_GRASS: "Pasto Seco",
	BrushType.SAND_SHORE: "Arena / Orilla",
}

const BRUSH_PREVIEW_COLORS: Dictionary = {
	BrushType.GRASS: Color(0.28, 0.65, 0.26, 1.0),
	BrushType.DIRT_ROAD: Color(0.56, 0.40, 0.24, 1.0),
	BrushType.STONE_PATH: Color(0.54, 0.56, 0.60, 1.0),
	BrushType.DRY_GRASS: Color(0.75, 0.64, 0.24, 1.0),
	BrushType.SAND_SHORE: Color(0.84, 0.77, 0.54, 1.0),
}


static func get_brush_target(brush_type: int) -> Color:
	return BRUSH_TARGETS.get(brush_type, Color(0.0, 0.0, 0.0, 0.0))


static func get_brush_label(brush_type: int) -> String:
	return BRUSH_LABELS.get(brush_type, "Desconocido")


static func get_brush_preview_color(brush_type: int) -> Color:
	return BRUSH_PREVIEW_COLORS.get(brush_type, Color.WHITE)
