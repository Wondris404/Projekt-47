extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("run")

func frames(n := 4) -> void:
	for i in n: await process_frame

func click(button: Control) -> void:
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = button.get_global_rect().get_center()
		event.global_position = event.position
		root.push_input(event, true)
		await frames(2)

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)
	print(label, " ", ok)

func run() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await frames(6)
	game._end_splash()
	game._on_menu_dev()
	root.get_node("GameState").paused = true
	game.win_mgr.persist = false
	if game.side_panel.visible: game.toggle_side_panel()
	await frames(8)
	var deck = game._commands
	var layers = deck.tabs[1]
	var zoom = game.find_child("MapZoomButton", true, false)
	await click(layers)
	await click(game._view_button)
	await frames(6)
	var view = game._prototype_3d
	check(view != null and deck.is_visible_in_tree() and not game.map.visible, "3D deck")
	if view == null:
		quit(1)
		return
	var before = view._camera.size
	await click(layers)
	await click(zoom)
	check(view._camera.size != before and not game.map.visible, "3D zoom")
	await click(deck.entries[1])
	await frames()
	check(game.burza_win.visible, "exchange")
	var market = root.get_node("StockMarket")
	var exchange = market.ex()
	check(is_equal_approx(market.index_value(), 1000.0), "initial index")
	var original = exchange.base
	exchange.index = [original, original * 1.1]
	exchange.base = 1000.0
	check(is_equal_approx(market.index_value(), 1000.0) and is_equal_approx(exchange.index[1], 1100.0), "legacy index")
	check(is_equal_approx(market.index_value(), 1000.0) and is_equal_approx(exchange.index[0], 1000.0), "stable base")
	print(game.burza_win.find_child("StockView", true, false).head.text)
	await click(deck.entries[2])
	check(game.empire_win.visible and not game.burza_win.visible, "portfolio")
	await click(layers)
	check(deck.groups[1].is_visible_in_tree(), "map menu")
	await click(game._view_button)
	await frames()
	check(game._prototype_3d == null and game.map.visible and deck.is_visible_in_tree(), "return")
	print("SVET FAIL ", failures)
	quit(1 if failures else 0)
