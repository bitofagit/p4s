class_name CubeGrid
extends RefCounted

## Occupancy, fleets, portals, and Rubik / mirror slice transforms.

var ships: Dictionary = {} # id -> Dictionary
var occ: Dictionary = {} # Vector3i -> ship id
var portals: Array[Vector3i] = []
var pickups: Dictionary = {} # Vector3i -> String kind
var next_id: int = 1


func clear() -> void:
	ships.clear()
	occ.clear()
	portals.clear()
	pickups.clear()
	next_id = 1


func spawn_ship(team: int, kind: String, cell: Vector3i) -> int:
	var def: Dictionary = CubeDefs.SHIPS[kind]
	var id := next_id
	next_id += 1
	ships[id] = {
		"id": id,
		"team": team,
		"kind": kind,
		"cell": cell,
		"hp": int(def["hp"]),
		"max_hp": int(def["hp"]),
		"move": int(def["move"]),
		"range": int(def["range"]),
		"dmg": int(def["dmg"]),
		"wave": bool(def["wave"]),
		"acted": false,
		"alive": true,
		"wave_charge": 0,
	}
	occ[cell] = id
	return id


func ship_at(cell: Vector3i) -> Dictionary:
	if not occ.has(cell):
		return {}
	return ships.get(occ[cell], {})


func living(team: int = -1) -> Array:
	var out: Array = []
	for id in ships:
		var s: Dictionary = ships[id]
		if not bool(s["alive"]):
			continue
		if team >= 0 and int(s["team"]) != team:
			continue
		out.append(s)
	return out


func move_ship(id: int, dest: Vector3i) -> void:
	var s: Dictionary = ships[id]
	var from: Vector3i = s["cell"]
	if occ.get(from, -1) == id:
		occ.erase(from)
	s["cell"] = dest
	occ[dest] = id
	if pickups.has(dest):
		pickups.erase(dest)


func damage_ship(id: int, amount: int) -> bool:
	var s: Dictionary = ships[id]
	s["hp"] = int(s["hp"]) - amount
	if int(s["hp"]) <= 0:
		s["hp"] = 0
		s["alive"] = false
		var cell: Vector3i = s["cell"]
		if occ.get(cell, -1) == id:
			occ.erase(cell)
		return true
	return false


func reset_acted(team: int) -> void:
	for s in living(team):
		s["acted"] = false


func all_acted(team: int) -> bool:
	for s in living(team):
		if not bool(s["acted"]):
			return false
	return true


func flagship_alive(team: int) -> bool:
	for s in living(team):
		if str(s["kind"]) == "flagship":
			return true
	return false


func reachable(id: int) -> Array[Vector3i]:
	var s: Dictionary = ships[id]
	var start: Vector3i = s["cell"]
	var budget: int = int(s["move"])
	var seen: Dictionary = {start: 0}
	var q: Array[Vector3i] = [start]
	var out: Array[Vector3i] = []
	var dirs: Array[Vector3i] = [
		Vector3i(1, 0, 0), Vector3i(-1, 0, 0),
		Vector3i(0, 1, 0), Vector3i(0, -1, 0),
		Vector3i(0, 0, 1), Vector3i(0, 0, -1),
	]
	while not q.is_empty():
		var cur: Vector3i = q.pop_front()
		var dist: int = int(seen[cur])
		if dist > 0:
			out.append(cur)
		if dist >= budget:
			continue
		for d in dirs:
			var nxt: Vector3i = cur + d
			if not CubeDefs.in_bounds(nxt) or seen.has(nxt):
				continue
			if occ.has(nxt) and int(occ[nxt]) != id:
				continue
			seen[nxt] = dist + 1
			q.append(nxt)
		# Portal hop counts as one step.
		var hop := portal_exit(cur)
		if hop != cur and CubeDefs.in_bounds(hop) and not seen.has(hop):
			if not occ.has(hop) or int(occ[hop]) == id:
				seen[hop] = dist + 1
				q.append(hop)
	return out


func attack_distance(from: Vector3i, to: Vector3i) -> int:
	var best := CubeDefs.manhattan(from, to)
	if portals.size() >= 2:
		best = mini(best, CubeDefs.manhattan(from, portals[0]) + CubeDefs.manhattan(portals[1], to))
		best = mini(best, CubeDefs.manhattan(from, portals[1]) + CubeDefs.manhattan(portals[0], to))
	return best


func attack_waypoints(from: Vector3i, to: Vector3i) -> Array[Vector3i]:
	var path: Array[Vector3i] = [from, to]
	if portals.size() < 2:
		return path
	var direct := CubeDefs.manhattan(from, to)
	var via_a := CubeDefs.manhattan(from, portals[0]) + CubeDefs.manhattan(portals[1], to)
	var via_b := CubeDefs.manhattan(from, portals[1]) + CubeDefs.manhattan(portals[0], to)
	if via_a < direct and via_a <= via_b:
		path = [from, portals[0], portals[1], to]
	elif via_b < direct:
		path = [from, portals[1], portals[0], to]
	return path


func in_attack_range(id: int, target: Vector3i) -> bool:
	var s: Dictionary = ships[id]
	return attack_distance(s["cell"], target) <= int(s["range"]) and s["cell"] != target


func portal_exit(cell: Vector3i) -> Vector3i:
	if portals.size() < 2:
		return cell
	if cell == portals[0]:
		return portals[1]
	if cell == portals[1]:
		return portals[0]
	return cell


func set_portals(a: Vector3i, b: Vector3i) -> void:
	portals = [a, b]


func slice_cells(axis: int, index: int) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	for a in range(CubeDefs.SIZE):
		for b in range(CubeDefs.SIZE):
			match axis:
				0:
					out.append(Vector3i(index, a, b))
				1:
					out.append(Vector3i(a, index, b))
				_:
					out.append(Vector3i(a, b, index))
	return out


func rotate_cell(cell: Vector3i, axis: int, cw: bool) -> Vector3i:
	var n := CubeDefs.SIZE - 1
	var x := cell.x
	var y := cell.y
	var z := cell.z
	match axis:
		0: # X slice: rotate YZ
			if cw:
				return Vector3i(x, z, n - y)
			return Vector3i(x, n - z, y)
		1: # Y slice: rotate XZ
			if cw:
				return Vector3i(n - z, y, x)
			return Vector3i(z, y, n - x)
		_: # Z slice: rotate XY
			if cw:
				return Vector3i(y, n - x, z)
			return Vector3i(n - y, x, z)


func rotate_slice(axis: int, index: int, cw: bool) -> Array:
	## Returns [{id, from, to}, ...] and remaps portals / pickups.
	var movers: Array = []
	var slice := slice_cells(axis, index)
	var snapshot: Dictionary = {}
	for c in slice:
		if occ.has(c):
			snapshot[c] = occ[c]
			occ.erase(c)
	var pickup_snap: Dictionary = {}
	for c in slice:
		if pickups.has(c):
			pickup_snap[c] = pickups[c]
			pickups.erase(c)
	for c in slice:
		var dest := rotate_cell(c, axis, cw)
		if snapshot.has(c):
			var id: int = int(snapshot[c])
			ships[id]["cell"] = dest
			occ[dest] = id
			movers.append({"id": id, "from": c, "to": dest})
		if pickup_snap.has(c):
			pickups[dest] = pickup_snap[c]
	for i in range(portals.size()):
		var p: Vector3i = portals[i]
		if _on_slice(p, axis, index):
			portals[i] = rotate_cell(p, axis, cw)
	return movers


func mirror_cell(cell: Vector3i, mirror_axis: int) -> Vector3i:
	var n := CubeDefs.SIZE - 1
	match mirror_axis:
		0:
			return Vector3i(n - cell.x, cell.y, cell.z)
		1:
			return Vector3i(cell.x, n - cell.y, cell.z)
		_:
			return Vector3i(cell.x, cell.y, n - cell.z)


func mirror_slice(axis: int, index: int, mirror_axis: int) -> Array:
	var movers: Array = []
	var slice := slice_cells(axis, index)
	var snapshot: Dictionary = {}
	for c in slice:
		if occ.has(c):
			snapshot[c] = occ[c]
			occ.erase(c)
	var pickup_snap: Dictionary = {}
	for c in slice:
		if pickups.has(c):
			pickup_snap[c] = pickups[c]
			pickups.erase(c)
	for c in slice:
		var dest := mirror_cell(c, mirror_axis)
		# Mirror must stay on the same slice plane.
		if not _on_slice(dest, axis, index):
			dest = c
		if snapshot.has(c):
			var id: int = int(snapshot[c])
			ships[id]["cell"] = dest
			occ[dest] = id
			movers.append({"id": id, "from": c, "to": dest})
		if pickup_snap.has(c):
			pickups[dest] = pickup_snap[c]
	for i in range(portals.size()):
		var p: Vector3i = portals[i]
		if _on_slice(p, axis, index):
			portals[i] = mirror_cell(p, mirror_axis)
	return movers


func on_slice(cell: Vector3i, axis: int, index: int) -> bool:
	return _on_slice(cell, axis, index)


func _on_slice(cell: Vector3i, axis: int, index: int) -> bool:
	match axis:
		0:
			return cell.x == index
		1:
			return cell.y == index
		_:
			return cell.z == index


func spawn_pickups(count: int) -> void:
	var kinds := ["spin", "mirror", "portal", "repair"]
	var tries := 0
	while pickups.size() < count and tries < 400:
		tries += 1
		var c := Vector3i(randi() % CubeDefs.SIZE, randi() % CubeDefs.SIZE, randi() % CubeDefs.SIZE)
		if occ.has(c) or pickups.has(c):
			continue
		pickups[c] = kinds[randi() % kinds.size()]
