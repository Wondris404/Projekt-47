extends RefCounted

func run(host: Node) -> void:
	host._on_menu_dev()
	GameState.paused = true
	if host.side_panel.visible: host.toggle_side_panel()
	var deck = host.map.get_node("Dunaj")
	var errors: Array[String] = []
	for width in [1280,1000,960]:
		host.get_window().size = Vector2i(width,720)
		host.get_window().content_scale_factor = 1.5 if width==960 else 1.0
		for i in 8: await host.get_tree().process_frame
		var view: Rect2 = host.get_viewport_rect()
		if deck.entries.size()!=7: errors.append("missing controls")
		for b in deck.entries:
			if not b.is_visible_in_tree() or not view.encloses(b.get_global_rect()): errors.append(str(width)+b.name)
		for index in [0,1]:
			var tab = deck.tabs[index]
			for down in [true,false]:
				var e := InputEventMouseButton.new()
				e.position = tab.get_global_rect().get_center()
				e.global_position = e.position
				e.button_index = MOUSE_BUTTON_LEFT
				e.pressed = down
				host.get_viewport().push_input(e,true)
				for i in 3: await host.get_tree().process_frame
			var tray = deck.groups[index]
			if not tray.is_visible_in_tree() or not view.encloses(tray.get_global_rect()) or deck.groups[1-index].visible:
				errors.append(str(width)+tab.name+str(tray.get_global_rect()))
		deck._dismiss()
		print("P47_DOCK ",width," ",errors)
	print("P47_TOOLBAR_OK" if errors.is_empty() else "P47_TOOLBAR_FAIL")
	host.get_tree().quit(0 if errors.is_empty() else 1)
