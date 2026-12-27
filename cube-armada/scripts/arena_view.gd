class_name ArenaView
extends Node3D

## Inner Rubik shell, slice ghost, portals, pickups, and range markers.

var stickers_root: Node3D
var slice_ghost: MeshInstance3D
var markers_root: Node3D
var portal_root: Node3D
var pickup_root: Node3D
var wave_plane: MeshInstance3D


func build() -> void:
	stickers_root = Node3D.new()
	stickers_root.name = "Stickers"
	add_child(stickers_root)
	markers_root = Node3D.new()
	markers_root.name = "Markers"
	add_child(markers_root)
	portal_root = Node3D.new()
	portal_root.name = "Portals"
	add_child(portal_root)
	pickup_root = Node3D.new()
	pickup_root.name = "Pickups"
	add_child(pickup_root)
	_build_shell()
	_build_frame()
	_build_lattice()
	_build_slice_ghost()
	_build_wave_plane()
	_build_stars()
	_build_nebula()


func _mat(color: Color, emit: float, alpha: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color.r, color.g, color.b, alpha)
	m.metallic = 0.15
	m.roughness = 0.35
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = emit
	if alpha < 0.999:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _build_shell() -> void:
	var extent := CubeDefs.cube_half_extent()
	var sticker := CubeDefs.CELL * 0.86
	var gap_origin := -CubeDefs.HALF * CubeDefs.CELL
	# Inner faces: player looks at the coloured stickers from inside.
	_face_grid(Vector3(extent, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1), CubeDefs.FACE_COLORS["px"], sticker, gap_origin)
	_face_grid(Vector3(-extent, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1), CubeDefs.FACE_COLORS["nx"], sticker, gap_origin)
	_face_grid(Vector3(0, extent, 0), Vector3(1, 0, 0), Vector3(0, 0, 1), CubeDefs.FACE_COLORS["py"], sticker, gap_origin)
	_face_grid(Vector3(0, -extent, 0), Vector3(1, 0, 0), Vector3(0, 0, -1), CubeDefs.FACE_COLORS["ny"], sticker, gap_origin)
	_face_grid(Vector3(0, 0, extent), Vector3(1, 0, 0), Vector3(0, 1, 0), CubeDefs.FACE_COLORS["pz"], sticker, gap_origin)
	_face_grid(Vector3(0, 0, -extent), Vector3(-1, 0, 0), Vector3(0, 1, 0), CubeDefs.FACE_COLORS["nz"], sticker, gap_origin)


func _face_grid(center: Vector3, axis_u: Vector3, axis_v: Vector3, color: Color, sticker: float, _gap_origin: float) -> void:
	var n := CubeDefs.SIZE
	for i in range(n):
		for j in range(n):
			var u := (float(i) - CubeDefs.HALF) * CubeDefs.CELL
			var v := (float(j) - CubeDefs.HALF) * CubeDefs.CELL
			var mi := MeshInstance3D.new()
			var mesh := BoxMesh.new()
			# Thin sticker facing inward.
			var thickness := 0.08
			if absf(center.x) > 0.1:
				mesh.size = Vector3(thickness, sticker, sticker)
			elif absf(center.y) > 0.1:
				mesh.size = Vector3(sticker, thickness, sticker)
			else:
				mesh.size = Vector3(sticker, sticker, thickness)
			mi.mesh = mesh
			mi.material_override = _mat(color, 0.7, 0.22)
			mi.position = center + axis_u * u + axis_v * v
			stickers_root.add_child(mi)


func _build_frame() -> void:
	var e := CubeDefs.cube_half_extent() + 0.12
	var col := Color("8be9ff")
	var edges := [
		[Vector3(-e, -e, -e), Vector3(e, -e, -e)],
		[Vector3(-e, -e, e), Vector3(e, -e, e)],
		[Vector3(-e, e, -e), Vector3(e, e, -e)],
		[Vector3(-e, e, e), Vector3(e, e, e)],
		[Vector3(-e, -e, -e), Vector3(-e, e, -e)],
		[Vector3(e, -e, -e), Vector3(e, e, -e)],
		[Vector3(-e, -e, e), Vector3(-e, e, e)],
		[Vector3(e, -e, e), Vector3(e, e, e)],
		[Vector3(-e, -e, -e), Vector3(-e, -e, e)],
		[Vector3(e, -e, -e), Vector3(e, -e, e)],
		[Vector3(-e, e, -e), Vector3(-e, e, e)],
		[Vector3(e, e, -e), Vector3(e, e, e)],
	]
	for pair in edges:
		_edge_beam(pair[0], pair[1], col)


func _edge_beam(a: Vector3, b: Vector3, color: Color) -> void:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	var delta := b - a
	var length := delta.length()
	mesh.size = Vector3(0.07, 0.07, length)
	mi.mesh = mesh
	mi.material_override = _mat(color, 1.8)
	mi.position = (a + b) * 0.5
	var up := Vector3.UP if absf(delta.normalized().dot(Vector3.UP)) < 0.95 else Vector3.RIGHT
	mi.look_at_from_position(mi.position, b, up)
	add_child(mi)


func _build_lattice() -> void:
	var col := Color(0.45, 0.75, 1.0, 0.16)
	var mat := _mat(col, 0.4, 0.16)
	var half := CubeDefs.HALF * CubeDefs.CELL
	var span := CubeDefs.CELL * float(CubeDefs.SIZE - 1)
	# Sparse inner rails so the 10×10×10 volume reads without hiding ships.
	for i in range(CubeDefs.SIZE):
		var t := (float(i) - CubeDefs.HALF) * CubeDefs.CELL
		_rail(Vector3(t, -half, -half), Vector3(t, -half, half), mat, span)
		_rail(Vector3(-half, t, -half), Vector3(half, t, -half), mat, span)
		_rail(Vector3(-half, -half, t), Vector3(-half, half, t), mat, span)


func _rail(a: Vector3, b: Vector3, mat: StandardMaterial3D, _span: float) -> void:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	var delta := b - a
	mesh.size = Vector3(0.018, 0.018, delta.length())
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = (a + b) * 0.5
	var up := Vector3.UP if absf(delta.normalized().dot(Vector3.UP)) < 0.95 else Vector3.RIGHT
	mi.look_at_from_position(mi.position, b, up)
	add_child(mi)


func _build_nebula() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in range(18):
		var mi := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = rng.randf_range(3.5, 8.0)
		mesh.height = mesh.radius * 2.0
		mi.mesh = mesh
		var c := Color("3a1d6e") if i % 2 == 0 else Color("123a5c")
		mi.material_override = _mat(c, 0.35, 0.08)
		var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized()
		mi.position = dir * rng.randf_range(34.0, 48.0)
		add_child(mi)


func _build_slice_ghost() -> void:
	slice_ghost = MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(CubeDefs.CELL * 9.6, CubeDefs.CELL * 9.6, 0.06)
	slice_ghost.mesh = mesh
	slice_ghost.material_override = _mat(Color("7af0ff"), 1.4, 0.18)
	slice_ghost.visible = false
	add_child(slice_ghost)


func _build_wave_plane() -> void:
	wave_plane = MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(CubeDefs.CELL * 9.8, CubeDefs.CELL * 9.8, 0.12)
	wave_plane.mesh = mesh
	wave_plane.material_override = _mat(Color("ffe66d"), 3.2, 0.35)
	wave_plane.visible = false
	add_child(wave_plane)


func _build_stars() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in range(180):
		var mi := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = rng.randf_range(0.03, 0.09)
		mesh.height = mesh.radius * 2.0
		mi.mesh = mesh
		var c := Color(0.7, 0.85, 1.0) if rng.randf() > 0.2 else Color(1.0, 0.85, 0.6)
		mi.material_override = _mat(c, 2.0)
		var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized()
		mi.position = dir * rng.randf_range(28.0, 55.0)
		add_child(mi)


func show_slice(axis: int, index: int, tint: Color = Color("7af0ff")) -> void:
	slice_ghost.visible = true
	slice_ghost.material_override = _mat(tint, 1.6, 0.2)
	var w := CubeDefs.cell_to_world(Vector3i(index, index, index))
	match axis:
		0:
			slice_ghost.rotation_degrees = Vector3(0, 90, 0)
			slice_ghost.position = Vector3(w.x, 0, 0)
		1:
			slice_ghost.rotation_degrees = Vector3(90, 0, 0)
			slice_ghost.position = Vector3(0, w.y, 0)
		_:
			slice_ghost.rotation_degrees = Vector3.ZERO
			slice_ghost.position = Vector3(0, 0, w.z)


func hide_slice() -> void:
	slice_ghost.visible = false


func clear_markers() -> void:
	for c in markers_root.get_children():
		c.queue_free()


func show_cells(cells: Array, color: Color) -> void:
	for item in cells:
		var cell: Vector3i = item
		var mi := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(CubeDefs.CELL * 0.78, 0.08, CubeDefs.CELL * 0.78)
		mi.mesh = mesh
		mi.material_override = _mat(color, 2.4, 0.55)
		mi.position = CubeDefs.cell_to_world(cell)
		markers_root.add_child(mi)


func refresh_portals(portals: Array[Vector3i]) -> void:
	for c in portal_root.get_children():
		c.queue_free()
	var colors := [Color("c77dff"), Color("80ffdb")]
	for i in range(portals.size()):
		var ring := MeshInstance3D.new()
		var mesh := TorusMesh.new()
		mesh.inner_radius = 0.28
		mesh.outer_radius = 0.46
		ring.mesh = mesh
		ring.material_override = _mat(colors[i % 2], 2.6)
		ring.position = CubeDefs.cell_to_world(portals[i])
		portal_root.add_child(ring)
		var light := OmniLight3D.new()
		light.light_color = colors[i % 2]
		light.light_energy = 2.2
		light.omni_range = 3.0
		ring.add_child(light)


func refresh_pickups(pickups: Dictionary) -> void:
	for c in pickup_root.get_children():
		c.queue_free()
	var palette := {
		"spin": Color("7af0ff"),
		"mirror": Color("ff9f1c"),
		"portal": Color("c77dff"),
		"repair": Color("80ff72"),
	}
	for cell in pickups:
		var kind: String = str(pickups[cell])
		var mi := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 0.28
		mesh.height = 0.56
		mi.mesh = mesh
		mi.material_override = _mat(palette.get(kind, Color.WHITE), 3.4)
		mi.position = CubeDefs.cell_to_world(cell)
		pickup_root.add_child(mi)


func place_wave(axis: int, t: float) -> void:
	wave_plane.visible = true
	var span := CubeDefs.CELL * float(CubeDefs.SIZE - 1)
	var pos := lerpf(-span * 0.5, span * 0.5, t)
	match axis:
		0:
			wave_plane.rotation_degrees = Vector3(0, 90, 0)
			wave_plane.position = Vector3(pos, 0, 0)
		1:
			wave_plane.rotation_degrees = Vector3(90, 0, 0)
			wave_plane.position = Vector3(0, pos, 0)
		_:
			wave_plane.rotation_degrees = Vector3.ZERO
			wave_plane.position = Vector3(0, 0, pos)


func hide_wave() -> void:
	wave_plane.visible = false
