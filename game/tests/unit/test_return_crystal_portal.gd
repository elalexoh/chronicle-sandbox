extends GutTestLite
## Pruebas unitarias para ReturnCrystalPortal y retorno unificado al Hub.

func test_portal_instantiates_and_builds_nodes() -> void:
	var portal := ReturnCrystalPortal.new()
	assert_not_null(portal, "ReturnCrystalPortal debe instanciarse")
	portal._ready()

	var arch: MeshInstance3D = portal.get_node_or_null("ArchMesh") as MeshInstance3D
	assert_not_null(arch, "Debe poseer ArchMesh")

	var crystal: MeshInstance3D = portal.get_node_or_null("FloatingCrystal") as MeshInstance3D
	assert_not_null(crystal, "Debe poseer FloatingCrystal")

	var label: Label3D = portal.get_node_or_null("PortalLabel") as Label3D
	assert_not_null(label, "Debe poseer PortalLabel")

	var trigger: Area3D = portal.get_node_or_null("PortalTrigger") as Area3D
	assert_not_null(trigger, "Debe poseer PortalTrigger")

	portal.free()


func test_portal_proximity_detection() -> void:
	var portal := ReturnCrystalPortal.new()
	portal._ready()

	assert_false(portal.is_player_near(), "Inicialmente no debe haber jugador cerca")

	var dummy_body := CharacterBody3D.new()
	portal._on_body_entered(dummy_body)
	assert_true(portal.is_player_near(), "Al entrar un CharacterBody3D debe detectar proximidad")

	portal._on_body_exited(dummy_body)
	assert_false(portal.is_player_near(), "Al salir debe limpiar la proximidad")

	dummy_body.free()
	portal.free()
