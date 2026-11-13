class_name PaintedStrokesGenerator
extends RefCounted
## Generador determinista de texturas de pinceladas (strokes) para el estilo pictórico "Painted Valley".
## Port fiel de src/valley/strokes.js: utiliza el PRNG Mulberry32 y rasterización de elipses toroidales (seamless).

const DEFAULT_SEED: int = 8128
const DEFAULT_SIZE: int = 512


class Mulberry32:
	extends RefCounted
	var _state: int = 0

	func _init(seed_val: int) -> void:
		_state = seed_val & 0xFFFFFFFF

	func next_float() -> float:
		_state = (_state + 0x6D2B79F5) & 0xFFFFFFFF
		var t: int = _state
		var t1: int = (t ^ (t >> 15)) & 0xFFFFFFFF
		var t2: int = (t | 1) & 0xFFFFFFFF
		t = ((t1 * t2) & 0xFFFFFFFF)
		var t3: int = (t ^ (t >> 7)) & 0xFFFFFFFF
		var t4: int = (t | 61) & 0xFFFFFFFF
		t = (t ^ ((t3 * t4) & 0xFFFFFFFF)) & 0xFFFFFFFF
		var res: int = (t ^ (t >> 14)) & 0xFFFFFFFF
		return float(res) / 4294967296.0


static func generate_image(size: int = DEFAULT_SIZE, seed_val: int = DEFAULT_SEED) -> Image:
	var rng := Mulberry32.new(seed_val)
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(128.0 / 255.0, 0.0, 0.0, 1.0))

	# 1. 70 parches suaves anchos (broad soft patches)
	for i in range(70):
		var cx := rng.next_float() * float(size)
		var cy := rng.next_float() * float(size)
		var rx := 26.0 + rng.next_float() * 44.0
		var ry := 12.0 + rng.next_float() * 20.0
		var turn := rng.next_float() * PI
		var tone := 86.0 if rng.next_float() < 0.5 else 172.0
		_draw_mark(img, size, cx, cy, rx, ry, turn, tone / 255.0, 0.5, false)

	# 2. 420 trazos medios (directional strokes)
	for i in range(420):
		var cx := rng.next_float() * float(size)
		var cy := rng.next_float() * float(size)
		var rx := 7.0 + rng.next_float() * 16.0
		var ry := 2.0 + rng.next_float() * 4.0
		var turn := rng.next_float() * PI
		var tone := 40.0 + rng.next_float() * 60.0 if rng.next_float() < 0.52 else 160.0 + rng.next_float() * 80.0
		_draw_mark(img, size, cx, cy, rx, ry, turn, tone / 255.0, 0.85, false)

	# 3. 900 dabs pequeños de grano (small paint dabs)
	for i in range(900):
		var cx := rng.next_float() * float(size)
		var cy := rng.next_float() * float(size)
		var rx := 2.0 + rng.next_float() * 4.0
		var ry := 1.0 + rng.next_float() * 2.0
		var turn := rng.next_float() * PI
		var tone := 30.0 + rng.next_float() * 60.0 if rng.next_float() < 0.5 else 170.0 + rng.next_float() * 85.0
		_draw_mark(img, size, cx, cy, rx, ry, turn, tone / 255.0, 1.0, false)

	# 4. Piedras en canal azul en grupos sueltos (stones in blue channel)
	for k in range(9):
		var group_x := rng.next_float() * float(size)
		var group_y := rng.next_float() * float(size)
		var count: int = 2 + int(floor(rng.next_float() * 5.0))
		for i in range(count):
			var cx := group_x + (rng.next_float() - 0.5) * 90.0
			var cy := group_y + (rng.next_float() - 0.5) * 90.0
			var rx := 4.0 + rng.next_float() * 9.0
			var ry := 3.0 + rng.next_float() * 5.0
			var turn := rng.next_float() * PI
			_draw_mark(img, size, cx, cy, rx, ry, turn, 1.0, 1.0, true)

	return img


static func generate_texture(size: int = DEFAULT_SIZE, seed_val: int = DEFAULT_SEED) -> ImageTexture:
	var img := generate_image(size, seed_val)
	return ImageTexture.create_from_image(img)


static func _draw_mark(
	img: Image,
	size: int,
	cx: float,
	cy: float,
	rx: float,
	ry: float,
	turn: float,
	target_val: float,
	alpha: float,
	is_stone_blue: bool
) -> void:
	var cos_t := cos(-turn)
	var sin_t := sin(-turn)
	var max_r := maxf(rx, ry)
	var radius_int := int(ceil(max_r))
	var rx_sq := rx * rx
	var ry_sq := ry * ry
	if rx_sq <= 0.0001 or ry_sq <= 0.0001:
		return

	# Rasterizar con toroidal wrapping para seamless
	for dy_i in range(-radius_int, radius_int + 1):
		var py := float(dy_i)
		for dx_i in range(-radius_int, radius_int + 1):
			var px := float(dx_i)
			# Rotar punto al espacio local de la elipse
			var u := px * cos_t - py * sin_t
			var v := px * sin_t + py * cos_t
			if (u * u) / rx_sq + (v * v) / ry_sq <= 1.0:
				var target_x := int(floor(cx + px)) % size
				var target_y := int(floor(cy + py)) % size
				if target_x < 0:
					target_x += size
				if target_y < 0:
					target_y += size

				var prev_col := img.get_pixel(target_x, target_y)
				if is_stone_blue:
					# Modo aditivo sobre canal azul (piedras)
					var new_b := clampf(prev_col.b + target_val * alpha, 0.0, 1.0)
					img.set_pixel(target_x, target_y, Color(prev_col.r, prev_col.g, new_b, 1.0))
				else:
					# Mezcla alpha sobre canal rojo (tono de pincelada)
					var new_r := lerpf(prev_col.r, target_val, alpha)
					img.set_pixel(target_x, target_y, Color(new_r, prev_col.g, prev_col.b, 1.0))
