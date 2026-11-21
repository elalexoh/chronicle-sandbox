class_name TestHudPixelScaleIndependence
extends GutTestLite
## Pruebas unitarias para validar que los HUDs CanvasLayer de entidades 3D
## se adjuntan fuera de cualquier SubViewport de pixelado y se limpian al salir del árbol.


func _has_subviewport_ancestor(node: Node) -> bool:
	var curr: Node = node.get_parent()
	while curr != null:
		if curr is SubViewport and not (curr is Window):
			return true
		curr = curr.get_parent()
	return false


func test_resolve_hud_host_returns_outer_host_when_inside_subviewport() -> void:
	var level_root := Node3D.new()
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.stretch_shrink = 4
	var sv := SubViewport.new()
	var world := Node3D.new()
	var entity := Node3D.new()

	level_root.add_child(svc)
	svc.add_child(sv)
	sv.add_child(world)
	world.add_child(entity)

	var host: Node = HudViewportHostHelper.resolve_hud_host(entity)
	assert_eq(host, level_root, "El anfitrión resuelto debe ser el nodo padre fuera del SubViewportContainer")

	level_root.free()


func test_resolve_hud_host_handles_nested_subviewports() -> void:
	var outer_root := Node3D.new()
	var svc_outer := SubViewportContainer.new()
	var sv_outer := SubViewport.new()
	var svc_inner := SubViewportContainer.new()
	var sv_inner := SubViewport.new()
	var entity := Node3D.new()

	outer_root.add_child(svc_outer)
	svc_outer.add_child(sv_outer)
	sv_outer.add_child(svc_inner)
	svc_inner.add_child(sv_inner)
	sv_inner.add_child(entity)

	var host: Node = HudViewportHostHelper.resolve_hud_host(entity)
	assert_eq(host, outer_root, "Con SubViewports anidados, debe resolver hasta el anfitrión más externo")

	outer_root.free()


func test_resolve_hud_host_fallbacks_to_owner_without_subviewport() -> void:
	var scene_root := Node3D.new()
	var entity := Node3D.new()
	scene_root.add_child(entity)

	var host: Node = HudViewportHostHelper.resolve_hud_host(entity)
	assert_eq(host, entity, "Sin SubViewport intermedio, el anfitrión debe ser la propia entidad")

	scene_root.free()


func test_player_health_hud_mounts_outside_subviewport_and_detaches_on_exit() -> void:
	var level_root := Node3D.new()
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.stretch_shrink = 4
	var sv := SubViewport.new()
	var world := Node3D.new()
	var player := GodotPlayerController.new()

	level_root.add_child(svc)
	svc.add_child(sv)
	sv.add_child(world)
	world.add_child(player)
	player._ready()

	var hud: GodotPlayerHealthHud = player.get_player_hp_hud()
	assert_not_null(hud, "GodotPlayerController debe crear GodotPlayerHealthHud")
	assert_eq(hud.get_parent(), level_root, "GodotPlayerHealthHud debe adjuntarse fuera del SubViewport")
	assert_false(_has_subviewport_ancestor(hud), "GodotPlayerHealthHud no debe tener ningún SubViewport como ancestro")

	# Al cambiar pixelado (stretch_shrink), el HUD sigue fuera del SubViewport
	svc.stretch_shrink = 8
	assert_eq(hud.get_parent(), level_root, "El HUD permanece fuera del SubViewport al cambiar stretch_shrink")

	# Al salir del árbol, el HUD se desvincula y programa su liberación
	player._exit_tree()
	assert_null(hud.get_parent(), "El HUD debe desvincularse de level_root al salir el jugador del árbol")
	assert_true(hud.is_queued_for_deletion(), "El HUD debe programarse para liberación al salir el jugador")
	assert_null(player.get_player_hp_hud(), "La referencia interna del HUD debe limpiarse en _exit_tree")

	hud.free()
	level_root.free()


func test_wyvern_boss_huds_mount_outside_subviewport_and_detach_on_exit() -> void:
	var level_root := Node3D.new()
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.stretch_shrink = 6
	var sv := SubViewport.new()
	var world := Node3D.new()
	var wyvern := GodotWyvernBoss.new()
	wyvern.enable_combat = true
	wyvern.show_boss_hp_bar = true
	wyvern.show_reset_debug_panel = true

	level_root.add_child(svc)
	svc.add_child(sv)
	sv.add_child(world)
	world.add_child(wyvern)
	wyvern._ready()

	var boss_bar: GodotBossHealthBar = wyvern.get_health_bar()
	assert_not_null(boss_bar, "GodotWyvernBoss debe crear GodotBossHealthBar")
	assert_eq(boss_bar.get_parent(), level_root, "GodotBossHealthBar debe adjuntarse fuera del SubViewport")
	assert_false(_has_subviewport_ancestor(boss_bar), "GodotBossHealthBar no debe tener SubViewport como ancestro")

	var reset_layer: Node = level_root.get_node_or_null("BossResetDebugLayer")
	assert_not_null(reset_layer, "BossResetDebugLayer también debe adjuntarse fuera del SubViewport")

	# Limpieza al salir del árbol
	wyvern._exit_tree()
	assert_null(boss_bar.get_parent(), "GodotBossHealthBar debe desvincularse al salir el Wyvern del árbol")
	assert_true(boss_bar.is_queued_for_deletion(), "GodotBossHealthBar debe programarse para liberación")
	assert_null(reset_layer.get_parent(), "BossResetDebugLayer debe desvincularse al salir el Wyvern")
	assert_true(reset_layer.is_queued_for_deletion(), "BossResetDebugLayer debe programarse para liberación")

	boss_bar.free()
	reset_layer.free()
	level_root.free()
