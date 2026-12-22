extends RefCounted
# Regresný test pre všetkých 13 nálezov z 60-minútového playtestu (Projekt-47-hodina.docx)
# vrátane zlatej skúšky: nová hra Medium / Slovensko / seed 47 / štartovací balík / BEZ dev.
# Spustenie: Godot --headless --path . -- playtest_regressions (aj v grafickom okne cez -- playtest_regressions).

var failures: int = 0

func _frames(host: Node, n: int = 4) -> void:
	var tree := host.get_tree()
	for _i in n:
		await tree.process_frame

func _check(ok: bool, label: String, info: String = "") -> void:
	if not ok:
		failures += 1
		push_error("PLAYTEST_FAIL %s %s" % [label, info])
	print("PLAYTEST_CHK %s %s%s" % [label, "OK" if ok else "FAIL", (" — " + info) if info != "" else ""])

func _press(host: Node, btn: BaseButton) -> void:
	btn.pressed.emit()
	await _frames(host, 2)

func run_host(game: Node) -> void:
	await _frames(game, 6)
	game._end_splash()
	game.win_mgr.persist = false

	var root := game.get_tree().root
	var gs = root.get_node("GameState")
	var pol = root.get_node("PoliticsSystem")
	var ind = root.get_node("IndustrySystem")
	var sm = root.get_node("StockMarket")
	var tr = root.get_node("Transport")
	var ships = root.get_node("ShipSystem")
	var terrain = root.get_node("TerrainSystem")

	# 0) Štart novej hry bez cheatov: Medium, Slovensko, seed 47, štartovací balík, bez dev
	game._on_start({
		"country": "SK",
		"year": 2024,
		"seed": 47,
		"starter": true,
		"tutorial": false,
		"mode": "medium",
		"nick": "Hráč",
		"gender": "muž",
		"dev": false,
	})
	await _frames(game, 6)
	_check(gs.running and not bool(gs.config.get("dev", false)), "start_no_dev")
	_check(gs.player_firms().size() == 1, "start_starter_cafe", "firms=%d" % gs.player_firms().size())

	# 1) #1 Výskum bez cheatov: klik na Odrody / prvý uzol spustí výskum, zamknutý aj hotový dajú jasnú hlášku
	game.show_tab("Výskum")
	await _frames(game, 3)
	var btn_agro: Button = game.research_box.find_child("Research_agro1", true, false) as Button
	if btn_agro == null:
		btn_agro = game.research_box.find_child("Research_auto1", true, false) as Button
	_check(btn_agro != null and not btn_agro.disabled, "bug1_research_btn_enabled", str(btn_agro))
	var cash_before_r: float = float(gs.player.cash)
	if btn_agro != null:
		await _press(game, btn_agro)
	_check(gs.research_running().size() == 1 and float(gs.player.cash) < cash_before_r, "bug1_research_started_no_cheats", "running=%d cash=%.0f->%.0f" % [gs.research_running().size(), cash_before_r, float(gs.player.cash)])
	_check(game.research_label.text.find("1/") >= 0 and game.feedback_label != null and game.feedback_label.text.find("spustený") >= 0, "bug1_research_feedback_ok", game.feedback_label.text if game.feedback_label else "null")

	# Klik na zamknutý uzol (vyžaduje prerekvizitu) musí vypísať jasný dôvod, nie mlčať
	var btn_locked: Button = game.research_box.find_child("Research_upg3", true, false) as Button
	if btn_locked == null:
		btn_locked = game.research_box.find_child("Research_auto2", true, false) as Button
	_check(btn_locked != null and not btn_locked.disabled, "bug1_locked_research_clickable")
	if btn_locked != null:
		await _press(game, btn_locked)
	_check(game.feedback_label.visible and game.feedback_label.text.find("Najprv dokonči") >= 0, "bug1_locked_research_explains", game.feedback_label.text)

	# Klik na hotový uzol musí povedať „Už hotové.“, nie mlčať
	gs.player.done.append("logistics1")
	game._refresh_research(true)
	await _frames(game, 2)
	var btn_done: Button = game.research_box.find_child("Research_logistics1", true, false) as Button
	_check(btn_done != null and not btn_done.disabled and btn_done.text.begins_with("✔ "), "bug1_done_research_clickable")
	if btn_done != null:
		await _press(game, btn_done)
	_check(game.feedback_label.visible and game.feedback_label.text.find("hotové") >= 0, "bug1_done_research_explains", game.feedback_label.text)

	# 2) #11 Toast neprekrýva ľavý panel (VÝSKUM) a má z_index nad oknami
	if not game.side_panel.visible:
		game.toggle_side_panel()
		await _frames(game, 2)
	game._feedback("Dividendy z tvojich firiem: +8 802 €", true)
	await _frames(game, 3)
	var toast_rect: Rect2 = game.feedback_label.get_global_rect()
	var side_rect: Rect2 = game.side_panel.get_global_rect()
	_check(game.feedback_label.z_index >= 90, "bug11_toast_z_index", "z=%d" % game.feedback_label.z_index)
	_check(toast_rect.position.x >= side_rect.end.x - 1.0, "bug11_toast_outside_side_panel", "toast=%s side=%s" % [str(toast_rect), str(side_rect)])

	# 3) #5 Vylepšenie firmy na úroveň 2 pred cheatmi + #13.3 Detail firmy sa otvára na vrchu
	var cafe_id: String = str(gs.player_firms()[0].id)
	game.open_firm_detail(cafe_id)
	await _frames(game, 4)
	if game._detail_scroll != null:
		game._detail_scroll.scroll_vertical = 220
	game.close_firm_detail()
	await _frames(game, 2)
	game.open_firm_detail(cafe_id)
	await _frames(game, 4)
	_check(game._detail_scroll != null and game._detail_scroll.scroll_vertical == 0, "bug13_firm_detail_scroll_top", "scroll=%d" % (game._detail_scroll.scroll_vertical if game._detail_scroll else -1))

	var upg_btn: Button = game.firm_detail_panel.find_child("UpgradeFirm", true, false) as Button
	var upg_stat: Label = game.firm_detail_panel.find_child("UpgradeStatus", true, false) as Label
	_check(upg_btn != null and upg_stat != null and upg_stat.text.find("Modernizácia") >= 0, "bug5_upgrade_pre_hint", upg_stat.text if upg_stat else "null")
	if upg_btn != null:
		await _press(game, upg_btn)
	upg_stat = game.firm_detail_panel.find_child("UpgradeStatus", true, false) as Label
	_check(game.feedback_label.text.find("Modernizácia") >= 0 and upg_stat != null and upg_stat.visible and upg_stat.text.find("Modernizácia") >= 0, "bug5_upgrade_blocked_explains", game.feedback_label.text)

	# Po dokončení výskumu upg2 vylepšenie prejde a odpočíta peniaze
	gs.player.done.append("upg2")
	gs.player.cash = maxf(float(gs.player.cash), 300000.0)
	game._fill_firm_detail()
	await _frames(game, 2)
	var cash_before_upg: float = float(gs.player.cash)
	upg_btn = game.firm_detail_panel.find_child("UpgradeFirm", true, false) as Button
	if upg_btn != null:
		await _press(game, upg_btn)
	_check(ind.firm_level(gs.firm_by_id(cafe_id)) == 2 and float(gs.player.cash) < cash_before_upg, "bug5_upgrade_succeeds_after_research", "lvl=%d" % ind.firm_level(gs.firm_by_id(cafe_id)))
	game.close_firm_detail()

	# 4) #2 Výstavba -> Návrhy (ArmsPanel): z_index toastu, inline status, slovenské názvy
	game._toggle_arms()
	await _frames(game, 3)
	var arms_panel: Control = game.get_node_or_null("ArmsPanel") as Control
	var arms_buy: Button = game._find_button(arms_panel, "Kúpiť blueprint")
	var arms_make: Button = game._find_button(arms_panel, "Navrhnúť")
	_check(arms_panel != null and arms_buy != null and arms_make != null, "bug2_arms_panel_controls")
	if arms_buy != null:
		await _press(game, arms_buy)
	var arms_status: Label = arms_panel.find_child("ArmsStatus", true, false) as Label
	_check(arms_status != null and arms_status.visible and arms_status.text.find("Zbrojovka") >= 0 and arms_status.text.find("arms_plant") < 0, "bug2_arms_localized_reason", arms_status.text if arms_status else "null")
	_check(game.feedback_label.z_index > arms_panel.z_index, "bug2_toast_above_arms_panel", "toast_z=%d arms_z=%d" % [game.feedback_label.z_index, arms_panel.z_index])
	if arms_make != null:
		await _press(game, arms_make)
	_check(arms_status.text.find("blueprint") >= 0, "bug2_arms_design_explains", arms_status.text)
	arms_panel.visible = false

	# 5) #4 Lode (ShipsPanel): inline hláška pri chýbajúcej lodenici / hotovosti + slovenské názvy nákladu
	gs.player.cash = 17500000.0
	game._toggle_ships()
	await _frames(game, 3)
	var ships_panel: Control = game.get_node_or_null("ShipsPanel") as Control
	var ship_pick: OptionButton = ships_panel.find_child("ShipPick", true, false) as OptionButton
	for i in ship_pick.item_count:
		if str(ship_pick.get_item_metadata(i)) == "general":
			ship_pick.select(i)
			break
	var btn_yard: Button = game._find_button(ships_panel, "Postaviť v lodenici")
	var btn_buy_ship: Button = game._find_button(ships_panel, "Kúpiť od štátu")
	var btn_sell_mil: Button = game._find_button(ships_panel, "Predať prvú vojenskú loď")
	if btn_yard != null:
		await _press(game, btn_yard)
	var ships_status: Label = ships_panel.find_child("ShipsStatus", true, false) as Label
	_check(ships_status != null and ships_status.visible and ships_status.text.find("lodenica") >= 0, "bug4_ship_yard_explains", ships_status.text if ships_status else "null")
	if btn_buy_ship != null:
		await _press(game, btn_buy_ship)
	_check(ships_status.text.find("€") >= 0 and game.feedback_label.z_index > ships_panel.z_index, "bug4_ship_cash_explains", ships_status.text)
	gs.player.cash = 60000000.0
	var b_err: String = ""
	for sid_k in ships.catalog.keys():
		if str(ships.spec(str(sid_k)).get("cargo", "")) == "crude_oil":
			b_err = str(ships.buy(str(sid_k), false))
			break
	_check(b_err == "" and ships.fleet().size() >= 1, "bug4_ship_bought", b_err)
	var sinfo: String = str(ships.info(str(ships.fleet()[0].id)))
	_check(sinfo.find("Ropa") >= 0 and sinfo.find("crude_oil") < 0, "bug13_ship_cargo_localized", sinfo)
	if btn_sell_mil != null:
		await _press(game, btn_sell_mil)
	_check(ships_status.text.find("Žiadna vojenská loď") >= 0, "bug4_no_mil_ship_explains", ships_status.text)
	ships_panel.visible = false

	# 6) #3 Burza -> Korporácia / Holding + #7 INDEX P47 + -0 %
	gs.player.done.append("score1")
	gs.player.cash = 2000000.0
	ind.place_firm("SK", "bakery")
	_check(gs.player_firms().size() >= 2, "bug3_two_firms_ready")
	game.toggle_burza()
	await _frames(game, 4)
	var sv = game.burza_win.find_child("StockView", true, false)
	var cbs: Array[CheckBox] = []
	for ch in sv.corp_firms.get_children():
		if ch is CheckBox:
			cbs.append(ch)
	_check(cbs.size() >= 2, "bug3_two_checkboxes_present", "count=%d" % cbs.size())
	if cbs.size() >= 2:
		cbs[0].button_pressed = true
		cbs[1].button_pressed = true
		var pressed_col: Color = cbs[0].get_theme_color("font_pressed_color")
		_check(pressed_col.get_luminance() > 0.6, "bug3_checkbox_pressed_readable", str(pressed_col))
	for _d in 8:
		gs.simulate_day()
	await _frames(game, 4)
	var kept: int = 0
	for ch in sv.corp_firms.get_children():
		if ch is CheckBox and ch.button_pressed:
			kept += 1
	_check(kept == 2, "bug3_checkboxes_persist_weekly_refresh", "kept=%d" % kept)
	var corp_btn: Button = game._find_button(sv, "Založiť korporáciu")
	if corp_btn != null:
		await _press(game, corp_btn)
	_check(sm.ex().corps.size() >= 1, "bug3_holding_created", "corps=%d" % sm.ex().corps.size())

	# #7 regresia: INDEX P47 aj bez -0 %
	sm.ex().mood = -0.001
	sv.refresh()
	await _frames(game, 2)
	var idx_val: float = float(sm.index_value())
	_check(idx_val > 100.0 and idx_val < 10000.0, "bug7_index_sane", "idx=%.1f" % idx_val)
	_check(sv.head.text.find("-0 %") < 0, "bug7_no_minus_zero", sv.head.text)
	game.burza_win.visible = false

	# 7) #6 Cheat konzola: 2 po sebe idúce príkazy, Esc na 1 stlačenie, keep_editing_on_text_submit
	game._cheat_console_toggle()
	await _frames(game, 3)
	var cc = game.cheat_console
	_check(cc != null and cc.visible and cc.line.keep_editing_on_text_submit, "bug6_console_keep_editing")
	_check(cc.z_index > game.feedback_label.z_index, "bug6_console_z_above_toast", "cc=%d fb=%d" % [cc.z_index, game.feedback_label.z_index])
	cc._on_submit("fps")
	await _frames(game, 2)
	cc._on_submit("errors")
	await _frames(game, 2)
	var out_txt: String = cc.output.get_parsed_text()
	_check(out_txt.find("> fps") >= 0 and out_txt.find("FPS ") >= 0 and out_txt.find("> errors") >= 0, "bug6_console_two_commands_work", out_txt.replace("\n", " | "))
	var esc_ev := InputEventKey.new()
	esc_ev.keycode = KEY_ESCAPE
	esc_ev.pressed = true
	cc._input(esc_ev)
	await _frames(game, 2)
	_check(not cc.visible, "bug6_console_single_esc_closes")
	game._cheat_console_toggle()
	await _frames(game, 2)
	_check(cc.visible, "bug6_console_reopens_cleanly")
	cc.close()
	for _c in 10:
		game._cheat_console_toggle()
		await _frames(game, 1)
		game._cheat_console_toggle()
		await _frames(game, 1)
	var err_after_10: String = str(game._dev_error_text())
	_check(err_after_10 == "Žiadne chyby." or (err_after_10.find("focus_entered") < 0 and err_after_10.find("tree_exited") < 0), "bug6_zero_signal_errors_after_10_toggles", err_after_10)

	# 8) #8 3D mapa orezaná mimo ľavého panela + železnica viditeľná v 3D
	gs.player.cash = 50000000.0
	var ba: Dictionary = terrain.city_named("SK", "Bratislava")
	var ke: Dictionary = terrain.city_named("SK", "Košice")
	var rail_err: String = str(tr.build_line("rail", ba.pos, ke.pos if not ke.is_empty() else ba.pos + Vector2(3.0, 0.5)))
	_check(rail_err == "" and tr.lines().size() >= 1, "bug8_rail_built", rail_err)
	game._toggle_3d_prototype()
	await _frames(game, 6)
	var p3d = game._prototype_3d
	_check(p3d != null and p3d.clip_contents and p3d._labels != null and p3d._labels.clip_contents, "bug8_3d_clip_contents")
	_check(p3d != null and p3d._labels.has_method("_draw_transport") and p3d._labels._transport_count == tr.lines().size(), "bug8_3d_has_transport_renderer", "tcount=%d" % (p3d._labels._transport_count if p3d and p3d._labels else -1))
	_check(game._commands.is_visible_in_tree(), "bug8_3d_deck_visible")
	game._toggle_3d_prototype()
	await _frames(game, 3)

	# 9) #9 Ciele: prázdny krúžok ○ pred splnením, 100 % po splnení všetkých cieľov
	game.show_tab("Ciele")
	await _frames(game, 3)
	var lob1_btn: Button = game.focus_box.find_child("Focus_lob1", true, false) as Button
	_check(lob1_btn != null and lob1_btn.text.begins_with("○ "), "bug9_focus_available_circle", lob1_btn.text if lob1_btn else "null")
	_check(is_equal_approx(float(pol.focus_progress()), 0.0), "bug9_focus_zero_initially")
	var st_f: Dictionary = pol.focus_state()
	for frow in pol.FOCUS:
		if not frow.has("gender") or str(frow.gender) == str(gs.player.get("gender", "")):
			if not str(frow.id) in st_f.done:
				st_f.done.append(str(frow.id))
	st_f.current = ""
	game._focus_sig = ""
	game._refresh_label()
	await _frames(game, 3)
	_check(is_equal_approx(float(pol.focus_progress()), 1.0) and game.focus_bar.value >= 0.99, "bug9_focus_100pct_when_done", "prog=%.2f bar=%.2f" % [float(pol.focus_progress()), game.focus_bar.value])
	_check(game.focus_label.text.find("100 %") >= 0, "bug9_focus_label_100pct", game.focus_label.text)

	# 10) #10 Pauza: PAUZA na hornej lište + priame tlačidlo Hlavné menu
	gs.paused = false
	game.speed_bar.sync_clock()
	_check(game.speed_bar.clock_status.text == "BEŽÍ", "bug10_running_before_pause", game.speed_bar.clock_status.text)
	game.toggle_pause_popup()
	await _frames(game, 3)
	_check(game.pause_popup.visible and gs.paused and game.speed_bar.clock_status.text == "PAUZA", "bug10_pause_shows_pauza", game.speed_bar.clock_status.text)
	_check(game.pause_popup.find_child("PauseMainMenu", true, false) != null, "bug10_pause_has_main_menu_btn")
	game.toggle_pause_popup()
	await _frames(game, 2)
	_check(not game.pause_popup.visible and game.speed_bar.clock_status.text == "BEŽÍ", "bug10_resume_shows_bezi", game.speed_bar.clock_status.text)

	# 11) #12 Politika: líder musí vždy patriť vládnucej strane
	var sk_pol: Dictionary = pol.country("SK")
	var expected_by_party: Dictionary = {}
	for prow in sk_pol.get("parties", []):
		expected_by_party[str(prow.id)] = str(prow.leader_name)
	var winner: String = str(pol.election("SK", 0.0))
	var after_pol: Dictionary = pol.country("SK")
	var expected_leader: String = str(expected_by_party.get(winner, ""))
	_check(winner != "center" and expected_leader != "" and str(after_pol.get("leader_name", "")) == expected_leader, "bug12_election_syncs_leader", "winner=%s got=%s exp=%s" % [winner, str(after_pol.get("leader_name", "")), expected_leader])
	after_pol["party"] = "right"
	after_pol["leader_name"] = "Robert Fixo"
	var healed: Dictionary = pol.country("SK")
	_check(str(healed.get("leader_name", "")) == "Hugo Inflato", "bug12_country_heals_leader_mismatch", str(healed.get("leader_name", "")))
	var ptxt: String = str(pol.text("SK"))
	_check(ptxt.find("Konzervatívci") >= 0 and ptxt.find("Líder: Hugo Inflato") >= 0, "bug12_politics_text_consistent")

	# 12) #13 Drobné UX a lokalizácia
	# 13.1 Trh & banky bez surových anglických ID
	game._refresh_label()
	var mtxt: String = game.market_label.text
	var raw_ok: bool = mtxt.find("Pšenica") >= 0 and mtxt.find("Ropa") >= 0 and mtxt.find("wheat") < 0 and mtxt.find("crude_oil") < 0 and mtxt.find("arms") < 0 and mtxt.find("chemicals") < 0 and mtxt.find("pmc_services") < 0
	_check(raw_ok, "bug13_market_localized", mtxt.replace("\n", " | "))

	# 13.2 Esc zruší režim stavby trate
	game.map.start_line("rail")
	_check(game.map.line_mode == "rail", "bug13_line_mode_started")
	var cancelled: bool = game.handle_escape()
	await _frames(game, 2)
	_check(cancelled and game.map.line_mode == "", "bug13_line_mode_cancelled_by_esc")

	# 13.4 Postaviť v tomto meste nie je orezané, predvyberie mesto a vie postaviť priamo v meste
	game.open_city_panel("SK", "Bratislava")
	await _frames(game, 4)
	var city_btn: Button = game.city_panel.find_child("CityBuildButton", true, false) as Button
	_check(city_btn != null and city_btn.is_visible_in_tree(), "bug13_city_build_btn_visible")
	var city_rect: Rect2 = game.city_panel.get_global_rect()
	var btn_rect: Rect2 = city_btn.get_global_rect()
	_check(city_rect.grow(2.0).encloses(btn_rect), "bug13_city_build_btn_not_clipped", "panel=%s btn=%s" % [str(city_rect), str(btn_rect)])
	await _press(game, city_btn)
	await _frames(game, 2)
	_check(game.side_tabs.get_tab_title(game.side_tabs.current_tab) == "Založiť", "bug13_city_opens_zalozit")
	_check(game._place_city_btn.visible and game._place_city_btn.text.find("Bratislava") >= 0 and game.place_hint.text.find("Bratislava") >= 0, "bug13_city_preselected", game.place_hint.text)
	var firms_before_city: int = gs.player_firms().size()
	gs.player.cash = 5000000.0
	await _press(game, game._place_city_btn)
	_check(gs.player_firms().size() == firms_before_city + 1, "bug13_place_in_city_builds_firm", "before=%d after=%d msg=%s" % [firms_before_city, gs.player_firms().size(), game.feedback_label.text])

	# 13.5 Šípky < a > pri záložkách prepínajú aktívnu záložku
	var tb: TabBar = game.side_tabs.get_tab_bar()
	game.side_tabs.current_tab = 0
	await _frames(game, 3)
	if tb != null and tb.get_offset_buttons_visible():
		var inc_ev := InputEventMouseButton.new()
		inc_ev.button_index = MOUSE_BUTTON_LEFT
		inc_ev.pressed = true
		inc_ev.position = Vector2(tb.size.x - 6.0, tb.size.y * 0.5)
		game._on_side_tab_bar_input(inc_ev, tb)
		await _frames(game, 2)
		var after_inc: int = game.side_tabs.current_tab
		var dec_ev := InputEventMouseButton.new()
		dec_ev.button_index = MOUSE_BUTTON_LEFT
		dec_ev.pressed = true
		dec_ev.position = Vector2(tb.size.x - 28.0, tb.size.y * 0.5)
		game._on_side_tab_bar_input(dec_ev, tb)
		await _frames(game, 2)
		var after_dec: int = game.side_tabs.current_tab
		_check(after_inc == 1 and after_dec == 0, "bug13_tab_arrows_switch_tabs", "inc=%d dec=%d" % [after_inc, after_dec])
	else:
		_check(true, "bug13_tab_arrows_not_overflowing")

	# M0 z 3-hodinového reportu. Ceny a recept kaviarne sa v tomto kole nemenia.
	_check(game.cash_label.text.find("Pohľad Svet") >= 0 and game.cash_label.text.find("world") < 0, "m0_view_svet", game.cash_label.text.replace("\n", " | "))
	var raw_research := false
	var saw_auto := false
	for b in game.find_children("*", "Button", true, false):
		var tx := str((b as Button).text)
		if tx.find("logistics2") >= 0 or tx.find("auto1") >= 0 or tx.find("agro1") >= 0:
			raw_research = true
		if tx.find("Automatizácia") >= 0:
			saw_auto = true
	_check(not raw_research and saw_auto, "m0_research_slovak", "raw=%s auto=%s" % [str(raw_research), str(saw_auto)])
	var names := {"BR": "Brazília", "CZ": "Česko", "CN": "Čína", "FR": "Francúzsko", "HU": "Maďarsko", "NO": "Nórsko", "PL": "Poľsko", "AT": "Rakúsko", "SA": "Saudská Arábia", "GB": "Spojené kráľovstvo", "US": "Spojené štáty"}
	var name_bad := ""
	for iso in names.keys():
		if str(DataLoader.countries.get(iso, {}).get("name_sk", "")) != str(names[iso]):
			name_bad += iso + "=" + str(DataLoader.countries.get(iso, {}).get("name_sk", "")) + " "
	_check(name_bad == "", "m0_diacritics", name_bad)
	gs.selected_iso = "DE"
	if game.speed_bar:
		game.speed_bar.refresh()
		_check(game.speed_bar.country_name.text == str(gs.world.get(str(gs.player.home), {}).get("name_sk", "")), "m0_flag_stays_home", game.speed_bar.country_name.text)
		_check(game.speed_bar.selected_label.visible and game.speed_bar.selected_label.text.begins_with("Vybrané:"), "m0_selected_line", game.speed_bar.selected_label.text)
		_check(game.speed_bar.selected_label.tooltip_text == game.speed_bar.selected_label.text.trim_prefix("Vybrané: ").strip_edges() or game.speed_bar.selected_label.tooltip_text.length() > 0, "m0_selected_tooltip", game.speed_bar.selected_label.tooltip_text)
	var ba_name := str(DataLoader.countries.get("BA", {}).get("name_sk", ""))
	if ba_name != "" and game.speed_bar:
		gs.selected_iso = "BA"
		game.speed_bar.refresh()
		_check(game.speed_bar.selected_label.tooltip_text == ba_name and game.speed_bar.country_name.tooltip_text.find("...") < 0, "m0_long_name_tooltip", game.speed_bar.selected_label.tooltip_text)
	if game.map:
		var icon = game.map.type_icon("cafe")
		_check(icon != null and ResourceLoader.exists("res://assets/icons/cafe.png"), "m0_cafe_icon_resource", str(icon))
	game._hover_debug = true
	gs.config.dev = false
	game._on_f10()
	_check(not game._hover_debug, "m0_f10_hidden_without_dev")
	var cafe: Dictionary = gs.player_firms()[0] if gs.player_firms().size() > 0 else {}
	if not cafe.is_empty():
		cafe.history = []
		for i in 10:
			cafe.history.append({"profit": -40.0, "rev": 10.0, "day": i})
		cafe.cash = 2400.0
		cafe.erase("warn60")
		cafe.erase("warn14")
		ind.warn_closing_firms()
		var joined := ""
		for row in gs.news:
			joined += str(row.get("text", "")) + "\n"
		_check(joined.find(str(cafe.get("name", ""))) >= 0 and joined.find("60") >= 0 and joined.find("mesiac") >= 0, "m0_cafe_warn_60", joined.substr(0, 240))
		cafe.cash = 400.0
		ind.warn_closing_firms()
		joined = ""
		for row in gs.news:
			joined += str(row.get("text", "")) + "\n"
		_check(joined.find("10") >= 0 or joined.find("14") >= 0, "m0_cafe_warn_14", joined.substr(0, 240))
		game.open_firm_detail(str(cafe.id))
		await _frames(game, 2)
		_check(game._detail_info.text.find("Strata za mesiac") >= 0, "m0_cafe_card_shows_loss", game._detail_info.text.substr(0, 180))
		game.close_firm_detail()
	for pack in [["hard", "RU"], ["medium", "AF"], ["medium", "HT"], ["realistic", "SK"], ["easy", "SK"]]:
		game._on_start({"country": pack[1], "year": 2024, "seed": 47, "starter": true, "tutorial": false, "mode": pack[0], "nick": "Hráč", "gender": "muž", "dev": false, "zombie_mode": false})
		await _frames(game, 2)
		var debt := float(gs.debt())
		var firms_n: int = int(gs.player_firms().size())
		var news0 := ""
		for row in gs.news:
			news0 += str(row.get("text", "")) + "\n"
		_check(firms_n == 1 and debt > 1000.0 and news0.find("sadzba") >= 0 and news0.find("splátka") >= 0, "m0_starter_%s_%s" % [pack[0], pack[1]], "firms=%d debt=%.0f cash=%.0f news=%s" % [firms_n, debt, float(gs.player.cash), news0.substr(0, 220)])
	game._on_start({"country": "DE", "year": 2024, "seed": 47, "starter": true, "tutorial": false, "mode": "medium", "dev": false, "zombie_mode": true})
	await _frames(game, 2)
	var regs: Dictionary = ZombieSystem.z().get("regions", {})
	regs["DE|Berlin"] = {"iso": "DE", "name": "Berlin", "infection": 42.0, "zombies": 8, "status": "sirenie"}
	ZombieSystem.z()["regions"] = regs
	var frank := ZombieSystem.tip("DE", "Frankfurt")
	_check(frank.find("čistý") < 0 and frank.find("42") >= 0, "m0_infection_tip_matches_country", frank)
	game.open_city_panel("DE", "Frankfurt")
	await _frames(game, 2)
	var zbtn: Button = game.city_panel.find_child("ZombieCity", true, false) if game.city_panel else null
	_check(zbtn != null and zbtn.text.find("Evaku") >= 0, "m0_city_evac_button", zbtn.text if zbtn else "null")
	game._on_start({"country": "SK", "year": 2024, "seed": 47, "starter": true, "tutorial": false, "mode": "medium", "dev": false, "zombie_mode": false})
	await _frames(game, 2)
	var zlayer = game.find_child("ZombieLayerButton", true, false)
	var zopen = game.find_child("ZombieOpenButton", true, false)
	_check((zlayer == null or not zlayer.visible) and (zopen == null or not zopen.visible), "m0_zombie_hidden_without_dlc", "layer=%s open=%s" % [str(zlayer), str(zopen)])
	var inf = game.find_child("InfluenceView", true, false)
	if inf and inf.get("list"):
		_check(inf.list.get_v_scroll_bar().value == 0, "m0_influence_scrolled_top", str(inf.list.get_v_scroll_bar().value))
		_check(str(inf.sel_iso) == str(gs.player.home), "m0_influence_home", str(inf.sel_iso))
	if game.build_menu and game.build_menu.search_box:
		_check(game.build_menu.search_box.text == "", "m0_build_filter_clear", game.build_menu.search_box.text)
	_check(game.side_tabs.get_tab_title(game.side_tabs.current_tab) == "Firma", "m0_tab_firma", game.side_tabs.get_tab_title(game.side_tabs.current_tab))
	if game.pause_popup == null:
		game.toggle_pause_popup()
	else:
		game.pause_popup.open()
	await _frames(game, 2)
	var settings_b: Button = game.pause_popup.find_child("PauseSettings", true, false)
	if settings_b:
		await _press(game, settings_b)
	var gq = game.pause_popup.find_child("GfxQuality", true, false)
	var gq_ok := gq is OptionButton and (gq as OptionButton).item_count == 3 and str((gq as OptionButton).get_item_text(0)) == "Grafika: automaticky"
	_check(gq_ok, "m0_pause_grafika", str(gq))
	var back_b: Button = null
	for b2 in game.pause_popup.find_children("*", "Button", true, false):
		if str((b2 as Button).text) == "Späť":
			back_b = b2
			break
	if back_b:
		await _press(game, back_b)
	game.pause_popup.close()
	for _i in 4:
		game._cheat_console_toggle()
		await _frames(game, 1)
		game._cheat_console_toggle()
		await _frames(game, 1)
	var err_m0 := str(game._dev_error_text())
	_check(err_m0.find("focus_entered") < 0 and err_m0.find("tree_exited") < 0 and err_m0.find("freed") < 0, "m0_errors_quiet", err_m0.replace("\n", " | "))

	var cat_errs: PackedStringArray = DataLoader.history_catalog_errors()
	_check(cat_errs.is_empty(), "sk_history_catalog", " ".join(cat_errs))
	_check(not DataLoader.focus_trees.has("SK") and not DataLoader.focus_by_id.has("sk_01"), "sk_not_in_catalog")
	var sk_doc: Dictionary = DataLoader.national_focus.get("SK", {})
	var sk_nodes: Array = sk_doc.get("nodes", []) if typeof(sk_doc.get("nodes", [])) == TYPE_ARRAY else []
	_check(sk_nodes.size() == 50 and str(sk_doc.get("country_iso", "")) == "SK", "sk_tree_loaded", str(sk_nodes.size()))
	_check(not PoliticsSystem.has_national_tree("DE") and not PoliticsSystem.has_national_tree("CZ"), "sk_only_slovakia")
	_check(PoliticsSystem.national_blurb("DE") == PoliticsSystem.NO_NATIONAL, "sk_sentence_de", PoliticsSystem.national_blurb("DE"))
	_check(PoliticsSystem.national_blurb("CZ") == PoliticsSystem.NO_NATIONAL, "sk_sentence_cz", PoliticsSystem.national_blurb("CZ"))
	var sec = PoliticsSystem.national_def("SK", "sk_sec_1")
	_check(not sec.is_empty() and typeof(sec.get("req", null)) == TYPE_ARRAY and sec.get("req", ["x"]).size() == 0, "sk_secret_req_empty", str(sec.get("req", "missing")))
	_check(PoliticsSystem.focus_available("ind1"), "sk_corporate_ind1_before")
	var tax_before: float = LawSystem.corporate_tax("SK")
	var wage_before: float = LawSystem.wage_mult("SK")
	game.show_tab("Politika")
	game._national_sig = ""
	game._refresh_national()
	await _frames(game, 2)
	var nbtn: Button = game.national_box.find_child("National_sk_01", true, false) as Button
	_check(nbtn != null and not nbtn.disabled and nbtn.text.find("Audit") >= 0, "sk_ui_sk01", nbtn.text if nbtn else "null")
	var dlg = game.find_child("NationalConfirm", true, false)
	_check(dlg != null, "sk_confirm_dialog", str(dlg))
	if nbtn != null:
		await _press(game, nbtn)
	_check(str(PoliticsSystem.national_state().get("current", "")) == "sk_01", "sk_started_sk01", str(PoliticsSystem.national_state().get("current", "")))
	_check(not PoliticsSystem.national_available("SK", "sk_auto_1"), "sk_auto_locked")
	var home_err := PoliticsSystem.start_national("DE", "sk_01")
	_check(home_err != "", "sk_refuses_other_home", home_err)
	var guard := 0
	while str(PoliticsSystem.national_state().get("current", "")) != "" and guard < 400:
		PoliticsSystem.daily()
		guard += 1
	_check(PoliticsSystem.national_done("sk_01") and guard < 400, "sk_done_sk_01", "guard=%d" % guard)
	for step_id in ["sk_02", "sk_03", "sk_04", "sk_auto_1", "sk_auto_2"]:
		var start_err := PoliticsSystem.start_national("SK", step_id)
		_check(start_err == "", "sk_start_" + step_id, start_err)
		guard = 0
		while str(PoliticsSystem.national_state().get("current", "")) != "" and guard < 400:
			PoliticsSystem.daily()
			guard += 1
		_check(PoliticsSystem.national_done(step_id) and guard < 400, "sk_done_" + step_id, "guard=%d err=%s" % [guard, start_err])
	_check(not PoliticsSystem.national_available("SK", "sk_tig_1"), "sk_tig_closed")
	_check(PoliticsSystem.national_available("SK", "sk_sec_1"), "sk_secret_still_open")
	_check(PoliticsSystem.focus_available("ind1"), "sk_corporate_ind1_after")
	var corp_done: Array = GameState.ext.get("focus", {}).get("done", []) if typeof(GameState.ext.get("focus", {})) == TYPE_DICTIONARY else []
	_check(not ("sk_01" in corp_done) and not ("sk_auto_1" in corp_done), "sk_not_in_corporate_done", str(corp_done))
	var tax_after: float = LawSystem.corporate_tax("SK")
	var wage_after: float = LawSystem.wage_mult("SK")
	_check(abs(tax_after - 0.13) < 0.0001 and abs(tax_before - 0.13) > 0.0001, "sk_tax_013", "before=%.4f after=%.4f" % [tax_before, tax_after])
	_check(abs(wage_after - 0.86) < 0.0001 and abs(wage_before - 0.86) > 0.0001, "sk_wage_086", "before=%.4f after=%.4f" % [wage_before, wage_after])
	var trade_v = GameState.ext.get("trade", {})
	var row: Dictionary = {}
	if typeof(trade_v) == TYPE_DICTIONARY and typeof(trade_v.get("SK", null)) == TYPE_DICTIONARY:
		row = trade_v["SK"]
	_check(str(row.get("pending_regime", "")) == "trade_bloc" and int(row.get("apply_day", -1)) == int(GameState.day_index) + 7, "sk_regime_pending", "regime=%s pending=%s apply=%s day=%s" % [str(row.get("regime", "")), str(row.get("pending_regime", "")), str(row.get("apply_day", "")), str(GameState.day_index)])
	var saw_recipe := false
	var logged = PoliticsSystem.national_state().get("logged", [])
	if typeof(logged) == TYPE_ARRAY:
		for entry in logged:
			if typeof(entry) == TYPE_DICTIONARY and typeof(entry.get("effects", null)) == TYPE_DICTIONARY and entry["effects"].has("recipe_cost_mult"):
				saw_recipe = true
	_check(saw_recipe and not DataLoader.recipes.get("cafe", {}).has("recipe_cost_mult"), "sk_recipe_stored_not_applied")
	PoliticsSystem._apply_national_effects("SK", PoliticsSystem.national_def("SK", "sk_war_4").get("effects", {}))
	var hoard = GameState.ext.get("trade", {}).get("SK", {}).get("hoard", {})
	_check(typeof(hoard) == TYPE_DICTIONARY and abs(float(hoard.get("wheat", 0.0)) - 0.45) < 0.001, "sk_hoard_wheat", str(hoard))
	PoliticsSystem._apply_national_effects("SK", PoliticsSystem.national_def("SK", "sk_aut_3").get("effects", {}))
	var bans = GameState.ext.get("trade", {}).get("SK", {}).get("export_bans", {})
	_check(typeof(bans) == TYPE_DICTIONARY and bool(bans.get("wheat", false)) and bool(bans.get("steel", false)), "sk_export_bans", str(bans))
	var blob := ""
	for news_row in gs.news:
		if typeof(news_row) == TYPE_DICTIONARY:
			blob += str(news_row.get("text", "")) + "\n"
	_check(blob.find("predmestím Viedne") >= 0, "sk_flavor_news")
	_check(blob.find("List z regiónov") >= 0, "sk_event_news")
	game._national_sig = ""
	game._refresh_national()
	await _frames(game, 2)
	var done_btn: Button = game.national_box.find_child("National_sk_01", true, false) as Button
	_check(done_btn != null and done_btn.text.begins_with("✔"), "sk_ui_done_mark", done_btn.text if done_btn else "null")
	var err_sk := str(game._dev_error_text())
	_check(err_sk.find("focus_entered") < 0 and err_sk.find("tree_exited") < 0 and err_sk.find("freed") < 0, "sk_errors_quiet", err_sk.replace("\n", " | "))

	print("PLAYTEST_REGRESSIONS_DONE failures=%d" % failures)
	game.get_tree().quit(1 if failures > 0 else 0)
