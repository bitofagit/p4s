class_name CubeAI
extends RefCounted

## Enemy fleet: shoot if able, otherwise close the gap. Occasional slice spin.


static func plan_turn(grid: CubeGrid) -> Array:
	var actions: Array = []
	var enemies := grid.living(CubeDefs.TEAM_ENEMY)
	enemies.sort_custom(func(a, b): return int(a["range"]) > int(b["range"]))
	for s in enemies:
		var id: int = int(s["id"])
		var shot := _best_shot(grid, id)
		if shot.x >= 0:
			actions.append({"type": "attack", "id": id, "target": shot})
			continue
		var dest := _best_move(grid, id)
		if dest != s["cell"]:
			actions.append({"type": "move", "id": id, "to": dest})
			# Re-evaluate shot after the planned move using current board;
			# the game applies sequentially so a follow-up attack is added after move.
			actions.append({"type": "attack_if_able", "id": id})
		else:
			actions.append({"type": "hold", "id": id})
	if randf() < 0.22:
		actions.append({
			"type": "spin",
			"axis": randi() % 3,
			"index": randi() % CubeDefs.SIZE,
			"cw": randf() > 0.5,
		})
	return actions


static func _best_shot(grid: CubeGrid, id: int) -> Vector3i:
	var s: Dictionary = grid.ships[id]
	var best := Vector3i(-1, -1, -1)
	var best_hp := 999
	for foe in grid.living(CubeDefs.TEAM_PLAYER):
		var cell: Vector3i = foe["cell"]
		if grid.in_attack_range(id, cell) and int(foe["hp"]) < best_hp:
			best_hp = int(foe["hp"])
			best = cell
	return best if best.x >= 0 else Vector3i(-1, -1, -1)


static func _best_move(grid: CubeGrid, id: int) -> Vector3i:
	var s: Dictionary = grid.ships[id]
	var options := grid.reachable(id)
	var best: Vector3i = s["cell"]
	var best_score := -9999.0
	var prey := grid.living(CubeDefs.TEAM_PLAYER)
	if prey.is_empty():
		return best
	for cell in options:
		var nearest := 99
		for foe in prey:
			nearest = mini(nearest, CubeDefs.manhattan(cell, foe["cell"]))
		var score := -float(nearest) * 3.0
		# Prefer cells that already threaten someone.
		for foe in prey:
			if CubeDefs.manhattan(cell, foe["cell"]) <= int(s["range"]):
				score += 8.0
		if score > best_score:
			best_score = score
			best = cell
	return best
