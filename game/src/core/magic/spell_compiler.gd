class_name SpellCompiler
extends RefCounted
## Evaluador recursivo puro (sin SceneTree) que compila un Array[SpellCard]
## de izquierda a derecha en un CastState listo para ser ejecutado en 3D.

const MAX_TRIGGER_DEPTH: int = 8


## Compila un mazo completo de cartas mágicas y retorna el CastState resultante.
static func compile(
	deck: Array[SpellCard],
	initial_state: CastState = null,
	depth: int = 0
) -> CastState:
	var root_state: CastState = initial_state if initial_state != null else CastState.new()
	if deck.is_empty():
		return root_state

	var cursor: int = 0
	while cursor < deck.size():
		var card: SpellCard = deck[cursor]
		if card == null:
			cursor += 1
			continue
		cursor = _evaluate_card_at(deck, cursor, root_state, depth)

	return root_state


## Evalúa una carta en `index` sobre `state` y devuelve el siguiente índice a leer.
static func _evaluate_card_at(
	deck: Array[SpellCard],
	index: int,
	state: CastState,
	depth: int
) -> int:
	var card: SpellCard = deck[index]
	if card == null:
		return index + 1

	match card.type:
		SpellCard.CardType.MODIFIER, SpellCard.CardType.PROJECTILE:
			return card.apply(state, deck, index)
		SpellCard.CardType.MULTICAST:
			return _resolve_multicast(card, deck, index, state, depth)
		SpellCard.CardType.TRIGGER:
			return _resolve_trigger(card, deck, index, state, depth)
		_:
			return card.apply(state, deck, index)


## Resuelve un bloque atómico (0..N modificadores seguidos de 1 acción terminal:
## PROJECTILE, MULTICAST o TRIGGER) heredando los modificadores de `parent_state`.
## Esto permite que:
## - Modificadores ANTES de un MULTICAST se hereden a todas sus ramas.
## - Modificadores DENTRO de una rama afecten solo a esa rama sin contaminar las demás.
static func _evaluate_one_block(
	deck: Array[SpellCard],
	start_index: int,
	parent_state: CastState,
	depth: int
) -> Dictionary:
	var branch_state: CastState = parent_state.duplicate_branch_state()
	var cursor: int = start_index

	while cursor < deck.size():
		var card: SpellCard = deck[cursor]
		if card == null:
			cursor += 1
			continue

		if card.type == SpellCard.CardType.MODIFIER:
			cursor = card.apply(branch_state, deck, cursor)
			continue

		## Al encontrar la primera carta de acción (PROJECTILE, MULTICAST o TRIGGER),
		## la evaluamos y cerramos este bloque atómico.
		cursor = _evaluate_card_at(deck, cursor, branch_state, depth)
		break

	return {
		"next_index": cursor,
		"state": branch_state,
	}


## Recursión de MULTICAST:
## 1. Aplica el costo y spread_angle del propio Multicast al `state`.
## 2. Evalúa hasta `cast_count` bloques independientes heredando `state` (modificadores previos).
## 3. Si faltan cartas al final del mazo, se detiene limpiamente sin error.
## 4. Distribuye simétricamente el ángulo de dispersión entre los proyectiles generados.
static func _resolve_multicast(
	card: SpellCard,
	deck: Array[SpellCard],
	index: int,
	state: CastState,
	depth: int
) -> int:
	var cursor: int = card.apply(state, deck, index)
	var cast_count: int = 3
	if card is MulticastSpellCard:
		cast_count = maxi(1, (card as MulticastSpellCard).cast_count)

	var branch_states: Array[CastState] = []
	for _i in range(cast_count):
		if cursor >= deck.size():
			break
		var block_result: Dictionary = _evaluate_one_block(deck, cursor, state, depth)
		cursor = int(block_result.get("next_index", cursor + 1))
		var b_state: CastState = block_result.get("state") as CastState
		if b_state != null and not b_state.projectiles.is_empty():
			branch_states.append(b_state)
		elif b_state != null:
			## Incluso si la rama solo contenía modificadores sin proyectil, sumamos su costo.
			state.total_mana_cost += b_state.total_mana_cost
			state.total_cast_delay += b_state.total_cast_delay

	var total_branches: int = branch_states.size()
	var total_spread: float = state.spread_angle
	for b_idx in range(total_branches):
		var b_state: CastState = branch_states[b_idx]
		var offset_deg: float = 0.0
		if total_branches > 1 and total_spread > 0.0:
			var t: float = float(b_idx) / float(total_branches - 1)
			offset_deg = lerpf(-total_spread * 0.5, total_spread * 0.5, t)

		for proj in b_state.projectiles:
			proj["angle_offset_deg"] = float(proj.get("angle_offset_deg", 0.0)) + offset_deg

		state.merge_branch_result(b_state)

	return cursor


## Recursión de TRIGGER:
## 1. Aplica el costo del Trigger al `state`.
## 2. Evalúa el bloque inmediatamente siguiente como PROYECTIL PORTADOR (heredando modificadores previos).
## 3. Si hay más cartas después del portador y no se excede MAX_TRIGGER_DEPTH,
##    evalúa el siguiente bloque como SUB-ÁRBOL (`on_hit_state`) con estado limpio propio
##    y lo adjunta a cada proyectil del portador.
static func _resolve_trigger(
	card: SpellCard,
	deck: Array[SpellCard],
	index: int,
	state: CastState,
	depth: int
) -> int:
	var cursor: int = card.apply(state, deck, index)
	if cursor >= deck.size():
		return cursor

	var carrier_result: Dictionary = _evaluate_one_block(deck, cursor, state, depth + 1)
	cursor = int(carrier_result.get("next_index", cursor + 1))
	var carrier_state: CastState = carrier_result.get("state") as CastState
	if carrier_state == null:
		return cursor

	if not carrier_state.projectiles.is_empty() and cursor < deck.size() and depth < MAX_TRIGGER_DEPTH:
		var payload_result: Dictionary = _evaluate_one_block(deck, cursor, CastState.new(), depth + 1)
		cursor = int(payload_result.get("next_index", cursor + 1))
		var payload_state: CastState = payload_result.get("state") as CastState
		if payload_state != null:
			state.total_mana_cost += payload_state.total_mana_cost
			state.total_cast_delay += payload_state.total_cast_delay
			if not payload_state.projectiles.is_empty():
				for proj in carrier_state.projectiles:
					proj["on_hit_state"] = payload_state

	state.merge_branch_result(carrier_state)
	return cursor
