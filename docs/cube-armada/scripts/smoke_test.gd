extends SceneTree

## Headless rules check for Cube Armada grid powers.


func _init() -> void:
	var grid := CubeGrid.new()
	var a := grid.spawn_ship(CubeDefs.TEAM_PLAYER, "fighter", Vector3i(1, 2, 3))
	var b := grid.spawn_ship(CubeDefs.TEAM_ENEMY, "scout", Vector3i(4, 2, 3))
	assert(grid.occ.has(Vector3i(1, 2, 3)))
	assert(CubeDefs.manhattan(Vector3i(1, 2, 3), Vector3i(4, 2, 3)) == 3)

	# Y-slice 2 holds both ships. Clockwise must keep them on y=2 and preserve occupancy.
	grid.rotate_slice(1, 2, true)
	assert(int(grid.ships[a]["cell"].y) == 2)
	assert(int(grid.ships[b]["cell"].y) == 2)
	assert(grid.occ.size() == 2)
	var seen: Dictionary = {}
	for id in [a, b]:
		var cell: Vector3i = grid.ships[id]["cell"]
		assert(not seen.has(cell))
		seen[cell] = true
		assert(int(grid.occ[cell]) == id)

	# Four clockwise turns restore the slice.
	var origin_a := Vector3i(1, 2, 3)
	grid.rotate_slice(1, 2, true)
	grid.rotate_slice(1, 2, true)
	grid.rotate_slice(1, 2, true)
	if grid.ships[a]["cell"] != origin_a:
		push_error("rotate restore failed: %s" % str(grid.ships[a]["cell"]))
		quit(1)
		return

	grid.mirror_slice(1, 2, 0)
	assert(int(grid.ships[a]["cell"].y) == 2)
	assert(grid.occ.size() == 2)

	grid.set_portals(Vector3i(0, 0, 0), Vector3i(9, 9, 9))
	var hop := grid.attack_distance(Vector3i(0, 0, 1), Vector3i(9, 9, 8))
	assert(hop < CubeDefs.manhattan(Vector3i(0, 0, 1), Vector3i(9, 9, 8)))
	var hops := grid.attack_waypoints(Vector3i(0, 0, 1), Vector3i(9, 9, 8))
	assert(hops.size() == 4)

	print("CUBE_ARMADA_SMOKE_OK")
	quit()
