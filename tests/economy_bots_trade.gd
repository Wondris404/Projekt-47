extends RefCounted
# Deň 0: dopyt domácností = dnešný makro vzorec. Clo a phi sa pohnú až po apply.
# Spustenie: godot --headless --path . -- economy_bots

var failures: int = 0

func _check(ok: bool, label: String, info: String = "") -> void:
	if not ok:
		failures += 1
		push_error("P47_BOTS_FAIL %s %s" % [label, info])
	print("P47_BOTS_CHK %s %s%s" % [label, "OK" if ok else "FAIL", (" — " + info) if info != "" else ""])

func _set_price(iso: String, cid: String, px: float) -> void:
	var book: Dictionary = MarketSystem._book(iso, cid)
	book["price"] = px

func _base(cid: String) -> float:
	return float(DataLoader.commodity(cid).get("base_price", 1.0))

func run() -> int:
	GameState.new_game({"country": "SK", "seed": 47, "loan": 0.0, "year": 2024, "wars": false})
	var n = DataLoader.country_ids.size()
	_check(n == 165, "countries_165", str(n))
	PopulationSystem.ensure()
	var pop: Dictionary = GameState.ext.get("population", {}).get("countries", {})
	var trade: Dictionary = GameState.ext.get("trade", {})
	_check(pop.size() == n and trade.size() == n, "ensured_all", "pop=%d trade=%d" % [pop.size(), trade.size()])
	var eu = 0
	var usmca = 0
	var mercosur = 0
	var empty_bloc = 0
	var share_bad = 0
	var spend_bad = 0
	var nan_bad = 0
	var household: Array = ["wheat", "meat", "electricity", "natural_gas", "coal", "construction", "textiles", "pharma", "fuel", "coffee", "food_service", "electronics", "automobiles", "logistics", "finance", "ai_services"]
	var industrial: Array = ["crude_oil", "iron_ore", "copper", "steel", "chemicals", "weapons", "arms", "pmc", "pmc_services", "ships", "aircraft", "compute"]
	for cid in industrial:
		if PopulationSystem.replaces_spend(cid):
			_check(false, "industrial_stays_macro", cid)
	for cid in household:
		if not PopulationSystem.replaces_spend(cid):
			_check(false, "household_replaces", cid)
	for iso in DataLoader.country_ids:
		var shares = 0.0
		for c in pop[iso].get("cohorts", []):
			shares += float(c.get("share", 0.0))
			if EconMath.is_bad(float(c.get("income", 0.0))):
				nan_bad += 1
		if abs(shares - 1.0) > 1e-6:
			share_bad += 1
		var macro_sum = 0.0
		var house_sum = 0.0
		for cid in household:
			var macro = PopulationSystem.macro_spend(str(iso), cid)
			var house = PopulationSystem.household_spend(str(iso), cid)
			macro_sum += macro
			house_sum += house
			if abs(house - macro) > 1e-6 or EconMath.is_bad(house):
				spend_bad += 1
				break
		if abs(house_sum - macro_sum) > 1e-4:
			spend_bad += 1
		var bloc = str(trade[iso].get("bloc", ""))
		if bloc == "EU":
			eu += 1
		elif bloc == "USMCA":
			usmca += 1
		elif bloc == "MERCOSUR":
			mercosur += 1
		elif bloc == "":
			empty_bloc += 1
		if MarketSystem.regime_phi(str(iso)) != 1.0:
			_check(false, "phi_day0", str(iso))
		if MarketSystem.effective_tariff("US", str(iso), "wheat") != 0.0 and bloc != "USMCA":
			pass
		if MarketSystem.effective_tariff("CN", str(iso), "wheat") > 0.0:
			_check(false, "tariff_day0", str(iso))
	_check(share_bad == 0, "shares_sum_1", "bad=%d" % share_bad)
	_check(spend_bad == 0 and nan_bad == 0, "day0_spend_identity", "spend_bad=%d nan=%d" % [spend_bad, nan_bad])
	_check(eu == 26 and usmca == 3 and mercosur == 1 and empty_bloc == 135, "blocs", "EU=%d USMCA=%d MERCOSUR=%d empty=%d" % [eu, usmca, mercosur, empty_bloc])
	var sk: Dictionary = trade["SK"]
	_check(str(sk.get("regime", "")) == "trade_bloc" and str(sk.get("bloc", "")) == "EU" and not bool(sk.get("applied", true)), "sk_bloc_not_applied")
	_check(MarketSystem.regime_phi("SK") == 1.0, "sk_phi_1")
	_check(MarketSystem.effective_tariff("US", "SK", "wheat") == 0.0, "sk_tariff_0")
	_check(MarketSystem.effective_tariff("DE", "SK", "electricity") == 0.0, "nontariff_power")
	var wheat_macro = PopulationSystem.macro_spend("SK", "wheat")
	var wheat_house = PopulationSystem.household_spend("SK", "wheat")
	_check(abs(wheat_house - wheat_macro) <= 1e-6, "sk_wheat", "macro=%.8f house=%.8f" % [wheat_macro, wheat_house])
	var panel = PopulationSystem.panel_text("SK")
	_check(panel.find("Ľudia v krajine") >= 0 and panel.find("Obchodný blok") >= 0 and panel.find("Clo 0") >= 0, "panel_sk", panel.substr(0, 180))
	_check(panel.find("Prežitie") >= 0 and panel.find("Zábava") >= 0, "panel_needs")
	var fun0 = PopulationSystem.household_spend("SK", "food_service")
	_set_price("SK", "meat", _base("meat") * 3.0)
	PopulationSystem.invalidate()
	var fun3 = PopulationSystem.household_spend("SK", "food_service")
	_check(fun3 < fun0 * 0.98, "meat3x_cuts_cafes", "before=%.4f after=%.4f" % [fun0, fun3])
	for cid in ["wheat", "meat", "electricity", "natural_gas", "coal", "construction"]:
		_set_price("SK", cid, _base(cid) * 30.0)
	PopulationSystem.invalidate()
	var fun_poor = PopulationSystem.household_spend("SK", "food_service")
	var coffee_poor = PopulationSystem.household_spend("SK", "coffee")
	_check(fun_poor == 0.0 and coffee_poor == 0.0, "below_survival_fun_zero", "food=%.4f coffee=%.4f" % [fun_poor, coffee_poor])
	_check(PopulationSystem.survival_deficit("SK") > 0.2, "survival_deficit", str(PopulationSystem.survival_deficit("SK")))
	for cid in ["wheat", "meat", "electricity", "natural_gas", "coal", "construction"]:
		_set_price("SK", cid, _base(cid))
	PopulationSystem.invalidate()
	var back = PopulationSystem.household_spend("SK", "food_service")
	_check(abs(back - fun0) <= 1e-6, "restored_day0", "back=%.6f fun0=%.6f" % [back, fun0])
	MarketSystem._cache_supply(false)
	var before = float(MarketSystem.sup_day.get("SK|wheat", 0.0))
	MarketSystem.set_hoard("SK", "wheat", 0.5)
	MarketSystem._cache_supply(false)
	var after = float(MarketSystem.sup_day.get("SK|wheat", 0.0))
	_check(after < before * 0.8 and after > 0.0, "hoard_cuts_supply", "before=%.4f after=%.4f" % [before, after])
	MarketSystem.set_hoard("SK", "wheat", 0.0)
	MarketSystem.set_export_ban("SK", "wheat", true)
	_check(MarketSystem.export_banned("SK", "wheat"), "export_ban_flag")
	MarketSystem.set_export_ban("SK", "wheat", false)
	MarketSystem.set_pending_regime("SK", "closed_trade", int(GameState.day_index) + 7)
	MarketSystem._apply_pending_regimes()
	_check(MarketSystem.regime_phi("SK") == 1.0 and MarketSystem.effective_tariff("US", "SK", "wheat") == 0.0, "pending_waits_a_week")
	MarketSystem.apply_regime_now("SK", "closed_trade")
	_check(abs(MarketSystem.regime_phi("SK") - 0.12) < 1e-9, "closed_phi", str(MarketSystem.regime_phi("SK")))
	var tar = MarketSystem.effective_tariff("US", "SK", "wheat")
	_check(abs(tar - 0.80) < 1e-9, "closed_tariff_us", str(tar))
	_check(MarketSystem.effective_tariff("DE", "SK", "wheat") == 0.0, "closed_inside_eu_still_zero")
	_check(MarketSystem.effective_tariff("US", "SK", "electricity") == 0.0, "closed_power_untaxed")
	var retal = MarketSystem.effective_tariff("SK", "US", "wheat")
	_check(retal > 0.0, "retaliation", str(retal))
	var news_hit = false
	for item in GameState.news:
		var blob = str(item)
		if typeof(item) == TYPE_DICTIONARY:
			blob = str(item.get("text", "")) + str(item.get("headline", ""))
		if blob.find("Odvetné clo") >= 0:
			news_hit = true
	_check(news_hit, "retaliation_news")
	for _i in 2:
		GameState.simulate_day()
	var band_bad = 0
	var nan_px = 0
	for iso2 in DataLoader.country_ids:
		for cid2 in DataLoader.commodity_ids:
			var px = MarketSystem.price(str(iso2), str(cid2))
			var b = _base(str(cid2))
			if EconMath.is_bad(px):
				nan_px += 1
			elif px < b * 0.22 - 0.001 or px > b * 6.5 + 0.001:
				band_bad += 1
	_check(band_bad == 0 and nan_px == 0, "prices_in_band", "band=%d nan=%d" % [band_bad, nan_px])
	var crime0 = Society.crime_base("SK", "Bratislava")
	_check(crime0 >= 3.0 and crime0 <= 90.0 and not EconMath.is_bad(crime0), "crime_still_bounded", str(crime0))
	if failures == 0:
		print("P47_BOTS_OK")
	else:
		print("P47_BOTS_FAIL count=%d" % failures)
	return 0 if failures == 0 else 1
