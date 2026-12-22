extends Node
# Obyvatelia nahrádzajú makro spend domácností. V deň 0 (a v prvý deň po loade)
# je výsledok zhodný s dnešným vzorcom: kotvy sa chytia na ceny v tom okamihu,
# takže samotné zapnutie systému nepohne cenou. Reakcia príde, až keď sa cena,
# mzda, nezamestnanosť alebo úrok pohnú od kotvy.

const COHORTS: Array = ["unemployed_poor", "workers", "service", "middle", "elite", "retirees"]
const SURVIVAL: Array = ["wheat", "meat", "electricity", "natural_gas", "coal", "construction"]
const BASIC: Array = ["textiles", "pharma", "fuel"]
const FUN: Array = ["coffee", "food_service", "electronics"]
const MOBILITY: Array = ["automobiles", "logistics"]
const LUXURY: Array = ["finance", "ai_services"]
const HOUSEHOLD: Array = ["wheat", "meat", "electricity", "natural_gas", "coal", "construction", "textiles", "pharma", "fuel", "coffee", "food_service", "electronics", "automobiles", "logistics", "finance", "ai_services"]
const NON_SURVIVAL: Array = ["textiles", "pharma", "fuel", "coffee", "food_service", "electronics", "automobiles", "logistics", "finance", "ai_services"]
const JOB: Dictionary = {
	"unemployed_poor": "bez práce",
	"workers": "v prevádzke",
	"service": "v službách",
	"middle": "v kancelárii",
	"elite": "vo vlastnej firme",
	"retirees": "na dôchodku",
}
const REGIME_NAME: Dictionary = {
	"free_trade": "Voľný obchod",
	"trade_bloc": "Obchodný blok",
	"protectionism": "Ochrana trhu",
	"closed_trade": "Uzavretý obchod",
}

var _household: Dictionary = {}
var _spend: Dictionary = {}
var _solved_day: Dictionary = {}
var _solved_gen: Dictionary = {}
var _anchor_ready: Dictionary = {}
var _rate0: Dictionary = {}
var _wage0: Dictionary = {}
var _unemp0: Dictionary = {}
var _px0: Dictionary = {}
var _deficit: Dictionary = {}
var _needs: Dictionary = {}
var _note: Dictionary = {}
var _panel_cache: Dictionary = {}
var _faults: Array = []
var _cache_gen: int = 0

func _ready() -> void:
	for cid in HOUSEHOLD:
		_household[cid] = true

func reset_runtime() -> void:
	_spend.clear()
	_solved_day.clear()
	_solved_gen.clear()
	_anchor_ready.clear()
	_rate0.clear()
	_wage0.clear()
	_unemp0.clear()
	_px0.clear()
	_deficit.clear()
	_needs.clear()
	_note.clear()
	_panel_cache.clear()
	_cache_gen += 1

func invalidate() -> void:
	_cache_gen += 1
	_panel_cache.clear()

func replaces_spend(cid: String) -> bool:
	return _household.has(cid)

func macro_spend(iso: String, cid: String) -> float:
	if not GameState.world.has(iso):
		return 0.0
	var com: Dictionary = DataLoader.commodity(cid)
	var c: Dictionary = GameState.world[iso]
	var gdp_eur = float(c.get("gdp_usd", 0.0)) / max(GameState.usd_per_eur, 0.2)
	var rich = EconMath.rich_index(float(c.get("gdp_pc_usd", 10000.0)))
	var w = float(com.get("weight", 0.01))
	w *= lerpf(float(com.get("poor_mult", 1.0)), float(com.get("rich_mult", 1.0)), rich)
	return gdp_eur * w / 365.0

func household_spend(iso: String, cid: String) -> float:
	if not replaces_spend(cid):
		return macro_spend(iso, cid)
	_ensure_solved(iso)
	var row: Dictionary = _spend.get(iso, {})
	var v = float(row.get(cid, macro_spend(iso, cid)))
	if EconMath.is_bad(v):
		_fault("PopulationSystem: NaN dopyt %s %s" % [iso, cid])
		return macro_spend(iso, cid)
	return v

func survival_deficit(iso: String) -> float:
	return float(_deficit.get(iso, 0.0))

func prepare_day(active: Dictionary, _dt: Dictionary) -> void:
	ensure()
	for iso in active.keys():
		_ensure_solved(str(iso))
		_write_country(str(iso))

func ensure() -> void:
	if typeof(GameState.ext) != TYPE_DICTIONARY:
		GameState.ext = {}
	var ext: Dictionary = GameState.ext
	if typeof(ext.get("population")) != TYPE_DICTIONARY:
		ext["population"] = {"version": 1, "countries": {}}
	var pop: Dictionary = ext["population"]
	pop["version"] = 1
	if typeof(pop.get("countries")) != TYPE_DICTIONARY:
		pop["countries"] = {}
	if typeof(ext.get("trade")) != TYPE_DICTIONARY:
		ext["trade"] = {}
	for iso in DataLoader.country_ids:
		if not pop["countries"].has(iso):
			pop["countries"][iso] = _blank_country(str(iso))
		if not ext["trade"].has(iso):
			ext["trade"][iso] = _blank_trade(str(iso))
		else:
			_fill_trade_defaults(ext["trade"][iso], str(iso))

func panel_text(iso: String) -> String:
	if not GameState.world.has(iso):
		return "Ľudia v krajine\nĽudia v krajine sa ešte neprepočítali."
	ensure()
	var trade: Dictionary = GameState.ext.get("trade", {}).get(iso, {})
	var sig = "%d|%s|%s|%d" % [int(GameState.day_index / 7), str(trade.get("regime", "")), str(bool(trade.get("applied", false))), _cache_gen]
	var cached: Dictionary = _panel_cache.get(iso, {})
	if str(cached.get("sig", "")) == sig and str(cached.get("text", "")) != "":
		return str(cached.get("text", ""))
	var text = _build_panel(iso)
	_panel_cache[iso] = {"sig": sig, "text": text}
	return text

func _ensure_solved(iso: String) -> void:
	if str(_solved_day.get(iso, -99999)) == str(GameState.day_index) and int(_solved_gen.get(iso, -1)) == _cache_gen and _spend.has(iso):
		return
	_solve_country(iso)

func _capture_anchors(iso: String) -> void:
	if _anchor_ready.has(iso):
		return
	var cen: Dictionary = GameState.central.get(iso, {})
	_rate0[iso] = float(cen.get("base_rate", cen.get("policy", 0.02)))
	_wage0[iso] = LawSystem.wage_mult(iso)
	_unemp0[iso] = float(GameState.world.get(iso, {}).get("unemployment", 0.05))
	var px = {}
	for cid in SURVIVAL:
		px[cid] = MarketSystem.price(iso, cid)
	_px0[iso] = px
	_anchor_ready[iso] = true

func _price_ratio(iso: String, cid: String) -> float:
	var px = MarketSystem.price(iso, cid)
	var anchored = float(_px0.get(iso, {}).get(cid, px))
	return px / max(anchored, 0.05)

func _buy_fill(iso: String, cid: String) -> float:
	var books = GameState.markets.get(iso, {})
	if typeof(books) != TYPE_DICTIONARY or not books.has(cid):
		return 1.0
	return float(books[cid].get("buy_fill", 1.0))

func _shift_for(iso: String, cid: String) -> float:
	var ratio = _price_ratio(iso, cid)
	var shift = 0.0
	if ratio > 1.001:
		shift = clampf((ratio - 1.0) / 4.0, 0.0, 0.55)
	var fill = _buy_fill(iso, cid)
	if fill < 0.7:
		shift = max(shift, clampf((0.7 - fill) / 0.7, 0.0, 0.45))
	return shift

func _solve_country(iso: String) -> void:
	_capture_anchors(iso)
	if not GameState.world.has(iso):
		_spend[iso] = {}
		_deficit[iso] = 0.0
		_mark_solved(iso)
		return
	var base_money = {}
	for cid in HOUSEHOLD:
		base_money[cid] = macro_spend(iso, cid)
	var wage0 = max(float(_wage0.get(iso, 1.0)), 0.0001)
	var wage_f = LawSystem.wage_mult(iso) / wage0
	var cen: Dictionary = GameState.central.get(iso, {})
	var rate = float(cen.get("base_rate", cen.get("policy", 0.02)))
	var extra_rate = max(0.0, rate - float(_rate0.get(iso, rate)))
	var damp = 1.0
	if extra_rate > 0.001:
		damp = clampf(1.0 - extra_rate * 2.5, 0.45, 1.0)
	var unemp = float(GameState.world[iso].get("unemployment", 0.05))
	var extra_u = unemp - float(_unemp0.get(iso, unemp))
	var save_frac = 0.0
	if extra_u > 0.005:
		save_frac = clampf(extra_u * 1.5, 0.0, 0.35)
	var meat_shift = _shift_for(iso, "meat")
	var gas_shift = _shift_for(iso, "natural_gas")
	var survival_still = true
	for cid in SURVIVAL:
		if abs(_price_ratio(iso, cid) - 1.0) > 0.001:
			survival_still = false
			break
	if survival_still and meat_shift <= 0.0 and gas_shift <= 0.0 and damp == 1.0 and save_frac <= 0.0 and abs(wage_f - 1.0) <= 1e-9:
		_spend[iso] = base_money
		_deficit[iso] = 0.0
		_needs[iso] = [1.0, 1.0, 1.0, 1.0, 1.0]
		_note[iso] = "Košík je na štartových cenách."
		_mark_solved(iso)
		return
	var base_p = {}
	var gamma = {}
	for cid in SURVIVAL:
		base_p[cid] = max(float(DataLoader.commodity(cid).get("base_price", 1.0)), 0.05)
		gamma[cid] = base_money[cid] * wage_f / base_p[cid]
	if meat_shift > 0.0:
		var moved_m = float(gamma["meat"]) * meat_shift
		gamma["meat"] = float(gamma["meat"]) - moved_m
		gamma["wheat"] = float(gamma["wheat"]) + moved_m * base_p["meat"] / base_p["wheat"]
	if gas_shift > 0.0:
		var moved_g = float(gamma["natural_gas"]) * gas_shift
		gamma["natural_gas"] = float(gamma["natural_gas"]) - moved_g
		var half = moved_g * 0.5 * base_p["natural_gas"]
		gamma["coal"] = float(gamma["coal"]) + half / base_p["coal"]
		gamma["electricity"] = float(gamma["electricity"]) + half / base_p["electricity"]
	var y = 0.0
	for cid in HOUSEHOLD:
		y += float(base_money[cid]) * wage_f
	var S = 0.0
	var px = {}
	for cid in SURVIVAL:
		px[cid] = MarketSystem.price(iso, cid)
		S += float(gamma[cid]) * px[cid]
	var out = {}
	var deficit = 0.0
	if y >= S:
		for cid in SURVIVAL:
			out[cid] = float(gamma[cid]) * px[cid]
		if damp < 1.0:
			out["construction"] = float(out["construction"]) * damp
		var ns_sum = 0.0
		for cid in NON_SURVIVAL:
			ns_sum += float(base_money[cid]) * wage_f
		var pool = max(0.0, y - S) * (1.0 - save_frac)
		for cid in NON_SURVIVAL:
			var share = 0.0 if ns_sum <= 0.0 else (float(base_money[cid]) * wage_f) / ns_sum
			var money = pool * share
			if cid == "automobiles":
				money *= damp
			out[cid] = money
	else:
		deficit = clampf(1.0 - y / max(S, 0.01), 0.0, 1.0)
		for cid in NON_SURVIVAL:
			out[cid] = 0.0
		var sw = 0.0
		for cid in SURVIVAL:
			sw += float(gamma[cid]) * px[cid]
		for cid in SURVIVAL:
			out[cid] = y * float(gamma[cid]) * px[cid] / max(sw, 0.01)
	for cid in HOUSEHOLD:
		if EconMath.is_bad(float(out.get(cid, 0.0))):
			_fault("PopulationSystem: NaN košík %s %s" % [iso, cid])
			out[cid] = float(base_money[cid])
	_spend[iso] = out
	_deficit[iso] = deficit
	_needs[iso] = [
		_layer_fill(out, base_money, wage_f, SURVIVAL),
		_layer_fill(out, base_money, wage_f, BASIC),
		_layer_fill(out, base_money, wage_f, FUN),
		_layer_fill(out, base_money, wage_f, MOBILITY),
		_layer_fill(out, base_money, wage_f, LUXURY),
	]
	_note[iso] = _weekly_note(deficit, meat_shift, gas_shift, save_frac, float(_needs[iso][2]))
	_mark_solved(iso)

func _layer_fill(out: Dictionary, base_money: Dictionary, wage_f: float, layer: Array) -> float:
	var now = 0.0
	var was = 0.0
	for cid in layer:
		now += float(out.get(cid, 0.0))
		was += float(base_money.get(cid, 0.0)) * wage_f
	if was <= 0.0:
		return 1.0
	return clampf(now / was, 0.0, 1.0)

func _weekly_note(deficit: float, meat_shift: float, gas_shift: float, save_frac: float, fun_fill: float) -> String:
	if deficit > 0.05:
		return "Ľudia režú zábavu, ide o chlieb a teplo."
	if fun_fill < 0.98 and meat_shift > 0.05:
		return "Kaviarne idú dole, ľudia škrtajú zábavu."
	if gas_shift > 0.05:
		return "Plyn je drahý, teplo ide z uhlia a elektriny."
	if save_frac > 0.0:
		return "Domácnosti šetria, kaviarne to cítia."
	return "Košík je na štartových cenách."

func _mark_solved(iso: String) -> void:
	_solved_day[iso] = GameState.day_index
	_solved_gen[iso] = _cache_gen

func _blank_trade(iso: String) -> Dictionary:
	var bloc = _data_bloc(iso)
	var regime = "trade_bloc" if bloc != "" else "free_trade"
	return {
		"regime": regime,
		"bloc": bloc,
		"tariff": _statutory_tariff(regime),
		"applied": false,
		"export_bans": {},
		"hoard": {},
		"retaliation": {},
		"tariff_rev_m": 0.0,
		"pending_regime": "",
		"apply_day": -1,
		"weekly_note": "",
	}

func _fill_trade_defaults(row: Dictionary, iso: String) -> void:
	if not row.has("regime"):
		var bloc = _data_bloc(iso)
		row["regime"] = "trade_bloc" if bloc != "" else "free_trade"
		row["bloc"] = bloc
	if not row.has("bloc"):
		row["bloc"] = _data_bloc(iso)
	if not row.has("tariff"):
		row["tariff"] = _statutory_tariff(str(row.get("regime", "free_trade")))
	if not row.has("applied"):
		row["applied"] = false
	if typeof(row.get("export_bans")) != TYPE_DICTIONARY:
		row["export_bans"] = {}
	if typeof(row.get("hoard")) != TYPE_DICTIONARY:
		row["hoard"] = {}
	if typeof(row.get("retaliation")) != TYPE_DICTIONARY:
		row["retaliation"] = {}
	if not row.has("tariff_rev_m"):
		row["tariff_rev_m"] = 0.0
	if not row.has("pending_regime"):
		row["pending_regime"] = ""
	if not row.has("apply_day"):
		row["apply_day"] = -1
	if not row.has("weekly_note"):
		row["weekly_note"] = ""

func _data_bloc(iso: String) -> String:
	var c: Dictionary = DataLoader.countries.get(iso, {})
	var bloc = str(c.get("trade_bloc", ""))
	if bloc == "" and bool(c.get("eu", false)):
		return "EU"
	return bloc

func _statutory_tariff(regime: String) -> float:
	match regime:
		"free_trade":
			return 0.0
		"trade_bloc":
			return 0.12
		"protectionism":
			return 0.25
		"closed_trade":
			return 0.80
		_:
			return 0.0

func _shares(iso: String) -> Dictionary:
	var c: Dictionary = GameState.world.get(iso, DataLoader.countries.get(iso, {}))
	var u = clampf(float(c.get("unemployment", 0.05)), 0.02, 0.40)
	var ind = max(float(c.get("industry_share", 0.25)), 0.04)
	var sv = max(float(c.get("services_share", 0.5)), 0.04)
	var raw = {
		"unemployed_poor": u,
		"workers": ind * 0.95,
		"service": sv * 0.42,
		"middle": sv * 0.30,
		"elite": 0.035 + sv * 0.01,
		"retirees": 0.11 + (1.0 - sv) * 0.04,
	}
	var sum = 0.0
	for id in COHORTS:
		sum += float(raw[id])
	var out = {}
	for id in COHORTS:
		out[id] = float(raw[id]) / max(sum, 0.0001)
	return out

func _incomes(iso: String, shares: Dictionary) -> Dictionary:
	var c: Dictionary = GameState.world.get(iso, DataLoader.countries.get(iso, {}))
	var monthly = float(c.get("gdp_pc_usd", 10000.0)) / max(GameState.usd_per_eur, 0.2) / 12.0
	var mult = {
		"unemployed_poor": 0.35,
		"workers": 0.85,
		"service": 0.72,
		"middle": 1.35,
		"elite": 3.8,
		"retirees": 0.42,
	}
	var weighted = 0.0
	for id in COHORTS:
		weighted += float(shares[id]) * float(mult[id])
	var scale = 1.0 / max(weighted, 0.01)
	var out = {}
	for id in COHORTS:
		out[id] = monthly * float(mult[id]) * scale
	return out

func _sol_of(iso: String, deficit: float, meat_shift: float, gas_shift: float) -> float:
	var c: Dictionary = GameState.world.get(iso, {})
	var rich = EconMath.rich_index(float(c.get("gdp_pc_usd", 10000.0)))
	return clampf(32.0 + rich * 55.0 - deficit * 40.0 - gas_shift * 12.0 - meat_shift * 6.0, 4.0, 97.0)

func _blank_country(iso: String) -> Dictionary:
	var shares = _shares(iso)
	var incomes = _incomes(iso, shares)
	var sol = _sol_of(iso, 0.0, 0.0, 0.0)
	var cohorts = []
	var save_m = {"unemployed_poor": 0.6, "workers": 1.4, "service": 1.2, "middle": 3.5, "elite": 6.5, "retirees": 4.0}
	for id in COHORTS:
		var own = clampf(sol + _sol_bias(id), 4.0, 97.0)
		cohorts.append({
			"id": id,
			"share": float(shares[id]),
			"income": float(incomes[id]),
			"sol": own,
			"savings": float(incomes[id]) * float(save_m[id]),
		})
	var u = float(GameState.world.get(iso, {}).get("unemployment", 0.05))
	return {
		"cohorts": cohorts,
		"needs_fill": [1.0, 1.0, 1.0, 1.0, 1.0],
		"sol_avg": sol,
		"grey_share": clampf(u * 0.85, 0.0, 0.65),
		"survival_deficit": 0.0,
		"weekly_note": "Košík je na štartových cenách.",
	}

func _sol_bias(id: String) -> float:
	match id:
		"unemployed_poor":
			return -18.0
		"workers":
			return -4.0
		"service":
			return -6.0
		"middle":
			return 10.0
		"elite":
			return 22.0
		"retirees":
			return -8.0
		_:
			return 0.0

func _write_country(iso: String) -> void:
	ensure()
	var pop: Dictionary = GameState.ext["population"]["countries"]
	if not pop.has(iso):
		pop[iso] = _blank_country(iso)
	var row: Dictionary = pop[iso]
	var deficit = float(_deficit.get(iso, 0.0))
	var sol = _sol_of(iso, deficit, _shift_for(iso, "meat"), _shift_for(iso, "natural_gas"))
	var u = float(GameState.world.get(iso, {}).get("unemployment", 0.05))
	row["sol_avg"] = sol
	row["grey_share"] = clampf(u * 0.85 + deficit * 0.4, 0.0, 0.65)
	row["survival_deficit"] = deficit
	row["needs_fill"] = _needs.get(iso, [1.0, 1.0, 1.0, 1.0, 1.0])
	row["weekly_note"] = str(_note.get(iso, "Košík je na štartových cenách."))
	var cohorts: Array = row.get("cohorts", [])
	for c in cohorts:
		if typeof(c) != TYPE_DICTIONARY:
			continue
		var own = clampf(sol + _sol_bias(str(c.get("id", ""))), 4.0, 97.0)
		c["sol"] = own
		var income = float(c.get("income", 0.0))
		var save = float(c.get("savings", 0.0))
		if deficit > 0.05:
			save = max(0.0, save - income * 0.02)
		else:
			save += income * 0.004
		c["savings"] = save

func _state_word(sol: float, deficit: float) -> String:
	if deficit > 0.35 and sol < 42.0:
		return "Hlad"
	if sol < 42.0:
		return "Úzko"
	if sol < 58.0:
		return "Stačí"
	if sol < 78.0:
		return "Pohodlie"
	return "Prebytok"

func _need_sentence(layer_i: int, fill: float) -> String:
	var calm = [
		"Chlieb a teplo vychádzajú.",
		"Oblečenie, lieky a palivo idú.",
		"Kaviarne a elektronika idú.",
		"Autá a doprava idú.",
		"Banky a drahšie služby idú.",
	]
	var tight = [
		"Na chlieb a teplo už nezvýši.",
		"Lieky a palivo sa škrtajú.",
		"Kaviarne prichádzajú o tržby.",
		"Autá sa odkladajú.",
		"Luxus je vypnutý.",
	]
	var i = clampi(layer_i, 0, 4)
	if fill < 0.98:
		return tight[i]
	return calm[i]

func _build_panel(iso: String) -> String:
	var pop: Dictionary = GameState.ext.get("population", {}).get("countries", {}).get(iso, {})
	if pop.is_empty() or typeof(pop.get("cohorts")) != TYPE_ARRAY:
		return "Ľudia v krajine\nĽudia v krajine sa ešte neprepočítali."
	var deficit = float(_deficit.get(iso, pop.get("survival_deficit", 0.0)))
	var lines: Array = ["Ľudia v krajine"]
	var cohorts: Array = pop["cohorts"]
	var worst: Dictionary = {}
	var middle: Dictionary = {}
	var elite: Dictionary = {}
	var worst_sol = 999.0
	for c in cohorts:
		if typeof(c) != TYPE_DICTIONARY:
			continue
		var id = str(c.get("id", ""))
		var share = float(c.get("share", 0.0))
		var income = float(c.get("income", 0.0))
		var save = float(c.get("savings", 0.0))
		var sol = float(c.get("sol", 50.0))
		var word = _state_word(sol, deficit)
		var label = _cohort_label(id)
		lines.append("%s  %d %%  %s/mes  úspory %s  %s" % [label, int(round(share * 100.0)), EconMath.eur(income), EconMath.eur(save), word])
		if sol < worst_sol:
			worst_sol = sol
			worst = c
		if id == "middle":
			middle = c
		if id == "elite":
			elite = c
	var names = ["Prežitie", "Základ", "Zábava", "Mobilita", "Luxus"]
	var fills: Array = pop.get("needs_fill", [1, 1, 1, 1, 1])
	if _needs.has(iso):
		fills = _needs[iso]
	for i in 5:
		var fill = float(fills[i]) if i < fills.size() else 1.0
		lines.append("%s  %d %%  %s" % [names[i], int(round(fill * 100.0)), _need_sentence(i, fill)])
	lines.append(_citizen_line(iso, worst, deficit, true))
	lines.append(_citizen_line(iso, middle, deficit, false))
	lines.append(_citizen_line(iso, elite, deficit, false))
	lines.append(_trade_line(iso))
	var note = str(_note.get(iso, pop.get("weekly_note", "")))
	if note != "":
		lines.append(note)
	return "\n".join(lines)

func _cohort_label(id: String) -> String:
	match id:
		"unemployed_poor":
			return "Chudobní a bez práce"
		"workers":
			return "Robotníci"
		"service":
			return "Služby"
		"middle":
			return "Stredná vrstva"
		"elite":
			return "Elita"
		"retirees":
			return "Dôchodcovia"
		_:
			return id

func _citizen_line(iso: String, cohort: Dictionary, deficit: float, worst: bool) -> String:
	if cohort.is_empty():
		return "—"
	var id = str(cohort.get("id", "workers"))
	var h = absi((iso + id).hash())
	var gender = "f" if h % 2 == 0 else "m"
	var who = DataLoader.person_name(iso, h, gender)
	var age = 24 + (h % 42)
	if id == "retirees":
		age = 66 + (h % 18)
	var income = float(cohort.get("income", 0.0))
	var rent = _rent_share(iso, id)
	var sol = float(cohort.get("sol", 50.0))
	var word = _state_word(sol, deficit)
	var line = "%s, %d r., %s, %s mesačne, nájom %d %%. %s." % [who, age, str(JOB.get(id, "v práci")), EconMath.eur(income), int(round(rent * 100.0)), word]
	if worst and (word == "Hlad" or word == "Úzko"):
		line += " Dá sa zatlačiť štrajkom v Politike."
	elif id == "elite":
		line += " Dá sa zatlačiť lobingom vo Vplyve."
	return line

func _rent_share(iso: String, cohort_id: String) -> float:
	var cons = macro_spend(iso, "construction")
	var y = 0.0
	for cid in HOUSEHOLD:
		y += macro_spend(iso, cid)
	var base = cons / max(y, 0.01)
	var scale = 1.35 if cohort_id == "unemployed_poor" or cohort_id == "retirees" else 1.0
	if cohort_id == "elite":
		scale = 0.45
	elif cohort_id == "middle":
		scale = 0.8
	return clampf(base * scale, 0.04, 0.7)

func _trade_line(iso: String) -> String:
	var row: Dictionary = GameState.ext.get("trade", {}).get(iso, {})
	var regime = str(row.get("regime", "free_trade"))
	var bloc = str(row.get("bloc", ""))
	var applied = bool(row.get("applied", false))
	var name = str(REGIME_NAME.get(regime, regime))
	var where = name if bloc == "" else "%s, %s" % [name, bloc]
	var rate = 0.0
	if applied:
		rate = float(row.get("tariff", 0.0))
	var clo = "Clo %s." % EconMath.pct(rate)
	if applied and bloc != "":
		clo = "Clo mimo bloku %s. V bloku 0 %%." % EconMath.pct(rate)
	var sentence = "Clo zatiaľ neúčinkuje."
	if applied:
		sentence = str(row.get("weekly_note", ""))
		if sentence == "":
			sentence = "Clo už platí."
	return "Obchod: %s. %s %s" % [where, clo, sentence]

func _fault(msg: String) -> void:
	_faults.append(msg)
	push_error(msg)
	var tree = get_tree()
	if tree == null:
		return
	var scene = tree.current_scene
	if scene != null and scene.has_method("dev_log"):
		scene.dev_log(msg)
