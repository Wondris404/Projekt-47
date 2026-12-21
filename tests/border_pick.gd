extends RefCounted

const WorldMapScript = preload("res://scripts/ui/world_map.gd")

func run(map: Node) -> int:
	var fails := 0
	var ba: Vector2 = WorldMapScript.project(48.1486, 17.1077)
	var vienna: Vector2 = WorldMapScript.project(48.2082, 16.3738)
	var budapest: Vector2 = WorldMapScript.project(47.4979, 19.0402)
	var checks: Array = [
		["bratislava", map.country_at_mesh(ba), "SK"],
		["bratislava_south", map.country_at_mesh(ba + Vector2(0, 1.0)), "SK"],
		["vienna", map.country_at_mesh(vienna), "AT"],
		["budapest", map.country_at_mesh(budapest), "HU"],
	]
	for row in checks:
		if str(row[1]) == str(row[2]):
			print("P47_UNIT_OK %s %s" % [row[0], row[1]])
		else:
			print("P47_UNIT_FAIL %s got %s want %s" % [row[0], row[1], row[2]])
			fails += 1
	return 1 if fails > 0 else 0
