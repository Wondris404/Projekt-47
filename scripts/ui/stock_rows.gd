extends RefCounted

# StockMarket.listings() already sorts by ticker. Bucket in that order and
# sort only the sector names, not every pair of listings again.
static func for_sector(rows: Array, selected_sector: String) -> Array:
	var result: Array = []
	if not selected_sector.is_empty():
		for row in rows:
			if str(row.get("sector", "industry")) == selected_sector:
				result.append(row)
		return result
	var by_sector: Dictionary = {}
	for row in rows:
		var sector := str(row.get("sector", "industry"))
		if not by_sector.has(sector):
			by_sector[sector] = []
		by_sector[sector].append(row)
	var sector_names := by_sector.keys()
	sector_names.sort()
	for sector in sector_names:
		result.append_array(by_sector[sector])
	return result
