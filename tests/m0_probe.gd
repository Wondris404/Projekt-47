extends RefCounted

func _start(mode: String, iso: String) -> void:
	GameState.new_game({
		"loan": 0.0,
		"years": 5,
		"country": iso,
		"scenario": "sandbox",
		"seed": 47,
		"year": 2024,
		"difficulty": mode,
		"politics": true,
		"zombie_mode": false,
	})
	GameState.player.cash = float(GameState.player.cash) + Difficulty.start_cash(mode)
	var loan: Dictionary = BankingSystem.grant_starter_loan(180000.0, 5)
	var placed: Dictionary = IndustrySystem.place_firm(iso, "cafe")
	print("M0_START %s %s ok=%s rate=%.4f pay=%.1f firms=%d cash=%.0f debt=%.0f place=%s" % [
		mode, iso, str(loan.get("ok", false)), float(loan.get("rate", 0.0)), float(loan.get("payment", 0.0)),
		GameState.player_firms().size(), float(GameState.player.cash), GameState.debt(), str(placed.get("ok", false)),
	])

func run() -> int:
	for row in [["medium", "SK"], ["hard", "RU"], ["medium", "AF"], ["medium", "HT"], ["medium", "IQ"], ["realistic", "SK"], ["easy", "SK"]]:
		_start(row[0], row[1])
	_start("medium", "SK")
	var firm: Dictionary = GameState.player_firms()[0]
	var sum_p := 0.0
	for day in 45:
		GameState.simulate_day()
		if firm.get("closed", false):
			print("M0_CAFE_CLOSED day=%d" % day)
			break
	var hist: Array = firm.get("history", [])
	var n := mini(30, hist.size())
	for i in range(hist.size() - n, hist.size()):
		sum_p += float(hist[i].get("profit", 0.0))
	var monthly := sum_p * (30.0 / maxf(float(n), 1.0))
	print("M0_CAFE days=%d cash=%.1f closed=%s monthly=%.1f player=%.0f debt=%.0f distress=%s" % [
		hist.size(), float(firm.get("cash", 0.0)), str(firm.get("closed", false)), monthly,
		float(GameState.player.cash), GameState.debt(), str(firm.get("distress", 0)),
	])
	if hist.size() > 0:
		var last: Dictionary = hist[hist.size() - 1]
		print("M0_CAFE_LAST rev=%.2f cogs=%.2f wages=%.2f rent=%.2f profit=%.2f" % [
			float(last.get("rev", 0.0)), float(last.get("cogs", 0.0)), float(last.get("wages", 0.0)),
			float(last.get("rent", 0.0)) + float(last.get("maintain", 0.0)), float(last.get("profit", 0.0)),
		])
	return 0
