extends Control

signal tray_opened(rect: Rect2)
# All entries are the original game buttons, including their signals and toggle states.
const Metal = preload("res://scripts/ui/instrument.gd")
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
	var housing := Metal.surface()
	housing.content_margin_top=2
	housing.content_margin_bottom=3
	base.add_theme_stylebox_override("panel",housing)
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
	Metal.key(b)
	var cap := AtlasTexture.new()
	cap.atlas = preload("res://assets/ui/dunaj/keys.png")
	cap.region = Rect2(entries.size()*320,0,320,240)
	cap.filter_clip = true
	b.icon = cap
	b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	b.expand_icon = true
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.add_theme_constant_override("v_separation",1)
	b.add_theme_font_size_override("font_size",11)
	for key in ["normal","hover","pressed","hover_pressed","focus"]:
		var style := StyleBoxFlat.new()
		style.set_content_margin_all(1)
		style.content_margin_bottom = 3
		style.bg_color = Color("101115") if key=="normal" else Color("624322")
		style.border_width_bottom = 3
		style.border_color = Color("0d0e10") if key=="normal" else Color("ffbf55")
		b.add_theme_stylebox_override(key,style)
		b.add_theme_color_override("icon_"+key+"_color",Color.WHITE if key=="normal" else Color(1.35,1.22,1.04))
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
	tray.add_theme_stylebox_override("panel",Metal.surface())
	add_child(tray)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation",2)
	tray.add_child(list)
	for b in buttons:
		b.reparent(list,false)
		Metal.key(b)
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
		tray_opened.emit(groups[index].get_global_rect())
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
	var small := size.x < 970
	for b in entries:
		if not b.has_meta("caption"): b.set_meta("caption",b.text)
		b.text = "" if small else str(b.get_meta("caption"))
		b.custom_minimum_size = Vector2(49 if small else 68,38 if small else 55)
		b.add_theme_constant_override("icon_max_width",47 if small else 50)
	base.size = base.get_combined_minimum_size()
	base.position = Vector2(111 if size.x>=820 else 0,38) if small else Vector2(116,38)
	if active >= 0:
		var g := groups[active]
		g.size = g.get_combined_minimum_size()
		var x := tabs[active].global_position.x-global_position.x
		g.position = Vector2(clampf(x-6,0,maxf(0,size.x-g.size.x)),base.position.y+base.size.y)
