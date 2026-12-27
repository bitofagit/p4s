extends Node3D

## Cube Armada — turn-based fleet combat inside a 10×10×10 Rubik cube.

enum Phase { MENU, PLAYER, BUSY, ENEMY, OVER }

var grid := CubeGrid.new()
var arena: ArenaView
var hud: CubeHUD
var camera: Camera3D
var ships_root: Node3D
var ship_nodes: Dictionary = {} # id -> Node3D

var phase: int = Phase.MENU
var turn: int = 1
var selected_id: int = -1
var charges := {"spin": 2, "mirror": 2, "portal": 2, "wave": 1}
var power_mode: String = ""
var power_axis: int = 1
var power_slice: int = 4
var power_cw: bool = true
var portal_pick: Array[Vector3i] = []
var wave_axis: int = 2

var cam_yaw: float = 0.7
var cam_pitch: float = -0.35
var cam_dist: float = 23.5
var dragging: bool = false
var last_mouse: Vector2 = Vector2.ZERO


func _ready() -> void:
	_build_world()
	hud = CubeHUD.new()
	add_child(hud)
	hud.start_pressed.connect(_start_battle)
	hud.end_turn_pressed.connect(_end_player_turn)
	hud.power_pressed.connect(_begin_power)
	hud.axis_pressed.connect(_set_axis)
	hud.slice_changed.connect(_set_slice)
	hud.dir_pressed.connect(_set_dir)
	hud.confirm_power.connect(_confirm_power)
	hud.cancel_power.connect(_cancel_power)
	hud.wave_pressed.connect(_begin_wave)
	hud.menu_pressed.connect(_back_to_menu)
	_show_menu_cube()


func _build_world() -> void:
	var env := WorldEnvironment.new()
	var we := Environment.new()
	we.background_mode = Environment.BG_COLOR
	we.background_color = Color("040614")
	we.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.ambient_light_color = Color("7b8cb8")
	we.ambient_light_energy = 0.62
	we.glow_enabled = true
	we.glow_intensity = 0.85
	we.glow_bloom = 0.28
	we.fog_enabled = true
	we.fog_light_color = Color("12182e")
	we.fog_density = 0.008
	we.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = we
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.light_energy = 1.15
	sun.rotation_degrees = Vector3(-42, 35, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var fill := OmniLight3D.new()
	fill.light_color = Color("7ad7ff")
	fill.light_energy = 2.4
	fill.omni_range = 40.0
	fill.position = Vector3(0, 8, 0)
	add_child(fill)

	camera = Camera3D.new()
	camera.fov = 55.0
	camera.current = true
	add_child(camera)
	_update_camera()

	arena = ArenaView.new()
	add_child(arena)
	arena.build()

	ships_root = Node3D.new()
	ships_root.name = "Ships"
	add_child(ships_root)


func _show_menu_cube() -> void:
	phase = Phase.MENU
	_clear_ship_nodes()
	grid.clear()
	# Decorative idle fleet so the title screen is not empty.
	grid.spawn_ship(CubeDefs.TEAM_PLAYER, "flagship", Vector3i(2, 4, 3))
	grid.spawn_ship(CubeDefs.TEAM_ENEMY, "cruiser", Vector3i(7, 5, 6))
	grid.spawn_ship(CubeDefs.TEAM_PLAYER, "fighter", Vector3i(4, 6, 4))
	_rebuild_ship_nodes()
	arena.refresh_pickups({})
	arena.refresh_portals([])
	hud.show_title()


func _start_battle() -> void:
	grid.clear()
	_clear_ship_nodes()
	turn = 1
	selected_id = -1
	charges = {"spin": 2, "mirror": 2, "portal": 2, "wave": 1}
	power_mode = ""
	portal_pick.clear()
	# Player fleet, lower-left volume.
	grid.spawn_ship(CubeDefs.TEAM_PLAYER, "flagship", Vector3i(1, 2, 1))
	grid.spawn_ship(CubeDefs.TEAM_PLAYER, "cruiser", Vector3i(2, 3, 2))
	grid.spawn_ship(CubeDefs.TEAM_PLAYER, "fighter", Vector3i(1, 4, 3))
	grid.spawn_ship(CubeDefs.TEAM_PLAYER, "bomber", Vector3i(3, 2, 2))
	grid.spawn_ship(CubeDefs.TEAM_PLAYER, "scout", Vector3i(2, 5, 1))
	# Enemy fleet, opposite corner.
	grid.spawn_ship(CubeDefs.TEAM_ENEMY, "flagship", Vector3i(8, 7, 8))
	grid.spawn_ship(CubeDefs.TEAM_ENEMY, "cruiser", Vector3i(7, 6, 7))
	grid.spawn_ship(CubeDefs.TEAM_ENEMY, "fighter", Vector3i(8, 5, 6))
	grid.spawn_ship(CubeDefs.TEAM_ENEMY, "bomber", Vector3i(6, 7, 8))
	grid.spawn_ship(CubeDefs.TEAM_ENEMY, "scout", Vector3i(7, 4, 8))
	grid.spawn_pickups(6)
	_rebuild_ship_nodes()
	arena.refresh_pickups(grid.pickups)
	arena.refresh_portals(grid.portals)
	hud.show_play()
	phase = Phase.PLAYER
	_refresh_hud("Your turn. Select a cyan ship.")
	hud.set_log("Battle start. The cube is live.")


func _back_to_menu() -> void:
	_show_menu_cube()


func _clear_ship_nodes() -> void:
	for id in ship_nodes:
		var n: Node3D = ship_nodes[id]
		if is_instance_valid(n):
			n.queue_free()
	ship_nodes.clear()


func _rebuild_ship_nodes() -> void:
	_clear_ship_nodes()
	for id in grid.ships:
		var s: Dictionary = grid.ships[id]
		if not bool(s["alive"]):
			continue
		var node := ShipFactory.make_ship(str(s["kind"]), int(s["team"]))
		node.position = CubeDefs.cell_to_world(s["cell"])
		ships_root.add_child(node)
		ship_nodes[id] = node
		_face_ship(node, int(s["team"]))


func _face_ship(node: Node3D, team: int) -> void:
	node.rotation_degrees = Vector3(0, 35 if team == CubeDefs.TEAM_PLAYER else 215, 0)


func _sync_ship_nodes() -> void:
	for id in grid.ships:
		var s: Dictionary = grid.ships[id]
		if not bool(s["alive"]):
			if ship_nodes.has(id) and is_instance_valid(ship_nodes[id]):
				ship_nodes[id].queue_free()
			ship_nodes.erase(id)
			continue
		if not ship_nodes.has(id):
			continue
		ship_nodes[id].position = CubeDefs.cell_to_world(s["cell"])


func _process(delta: float) -> void:
	if phase == Phase.MENU:
		cam_yaw += delta * 0.18
		_update_camera()
	if phase == Phase.BUSY:
		return
	# Gentle idle bob.
	var t := Time.get_ticks_msec() * 0.001
	for id in ship_nodes:
		var n: Node3D = ship_nodes[id]
		if is_instance_valid(n) and grid.ships.has(id) and n.get_parent() == ships_root:
			var base := CubeDefs.cell_to_world(grid.ships[id]["cell"])
			n.position.y = base.y + sin(t * 2.0 + float(id)) * 0.05


func _update_camera() -> void:
	var cp := cos(cam_pitch)
	var offset := Vector3(sin(cam_yaw) * cp, -sin(cam_pitch), cos(cam_yaw) * cp) * cam_dist
	camera.position = offset
	camera.look_at(Vector3.ZERO, Vector3.UP)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			dragging = mb.pressed
			last_mouse = mb.position
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			cam_dist = clampf(cam_dist - 1.6, 12.0, 42.0)
			_update_camera()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			cam_dist = clampf(cam_dist + 1.6, 12.0, 42.0)
			_update_camera()
		elif mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed and phase == Phase.PLAYER:
			_on_click(mb.position)
	elif event is InputEventMouseMotion and dragging:
		var mm := event as InputEventMouseMotion
		cam_yaw -= mm.relative.x * 0.007
		cam_pitch = clampf(cam_pitch - mm.relative.y * 0.007, -1.2, 1.2)
		_update_camera()
	elif event is InputEventKey and event.pressed and not event.echo:
		var k := event as InputEventKey
		if k.keycode == KEY_SPACE and phase == Phase.PLAYER:
			_end_player_turn()
		elif k.keycode == KEY_ESCAPE:
			if power_mode != "":
				_cancel_power()
			elif phase != Phase.MENU:
				_back_to_menu()


func _on_click(screen: Vector2) -> void:
	var cell := _pick_cell(screen)
	if cell.x < 0:
		return
	if power_mode == "portal":
		_place_portal_click(cell)
		return
	var occupant := grid.ship_at(cell)
	if selected_id < 0:
		if not occupant.is_empty() and int(occupant["team"]) == CubeDefs.TEAM_PLAYER:
			_select_ship(int(occupant["id"]))
		return
	var sel: Dictionary = grid.ships[selected_id]
	if bool(sel["acted"]):
		if not occupant.is_empty() and int(occupant["team"]) == CubeDefs.TEAM_PLAYER:
			_select_ship(int(occupant["id"]))
		return
	if not occupant.is_empty() and int(occupant["team"]) == CubeDefs.TEAM_PLAYER:
		_select_ship(int(occupant["id"]))
		return
	if not occupant.is_empty() and int(occupant["team"]) == CubeDefs.TEAM_ENEMY:
		if grid.in_attack_range(selected_id, cell):
			_player_attack(selected_id, int(occupant["id"]))
		return
	if cell in grid.reachable(selected_id):
		_player_move(selected_id, cell)


func _pick_cell(screen: Vector2) -> Vector3i:
	var from := camera.project_ray_origin(screen)
	var dir := camera.project_ray_normal(screen)
	var best_occ := Vector3i(-1, -1, -1)
	var best_occ_t := 9999.0
	var best_empty := Vector3i(-1, -1, -1)
	var best_empty_t := 9999.0
	# Ships win over empty cells in front of them, so hull clicks stay reliable.
	for x in range(CubeDefs.SIZE):
		for y in range(CubeDefs.SIZE):
			for z in range(CubeDefs.SIZE):
				var c := Vector3i(x, y, z)
				var p := CubeDefs.cell_to_world(c)
				var to := p - from
				var t := to.dot(dir)
				if t < 0.0:
					continue
				var closest := from + dir * t
				var d := closest.distance_to(p)
				if grid.occ.has(c):
					if d < 1.05 and t < best_occ_t:
						best_occ_t = t
						best_occ = c
				elif d < 0.58 and t < best_empty_t:
					best_empty_t = t
					best_empty = c
	if best_occ.x >= 0:
		return best_occ
	return best_empty


func _select_ship(id: int) -> void:
	selected_id = id
	var s: Dictionary = grid.ships[id]
	arena.clear_markers()
	if not bool(s["acted"]):
		arena.show_cells(grid.reachable(id), Color("3ee0ff"))
		var shots: Array[Vector3i] = []
		for foe in grid.living(CubeDefs.TEAM_ENEMY):
			if grid.in_attack_range(id, foe["cell"]):
				shots.append(foe["cell"])
		arena.show_cells(shots, Color("ff4d6d"))
	var def: Dictionary = CubeDefs.SHIPS[s["kind"]]
	hud.set_ship("%s\nHP %d/%d\nMove %d  Range %d  Dmg %d\n%s" % [
		def["name"], int(s["hp"]), int(s["max_hp"]), int(s["move"]), int(s["range"]), int(s["dmg"]), def["blurb"]
	])
	_refresh_hud("Selected %s." % def["name"])


func _player_move(id: int, dest: Vector3i) -> void:
	phase = Phase.BUSY
	var pickup := str(grid.pickups.get(dest, ""))
	grid.move_ship(id, dest)
	await _tween_ship(id, dest)
	if pickup != "":
		_apply_pickup(pickup)
	grid.ships[id]["acted"] = true
	arena.refresh_pickups(grid.pickups)
	selected_id = -1
	arena.clear_markers()
	phase = Phase.PLAYER
	_refresh_hud("Moved. Select another ship or End Turn.")
	_check_end()


func _player_attack(attacker: int, target: int) -> void:
	phase = Phase.BUSY
	await _fire_shot(attacker, target)
	grid.ships[attacker]["acted"] = true
	selected_id = -1
	arena.clear_markers()
	phase = Phase.PLAYER
	_refresh_hud("Shot fired.")
	_check_end()


func _apply_pickup(kind: String) -> void:
	if kind == "repair":
		if selected_id >= 0 and grid.ships.has(selected_id):
			var s: Dictionary = grid.ships[selected_id]
			s["hp"] = mini(int(s["max_hp"]), int(s["hp"]) + 3)
		hud.set_log("Repair orb: +3 HP.")
	else:
		charges[kind] = int(charges.get(kind, 0)) + 1
		hud.set_log("Picked up a %s charge." % kind)


func _tween_ship(id: int, dest: Vector3i) -> void:
	if not ship_nodes.has(id):
		return
	var node: Node3D = ship_nodes[id]
	var tw := create_tween()
	tw.tween_property(node, "position", CubeDefs.cell_to_world(dest), 0.28).set_trans(Tween.TRANS_SINE)
	await tw.finished


func _fire_shot(attacker: int, target: int) -> void:
	if not grid.ships.has(target) or not bool(grid.ships[target]["alive"]):
		return
	var a: Dictionary = grid.ships[attacker]
	var t: Dictionary = grid.ships[target]
	var col := Color("9af0ff") if int(a["team"]) == 0 else Color("ff6b81")
	var hops := grid.attack_waypoints(a["cell"], t["cell"])
	for i in range(hops.size() - 1):
		await _beam_between(CubeDefs.cell_to_world(hops[i]), CubeDefs.cell_to_world(hops[i + 1]), col)
	var to := CubeDefs.cell_to_world(t["cell"])
	var killed := grid.damage_ship(target, int(a["dmg"]))
	hud.set_log("%s hits %s for %d." % [
		CubeDefs.SHIPS[a["kind"]]["name"],
		CubeDefs.SHIPS[t["kind"]]["name"],
		int(a["dmg"]),
	])
	if killed:
		_burst(to, col)
		if ship_nodes.has(target):
			ship_nodes[target].queue_free()
			ship_nodes.erase(target)
	_sync_ship_nodes()
	hud.refresh_fleet(grid)


func _beam_between(from: Vector3, to: Vector3, col: Color) -> void:
	var beam := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	var delta := to - from
	mesh.size = Vector3(0.06, 0.06, maxf(delta.length(), 0.08))
	beam.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 3.0
	beam.material_override = mat
	beam.position = (from + to) * 0.5
	if delta.length() > 0.01:
		var up := Vector3.UP if absf(delta.normalized().dot(Vector3.UP)) < 0.95 else Vector3.RIGHT
		beam.look_at_from_position(beam.position, to, up)
	add_child(beam)
	await get_tree().create_timer(0.14).timeout
	beam.queue_free()


func _burst(pos: Vector3, color: Color) -> void:
	for i in range(10):
		var mi := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 0.08
		mesh.height = 0.16
		mi.mesh = mesh
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 2.5
		mi.material_override = mat
		mi.position = pos
		add_child(mi)
		var dest := pos + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1))
		var tw := create_tween()
		tw.tween_property(mi, "position", dest, 0.35)
		tw.tween_callback(mi.queue_free)


func _begin_power(kind: String) -> void:
	if phase != Phase.PLAYER:
		return
	if int(charges.get(kind, 0)) <= 0:
		hud.set_log("No %s charges left." % kind)
		return
	selected_id = -1
	arena.clear_markers()
	power_mode = kind
	portal_pick.clear()
	if kind == "portal":
		hud.set_power_ui(false)
		hud.set_power_hint("Portals: click two empty cells.")
		arena.hide_slice()
	else:
		hud.set_power_ui(true)
		hud.set_power_hint("%s: pick axis, slice, direction, then Confirm." % kind.capitalize())
		arena.show_slice(power_axis, power_slice, Color("7af0ff") if kind == "spin" else Color("ff9f1c"))


func _begin_wave() -> void:
	if phase != Phase.PLAYER:
		return
	var flag := _flagship(CubeDefs.TEAM_PLAYER)
	if flag.is_empty():
		hud.set_log("Flagship is gone.")
		return
	if bool(flag["acted"]):
		hud.set_log("Flagship already acted this turn.")
		return
	if int(charges.get("wave", 0)) <= 0:
		hud.set_log("No wave charges left.")
		return
	selected_id = -1
	arena.clear_markers()
	power_mode = "wave"
	hud.set_power_ui(true, true)
	hud.set_power_hint("Wave: pick the axis the plane will sweep, then Confirm.")
	arena.show_slice(power_axis, 0, Color("ffe66d"))


func _set_axis(axis: int) -> void:
	power_axis = axis
	if power_mode != "":
		arena.show_slice(power_axis, power_slice if power_mode != "wave" else 0)


func _set_slice(index: int) -> void:
	power_slice = index
	if power_mode in ["spin", "mirror"]:
		arena.show_slice(power_axis, power_slice)


func _set_dir(cw: bool) -> void:
	power_cw = cw


func _confirm_power() -> void:
	if phase != Phase.PLAYER or power_mode == "":
		return
	match power_mode:
		"spin":
			_do_spin(power_axis, power_slice, power_cw, true)
		"mirror":
			_do_mirror(power_axis, power_slice, power_axis)
		"wave":
			_do_wave(power_axis)
		_:
			_cancel_power()


func _cancel_power() -> void:
	power_mode = ""
	portal_pick.clear()
	hud.set_power_ui(false)
	hud.set_power_hint(_charge_text())
	arena.hide_slice()


func _place_portal_click(cell: Vector3i) -> void:
	if grid.occ.has(cell):
		hud.set_log("Portals need empty cells.")
		return
	portal_pick.append(cell)
	hud.set_log("Portal mark %d at %s." % [portal_pick.size(), str(cell)])
	if portal_pick.size() >= 2:
		grid.set_portals(portal_pick[0], portal_pick[1])
		charges["portal"] = int(charges["portal"]) - 1
		arena.refresh_portals(grid.portals)
		hud.set_log("Wormhole pair locked.")
		_cancel_power()
		_refresh_hud("Portals online.")


func _do_spin(axis: int, index: int, cw: bool, spend: bool) -> void:
	phase = Phase.BUSY
	if spend:
		charges["spin"] = int(charges["spin"]) - 1
	await _animate_slice(axis, index, cw)
	grid.rotate_slice(axis, index, cw)
	_sync_ship_nodes()
	arena.refresh_portals(grid.portals)
	arena.refresh_pickups(grid.pickups)
	_cancel_power()
	selected_id = -1
	arena.clear_markers()
	phase = Phase.PLAYER if spend else Phase.ENEMY
	hud.set_log("Slice %s%d rotated." % [["X", "Y", "Z"][axis], index])
	_refresh_hud("Cube rewritten.")
	_check_end()


func _do_mirror(axis: int, index: int, mirror_axis: int) -> void:
	phase = Phase.BUSY
	charges["mirror"] = int(charges["mirror"]) - 1
	# Mirror along a different axis than the slice plane when possible.
	var flip := mirror_axis
	if flip == axis:
		flip = (axis + 1) % 3
	var movers := grid.mirror_slice(axis, index, flip)
	await _animate_mirror(movers)
	_sync_ship_nodes()
	arena.refresh_portals(grid.portals)
	arena.refresh_pickups(grid.pickups)
	_cancel_power()
	selected_id = -1
	arena.clear_markers()
	phase = Phase.PLAYER
	hud.set_log("Slice mirrored.")
	_refresh_hud("Mirror reversal complete.")


func _do_wave(axis: int) -> void:
	phase = Phase.BUSY
	var flag := _flagship(CubeDefs.TEAM_PLAYER)
	if not flag.is_empty():
		flag["wave_charge"] = 0
		flag["acted"] = true
	charges["wave"] = maxi(0, int(charges.get("wave", 0)) - 1)
	selected_id = -1
	arena.clear_markers()
	hud.set_log("WAVE CANNON — plane sweeping the cube.")
	_refresh_hud("Wave cannon firing.")
	for i in range(CubeDefs.SIZE):
		arena.place_wave(axis, float(i) / float(CubeDefs.SIZE - 1))
		var slice := grid.slice_cells(axis, i)
		for cell in slice:
			var s := grid.ship_at(cell)
			if s.is_empty() or int(s["team"]) != CubeDefs.TEAM_ENEMY:
				continue
			var killed := grid.damage_ship(int(s["id"]), 3)
			if killed:
				_burst(CubeDefs.cell_to_world(cell), Color("ffe66d"))
				if ship_nodes.has(int(s["id"])):
					ship_nodes[int(s["id"])].queue_free()
					ship_nodes.erase(int(s["id"]))
		hud.refresh_fleet(grid)
		await get_tree().create_timer(0.09).timeout
	arena.hide_wave()
	_cancel_power()
	phase = Phase.PLAYER
	_refresh_hud("Wave complete.")
	_check_end()


func _animate_slice(axis: int, index: int, cw: bool) -> void:
	var pivot := Node3D.new()
	add_child(pivot)
	var riders: Array[Node3D] = []
	for id in ship_nodes:
		if not grid.ships.has(id) or not bool(grid.ships[id]["alive"]):
			continue
		var cell: Vector3i = grid.ships[id]["cell"]
		if not grid.on_slice(cell, axis, index):
			continue
		var n: Node3D = ship_nodes[id]
		n.reparent(pivot, true)
		riders.append(n)
	arena.show_slice(axis, index, Color("ffe66d"))
	var angle := -90.0 if cw else 90.0
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	match axis:
		0:
			tw.tween_property(pivot, "rotation_degrees:x", angle, 0.55)
		1:
			tw.tween_property(pivot, "rotation_degrees:y", angle, 0.55)
		_:
			tw.tween_property(pivot, "rotation_degrees:z", angle, 0.55)
	await tw.finished
	for n in riders:
		if is_instance_valid(n):
			n.reparent(ships_root, true)
	pivot.queue_free()
	arena.hide_slice()


func _animate_mirror(movers: Array) -> void:
	var tw := create_tween()
	tw.set_parallel(true)
	for item in movers:
		var id: int = int(item["id"])
		if not ship_nodes.has(id):
			continue
		var dest := CubeDefs.cell_to_world(item["to"])
		tw.tween_property(ship_nodes[id], "position", dest, 0.32).set_trans(Tween.TRANS_SINE)
	if movers.is_empty():
		await get_tree().create_timer(0.12).timeout
	else:
		await tw.finished


func _end_player_turn() -> void:
	if phase != Phase.PLAYER:
		return
	_cancel_power()
	phase = Phase.ENEMY
	selected_id = -1
	arena.clear_markers()
	_refresh_hud("Enemy turn.")
	await _run_enemy_turn()
	if phase == Phase.OVER:
		return
	turn += 1
	grid.reset_acted(CubeDefs.TEAM_PLAYER)
	if turn % 3 == 0:
		grid.spawn_pickups(mini(8, grid.pickups.size() + 2))
		arena.refresh_pickups(grid.pickups)
		charges["wave"] = mini(2, int(charges.get("wave", 0)) + 1)
	phase = Phase.PLAYER
	_refresh_hud("Your turn.")
	_check_end()


func _run_enemy_turn() -> void:
	grid.reset_acted(CubeDefs.TEAM_ENEMY)
	var plan := CubeAI.plan_turn(grid)
	for step in plan:
		if phase == Phase.OVER:
			return
		var kind := str(step.get("type", ""))
		if kind == "spin":
			hud.set_log("Enemy twists a slice!")
			await _animate_slice(int(step["axis"]), int(step["index"]), bool(step["cw"]))
			grid.rotate_slice(int(step["axis"]), int(step["index"]), bool(step["cw"]))
			_sync_ship_nodes()
			arena.refresh_portals(grid.portals)
			arena.refresh_pickups(grid.pickups)
			arena.clear_markers()
			continue
		var id: int = int(step.get("id", -1))
		if not grid.ships.has(id) or not bool(grid.ships[id]["alive"]):
			continue
		if kind == "move":
			var dest: Vector3i = step["to"]
			if dest != grid.ships[id]["cell"] and not grid.occ.has(dest):
				grid.move_ship(id, dest)
				await _tween_ship(id, dest)
		elif kind == "attack":
			var tcell: Vector3i = step["target"]
			var foe := grid.ship_at(tcell)
			if not foe.is_empty() and grid.in_attack_range(id, tcell):
				await _fire_shot(id, int(foe["id"]))
		elif kind == "attack_if_able":
			var shot := CubeAI._best_shot(grid, id)
			if shot.x >= 0:
				var foe2 := grid.ship_at(shot)
				if not foe2.is_empty():
					await _fire_shot(id, int(foe2["id"]))
		grid.ships[id]["acted"] = true
		_check_end()
		await get_tree().create_timer(0.08).timeout


func _flagship(team: int) -> Dictionary:
	for s in grid.living(team):
		if str(s["kind"]) == "flagship":
			return s
	return {}


func _charge_text() -> String:
	return "Charges  spin %d   mirror %d   portal %d   wave %d" % [
		int(charges["spin"]), int(charges["mirror"]), int(charges["portal"]), int(charges["wave"])
	]


func _refresh_hud(msg: String) -> void:
	hud.set_status("CUBE ARMADA   ·   Turn %d   ·   %s" % [turn, msg])
	hud.set_power_hint(_charge_text() if power_mode == "" else hud.power_hint.text)
	hud.refresh_fleet(grid)


func _check_end() -> void:
	var player_dead := grid.living(CubeDefs.TEAM_PLAYER).is_empty() or not grid.flagship_alive(CubeDefs.TEAM_PLAYER)
	var enemy_dead := grid.living(CubeDefs.TEAM_ENEMY).is_empty() or not grid.flagship_alive(CubeDefs.TEAM_ENEMY)
	if player_dead or enemy_dead:
		phase = Phase.OVER
		if enemy_dead and not player_dead:
			hud.show_banner("VICTORY", Color("9af0ff"))
			hud.set_log("Enemy flagship destroyed.")
		elif player_dead and not enemy_dead:
			hud.show_banner("DEFEAT", Color("ff4d6d"))
			hud.set_log("Your flagship is gone.")
		else:
			hud.show_banner("MUTUAL KILL", Color("ffe66d"))
