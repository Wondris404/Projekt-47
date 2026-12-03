extends SceneTree
# Run after asset import: godot --headless --script tests/stock_sector_order.gd

const StockRows = preload("res://scripts/ui/stock_rows.gd")

func _initialize() -> void:
	var rows := [
		{"ticker": "AA", "sector": "transport"},
		{"ticker": "BA", "sector": "energy"},
		{"ticker": "CA"},
		{"ticker": "DA", "sector": "energy"},
		{"ticker": "EA", "sector": "transport"},
	]
	var cases := [
		["", [rows[1], rows[3], rows[2], rows[0], rows[4]]],
		["energy", [rows[1], rows[3]]],
		["industry", [rows[2]]],
		["unknown", []],
	]
	for test in cases:
		if StockRows.for_sector(rows, test[0]) != test[1]:
			printerr("Unexpected stock listing order for sector filter: ", test[0])
			quit(1)
			return
	print("STOCK_SECTOR_ORDER ok")
	quit()
