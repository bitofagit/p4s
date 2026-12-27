class_name ShipFactory
extends Object

## Procedural low-poly hulls so the fleet reads at a glance.


static func make_ship(kind: String, team: int) -> Node3D:
	var root := Node3D.new()
	root.name = "Ship_%s" % kind
	var hull := Color("3ee0ff") if team == CubeDefs.TEAM_PLAYER else Color("ff4d6d")
	var trim := Color("d8f6ff") if team == CubeDefs.TEAM_PLAYER else Color("ffd0d6")
	var dark := hull.darkened(0.45)
	match kind:
		"flagship":
			_box(root, Vector3(0.95, 0.28, 1.35), hull)
			_box(root, Vector3(0.42, 0.32, 0.42), trim, Vector3(0, 0.22, -0.15))
			_box(root, Vector3(1.45, 0.06, 0.28), dark, Vector3(0, 0.02, 0.1))
			_box(root, Vector3(0.18, 0.18, 0.55), trim, Vector3(0, 0.08, 0.55))
		"cruiser":
			_box(root, Vector3(0.55, 0.22, 1.25), hull)
			_box(root, Vector3(1.15, 0.05, 0.22), dark, Vector3(0, 0, 0.05))
			_box(root, Vector3(0.22, 0.22, 0.28), trim, Vector3(0, 0.16, -0.2))
		"fighter":
			_box(root, Vector3(0.32, 0.14, 0.85), hull)
			_box(root, Vector3(1.05, 0.04, 0.22), dark, Vector3(0, 0, 0.08))
			_prism_nose(root, hull, 0.28)
		"bomber":
			_box(root, Vector3(0.7, 0.28, 0.95), hull)
			_box(root, Vector3(1.25, 0.08, 0.35), dark, Vector3(0, -0.02, 0.05))
			_box(root, Vector3(0.22, 0.22, 0.22), Color("ffe66d"), Vector3(0.28, -0.12, 0.2))
			_box(root, Vector3(0.22, 0.22, 0.22), Color("ffe66d"), Vector3(-0.28, -0.12, 0.2))
		_:
			_box(root, Vector3(0.22, 0.1, 0.7), hull)
			_box(root, Vector3(0.7, 0.03, 0.16), dark, Vector3(0, 0, 0.05))
			_prism_nose(root, trim, 0.22)
	_engine(root, hull, kind)
	var halo := MeshInstance3D.new()
	var halo_mesh := SphereMesh.new()
	halo_mesh.radius = 0.55 if kind == "flagship" else 0.42
	halo_mesh.height = halo_mesh.radius * 2.0
	halo.mesh = halo_mesh
	var halo_mat := StandardMaterial3D.new()
	halo_mat.albedo_color = Color(hull.r, hull.g, hull.b, 0.16)
	halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo_mat.emission_enabled = true
	halo_mat.emission = hull
	halo_mat.emission_energy_multiplier = 1.4
	halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo.material_override = halo_mat
	root.add_child(halo)
	var light := OmniLight3D.new()
	light.light_color = hull
	light.light_energy = 2.4
	light.omni_range = 3.2
	light.position = Vector3(0, 0.1, 0.45)
	root.add_child(light)
	root.scale = Vector3.ONE * (1.85 if kind == "flagship" else 1.65)
	return root


static func _mat(color: Color, emit: float = 0.55) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = 0.55
	m.roughness = 0.28
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = emit
	return m


static func _box(parent: Node3D, size: Vector3, color: Color, pos: Vector3 = Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = _mat(color)
	mi.position = pos
	parent.add_child(mi)


static func _prism_nose(parent: Node3D, color: Color, length: float) -> void:
	var mi := MeshInstance3D.new()
	var mesh := PrismMesh.new()
	mesh.size = Vector3(0.22, length, 0.16)
	mi.mesh = mesh
	mi.material_override = _mat(color, 0.8)
	mi.rotation_degrees = Vector3(90, 0, 0)
	mi.position = Vector3(0, 0, -0.48)
	parent.add_child(mi)


static func _engine(parent: Node3D, color: Color, kind: String) -> void:
	var mi := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.09 if kind != "flagship" else 0.13
	mesh.height = mesh.radius * 2.0
	mi.mesh = mesh
	var glow := color.lightened(0.35)
	mi.material_override = _mat(glow, 2.4)
	mi.position = Vector3(0, 0, 0.62 if kind != "scout" else 0.4)
	parent.add_child(mi)
