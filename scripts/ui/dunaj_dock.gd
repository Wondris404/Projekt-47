extends Control
# All entries are the original game buttons, including their signals and toggle states.
const DeckSkin = preload("res://scripts/ui/strategic_skin.gd")
var dock := HBoxContainer.new()
var groups: Array[Control] = []
var tabs: Array[Button] = []
var entries: Array[Button] = []
var active := -1
var panel_button: Button
var rail: Button
var pipe: Button

func install(panel: Button, exchange: Button, portfolio: Button, news: Button, shipping: Button, builds: Array, layers: Array) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel_button = panel
	rail = builds[0]
	pipe = builds[1]
	var base := PanelContainer.new()
	base.name = "CommandDeck"
	base.add_theme_stylebox_override("panel",DeckSkin.metal("shell"))
	add_child(base)
	base.add_child(dock)
	dock.add_theme_constant_override("separation",1)
	_entry(panel,"industry","Podniky")
	_entry(exchange,"exchange","Burza")
	_entry(portfolio,"book","Portfólio")
	_group("build","Výstavba",builds)
	_entry(shipping,"fleet","Lode")
	_entry(news,"gazette","Noviny")
	_group("map","Mapa",layers)
	resized.connect(_fit)
	_fit.call_deferred()

func _entry(b: Button, art: String, caption: String) -> void:
	if b.get_parent(): b.get_parent().remove_child(b)
	DeckSkin.button(b)
	if art != "build": DeckSkin.quiet(b)
	b.icon = DeckSkin.art(art)
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.add_theme_constant_override("icon_max_width",42)
	b.add_theme_constant_override("v_separation",0)
	b.text = caption
	if b.tooltip_text.is_empty(): b.tooltip_text = caption
	b.custom_minimum_size = Vector2(98,72)
	dock.add_child(b)
	entries.append(b)
	if not b.toggle_mode: b.pressed.connect(_dismiss)

func _group(art: String, caption: String, buttons: Array) -> void:
	var tab := Button.new()
	tab.name = "Dock_"+art
	tab.toggle_mode = true
	tabs.append(tab)
	_entry(tab,art,caption)
	var tray := PanelContainer.new()
	var index := groups.size()
	groups.append(tray)
	tray.add_theme_stylebox_override("panel",DeckSkin.metal("shell"))
	add_child(tray)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation",2)
	tray.add_child(list)
	for b in buttons:
		b.reparent(list,false)
		DeckSkin.quiet(b)
		b.custom_minimum_size = Vector2(200,36)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if b.text.is_empty() and b.name != "MapStyleToggle": b.text = "Priblížiť / oddialiť"
		b.pressed.connect(_dismiss)
	tab.pressed.connect(_toggle.bind(index))
	tray.hide()

func _toggle(index: int) -> void:
	var open := active != index
	_dismiss()
	if open:
		active = index
		tabs[index].set_pressed_no_signal(true)
		groups[index].show()
		_fit()
		groups[index].get_child(0).get_child(0).grab_focus()

func _dismiss() -> void:
	for t in tabs: t.set_pressed_no_signal(false)
	for g in groups: g.hide()
	active = -1

func _input(event: InputEvent) -> void:
	if active < 0 or not is_visible_in_tree(): return
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		tabs[active].grab_focus()
		_dismiss()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed:
		if not groups[active].get_global_rect().has_point(event.position) and not dock.get_global_rect().has_point(event.position):
			_dismiss()

func _fit() -> void:
	var base := get_node("CommandDeck") as PanelContainer
	var small := size.x < 768
	for b in entries:
		if small and b.text != "":
			b.set_meta("caption",b.text)
			b.text = ""
		if not small and b.text == "": b.text = str(b.get_meta("caption",""))
		b.custom_minimum_size = Vector2(clampf((size.x-26)/7,31,60) if small else 98,48 if small else 72)
		b.add_theme_constant_override("icon_max_width",28 if small else 42)
	base.size = base.get_combined_minimum_size()
	base.position = Vector2(round((size.x-base.size.x)/2),size.y-base.size.y-12)
	if active >= 0:
		var g := groups[active]
		g.size = g.get_combined_minimum_size()
		g.position = Vector2(clampf(base.position.x + (entries.find(tabs[active])+.5)*base.size.x/7-g.size.x/2,0,maxf(0,size.x-g.size.x)),base.position.y-g.size.y-6)
