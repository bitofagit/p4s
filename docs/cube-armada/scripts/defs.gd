class_name CubeDefs
extends Object

## Shared constants and ship catalogue for Cube Armada.

const SIZE := 10
const CELL := 1.62
const HALF := (SIZE - 1) * 0.5

const TEAM_PLAYER := 0
const TEAM_ENEMY := 1

const FACE_COLORS := {
	"px": Color("c41e3a"), # +X red
	"nx": Color("ff5800"), # -X orange
	"py": Color("c9d6ea"), # +Y white
	"ny": Color("ffd500"), # -Y yellow
	"pz": Color("009e60"), # +Z green
	"nz": Color("0051ba"), # -Z blue
}

const SHIPS := {
	"flagship": {
		"name": "Flagship",
		"hp": 14,
		"move": 2,
		"range": 4,
		"dmg": 3,
		"wave": true,
		"blurb": "Command hull. Charges a plane-wave that sweeps the cube.",
	},
	"cruiser": {
		"name": "Cruiser",
		"hp": 10,
		"move": 3,
		"range": 5,
		"dmg": 2,
		"wave": false,
		"blurb": "Long lance. Holds the mid-cube firing lanes.",
	},
	"fighter": {
		"name": "Fighter",
		"hp": 6,
		"move": 4,
		"range": 3,
		"dmg": 2,
		"wave": false,
		"blurb": "Fast interceptor. Wins knife-fights in the slices.",
	},
	"bomber": {
		"name": "Bomber",
		"hp": 5,
		"move": 2,
		"range": 2,
		"dmg": 4,
		"wave": false,
		"blurb": "Heavy payload. Short reach, brutal hits.",
	},
	"scout": {
		"name": "Scout",
		"hp": 4,
		"move": 5,
		"range": 2,
		"dmg": 1,
		"wave": false,
		"blurb": "Needle-fast. Screens flanks and grabs pickups.",
	},
}


static func cell_to_world(c: Vector3i) -> Vector3:
	return Vector3((float(c.x) - HALF) * CELL, (float(c.y) - HALF) * CELL, (float(c.z) - HALF) * CELL)


static func world_to_cell(p: Vector3) -> Vector3i:
	return Vector3i(
		clampi(int(round(p.x / CELL + HALF)), 0, SIZE - 1),
		clampi(int(round(p.y / CELL + HALF)), 0, SIZE - 1),
		clampi(int(round(p.z / CELL + HALF)), 0, SIZE - 1),
	)


static func in_bounds(c: Vector3i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.z >= 0 and c.x < SIZE and c.y < SIZE and c.z < SIZE


static func manhattan(a: Vector3i, b: Vector3i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y) + absi(a.z - b.z)


static func chebyshev(a: Vector3i, b: Vector3i) -> int:
	return maxi(absi(a.x - b.x), maxi(absi(a.y - b.y), absi(a.z - b.z)))


static func cube_half_extent() -> float:
	return (HALF + 0.55) * CELL
