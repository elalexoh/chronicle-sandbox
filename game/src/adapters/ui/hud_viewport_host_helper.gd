class_name HudViewportHostHelper
extends RefCounted
## Resuelve el nodo anfitrión externo para HUDs CanvasLayer creados por entidades 3D,
## evitando que queden dentro de un SubViewport de pixelado (stretch_shrink).


## Devuelve el ancestro externo fuera de cualquier SubViewport/SubViewportContainer,
## o el propio owner_node si no está dentro de un SubViewport de pixelado.
static func resolve_hud_host(owner_node: Node) -> Node:
	if owner_node == null:
		return null

	var outer_host: Node = null
	var curr: Node = owner_node
	while curr != null:
		if curr is SubViewport and not (curr is Window):
			var vp_parent: Node = curr.get_parent()
			if vp_parent is SubViewportContainer:
				var container_parent: Node = vp_parent.get_parent()
				if container_parent != null:
					outer_host = container_parent
				else:
					outer_host = vp_parent
			elif vp_parent != null:
				outer_host = vp_parent
		curr = curr.get_parent()

	if outer_host != null:
		return outer_host
	return owner_node


## Adjunta hud_layer al anfitrión externo resuelto para owner_node.
static func attach_hud_layer(owner_node: Node, hud_layer: CanvasLayer) -> Node:
	if owner_node == null or hud_layer == null:
		return null
	var host: Node = resolve_hud_host(owner_node)
	if host == null:
		return null
	if hud_layer.get_parent() != host:
		if hud_layer.get_parent() != null:
			hud_layer.get_parent().remove_child(hud_layer)
		if host != owner_node and host.is_inside_tree() and not host.is_node_ready():
			host.call_deferred("add_child", hud_layer)
		else:
			host.add_child(hud_layer)
	return host


## Desvincula y libera de forma segura un CanvasLayer adjuntado externamente.
static func detach_hud_layer(hud_layer: CanvasLayer) -> void:
	if hud_layer == null or not is_instance_valid(hud_layer):
		return
	var parent: Node = hud_layer.get_parent()
	if parent != null and is_instance_valid(parent):
		if not parent.is_inside_tree():
			parent.remove_child(hud_layer)
		else:
			parent.remove_child.call_deferred(hud_layer)
	hud_layer.visible = false
	hud_layer.queue_free()
