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

enum PaintMode {
	TEXTURE = 0, ## Pintado de Splatmap Triplanar sobre CyclopsBlock
	FOLIAGE = 1, ## Instanciación de pasto/follaje en MultiMeshInstance3D
}

enum FoliageMeshMode {
	CROSS_QUAD = 0, ## Malla 3D cruzada (dos planos en X)
	BILLBOARD = 1,  ## Plano billboard orientado a cámara
}

const DEFAULT_RADIUS: float = 2.5
const DEFAULT_STRENGTH: float = 0.85
const DEFAULT_HARDNESS: float = 0.45
const DEFAULT_RESOLUTION: int = 256
const MIN_RADIUS: float = 0.35
const MAX_RADIUS: float = 20.0

const DEFAULT_SPLAT_CHUNK_SIZE: float = 32.0
const DEFAULT_FOLIAGE_CHUNK_SIZE: float = 16.0
const MAX_INSTANCES_PER_CHUNK: int = 4096
const DEFAULT_FOLIAGE_SPACING: float = 0.45
const MIN_FOLIAGE_SPACING: float = 0.15
const MAX_FOLIAGE_SPACING: float = 2.0
const DEFAULT_NORMAL_ALIGN: float = 0.75
const DEFAULT_MIN_UP_DOT: float = 0.55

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
	BrushType.GRASS: Color(0.30, 0.39, 0.30, 1.0),
	BrushType.DIRT_ROAD: Color(0.42, 0.36, 0.30, 1.0),
	BrushType.STONE_PATH: Color(0.44, 0.45, 0.47, 1.0),
	BrushType.DRY_GRASS: Color(0.50, 0.46, 0.34, 1.0),
	BrushType.SAND_SHORE: Color(0.60, 0.57, 0.47, 1.0),
}


static func get_brush_target(brush_type: int) -> Color:
	return BRUSH_TARGETS.get(brush_type, Color(0.0, 0.0, 0.0, 0.0))


static func get_brush_label(brush_type: int) -> String:
	return BRUSH_LABELS.get(brush_type, "Desconocido")


static func get_brush_preview_color(brush_type: int) -> Color:
	return BRUSH_PREVIEW_COLORS.get(brush_type, Color.WHITE)


const FOLIAGE_PRESETS: Dictionary = {
	"green_grass": {
		"id": "green_grass",
		"label": "Pasto Forest (Redondo)",
		"mesh_mode": FoliageMeshMode.BILLBOARD,
		"alpha_texture_path": "res://assets/textures/forest/grass_round.png",
		"base_color": Color(0.30, 0.39, 0.30, 1.0),
		"tip_color": Color(0.34, 0.43, 0.32, 1.0),
		"min_scale": 0.85,
		"max_scale": 1.25,
		"spacing": 0.45,
		"normal_align": 0.35,
		"min_up_dot": 0.55,
		"preview_color": Color(0.30, 0.39, 0.30, 1.0),
	},
	"dry_grass": {
		"id": "dry_grass",
		"label": "Pasto Seco Forest",
		"mesh_mode": FoliageMeshMode.BILLBOARD,
		"alpha_texture_path": "res://assets/textures/forest/grass_round.png",
		"base_color": Color(0.50, 0.46, 0.34, 1.0),
		"tip_color": Color(0.54, 0.50, 0.37, 1.0),
		"min_scale": 0.80,
		"max_scale": 1.20,
		"spacing": 0.50,
		"normal_align": 0.35,
		"min_up_dot": 0.55,
		"preview_color": Color(0.50, 0.46, 0.34, 1.0),
	},
	"tall_billboard": {
		"id": "tall_billboard",
		"label": "Pasto Alto Forest (Fino)",
		"mesh_mode": FoliageMeshMode.BILLBOARD,
		"alpha_texture_path": "res://assets/textures/forest/grass_thin.png",
		"base_color": Color(0.30, 0.39, 0.30, 1.0),
		"tip_color": Color(0.35, 0.44, 0.33, 1.0),
		"min_scale": 0.95,
		"max_scale": 1.40,
		"spacing": 0.55,
		"normal_align": 0.35,
		"min_up_dot": 0.60,
		"preview_color": Color(0.32, 0.41, 0.31, 1.0),
	},
	"flowers": {
		"id": "flowers",
		"label": "Flores Forest",
		"mesh_mode": FoliageMeshMode.CROSS_QUAD,
		"mesh_resource_path": "res://assets/models/forest/forest_flower_multimesh.res",
		"material_path": "res://assets/materials/forest/flower.tres",
		"erase_on_road": false,
		"base_color": Color(0.75, 0.65, 0.42, 1.0),
		"tip_color": Color(0.85, 0.76, 0.52, 1.0),
		"min_scale": 0.85,
		"max_scale": 1.25,
		"height_offset": 0.38,
		"spacing": 0.85,
		"normal_align": 0.35,
		"min_up_dot": 0.55,
		"preview_color": Color(0.88, 0.72, 0.35, 1.0),
	},
}


static func get_foliage_preset_ids() -> Array[String]:
	return ["green_grass", "dry_grass", "tall_billboard", "flowers"]


static func get_foliage_preset(preset_id: String) -> Dictionary:
	return FOLIAGE_PRESETS.get(preset_id, FOLIAGE_PRESETS["green_grass"])
