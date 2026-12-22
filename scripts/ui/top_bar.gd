extends VBoxContainer

const Metal = preload("res://scripts/ui/instrument.gd")
signal pause_pressed
signal speed_pressed(index: int)
signal day_pressed
signal resources_pressed
const Chrome = preload("res://scripts/ui/strategic_skin.gd")
const Data = preload("res://scripts/ui/strategic_hud_data.gd")
const METRICS := [["cash","Peniaze","money",true],["debt","Dlh","debt",true],["worth","Majetok","money",true],["employees","Ľudia","employees",false],["influence","Vplyv","influence",false],["popularity","Popularita","popularity",false],["security","Bezpečnosť","res://assets/icons/pmc_unit.png",false],["firms","Firmy","res://assets/icons/hq.png",false],["states","Štáty","states",false]]
var standard := TextureRect.new()
var displayed_iso := ""
var date_label: Label
var cash_label: Label
var debt_label: Label
var credit_label: Label
var speed_buttons: Dictionary = {}
var pause_button: Button
var resources_button: Button
var cards: Dictionary = {}
var trends = Data.new()
var first: BoxContainer
var finance: HBoxContainer
var country_name := Label.new()
var selected_label := Label.new()
var region := PanelContainer.new()
var more := PanelContainer.new()
var ledger := Button.new()
var status := HFlowContainer.new()
var clock_shell := PanelContainer.new()
var economy := PanelContainer.new()
var energy_slot := HBoxContainer.new()
var clock_box: VBoxContainer
var clock_status: Label

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	first = BoxContainer.new()
	first.mouse_filter = Control.MOUSE_FILTER_IGNORE
	first.add_theme_constant_override("separation",0)
	add_child(first)
	for p in [economy,region,clock_shell,more]:
		p.add_theme_stylebox_override("panel",Metal.surface())
		p.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	first.add_child(economy)
	finance = HBoxContainer.new()
	economy.add_child(finance)
	finance.add_theme_constant_override("separation",2)
	for spec in METRICS.slice(0,3): _metric(finance,spec,100)
	ledger.name = "Overview"
	ledger.text = "Prehľad"
	ledger.toggle_mode = true
	ledger.tooltip_text = "Ľudia, vplyv, popularita, bezpečnosť, firmy a štáty"
	Chrome.button(ledger)
	Metal.key(ledger)
	finance.add_child(ledger)
	var left_space := first.add_spacer(false)
	left_space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	first.add_child(region)
	first.move_child(region,0)
	var place := HBoxContainer.new()
	var banner := VBoxContainer.new()
	banner.add_theme_constant_override("separation",0)
	place.add_child(banner)
	place.add_theme_constant_override("separation",10)
	region.add_child(place)
	standard.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	standard.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	standard.custom_minimum_size = Vector2(100,67)
	standard.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	banner.add_child(standard)
	country_name.add_theme_font_override("font",preload("res://scripts/ui/atlas_style.gd").country_font())
	country_name.add_theme_font_size_override("font_size",12)
	country_name.add_theme_color_override("font_color",Color("ffebbf"))
	country_name.custom_minimum_size.x = 102
	country_name.clip_text = true
	country_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	country_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.add_child(country_name)
	selected_label.name = "SelectedCountry"
	selected_label.visible = false
	selected_label.add_theme_font_size_override("font_size", 10)
	selected_label.add_theme_color_override("font_color", Color("d7c7a4"))
	selected_label.custom_minimum_size.x = 102
	selected_label.clip_text = true
	selected_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	selected_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.add_child(selected_label)
	finance.add_child(energy_slot)
	var right_space := first.add_spacer(false)
	right_space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	first.add_child(clock_shell)
	add_child(more)
	more.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	more.add_child(status)
	status.custom_minimum_size.x = 330
	status.add_theme_constant_override("h_separation",3)
	for spec in METRICS.slice(3): _metric(status,spec,76)
	more.hide()
	ledger.toggled.connect(func(on): more.visible = on)
	cash_label = cards.cash.value
	debt_label = cards.debt.value
	clock_box = VBoxContainer.new()
	clock_box.size_flags_horizontal = Control.SIZE_SHRINK_END
	clock_shell.add_child(clock_box)
	var date_row := HBoxContainer.new()
	date_row.alignment = BoxContainer.ALIGNMENT_END
	date_row.add_theme_constant_override("separation",10)
	clock_box.add_child(date_row)
	clock_box.add_theme_constant_override("separation",1)
	date_row.add_child(Chrome.badge(Chrome.mark("clock"),Color("283435"),22))
	date_label = Label.new()
	date_label.text = "01.01.2024"
	date_label.add_theme_font_size_override("font_size",15)
	date_row.add_child(date_label)
	clock_status = Label.new()
	clock_status.add_theme_font_size_override("font_size",11)
	clock_status.add_theme_color_override("font_color",Chrome.GOLD)
	date_row.add_child(clock_status)
	var controls := HBoxContainer.new()
	controls.add_theme_constant_override("separation",3)
	controls.alignment = BoxContainer.ALIGNMENT_END
	clock_box.add_child(controls)
	pause_button = _clock_button(controls,"pause","Pauza / pokračovať · Medzerník")
	pause_button.toggle_mode = true
	pause_button.pressed.connect(func(): pause_pressed.emit(); sync_clock())
	var group := ButtonGroup.new()
	for i in [1,2,3]:
		var title: String = ["1x","4x","10x"][i-1]
		var b := _clock_button(controls,"speed_"+title,"Rýchlosť %s · %s herných dní/s" % [title,["1,2","6","24"][i-1]])
		b.toggle_mode = true
		b.button_group = group
		b.pressed.connect(func(): speed_pressed.emit(i); sync_clock())
		speed_buttons[i] = b
	var day_button := preload("res://scripts/ui/hud_button.gd").new()
	day_button.text = "+1 deň"
	day_button.tooltip_text = "Uzavrieť jeden herný deň"
	Chrome.button(day_button)
	Metal.key(day_button)
	day_button.pressed.connect(func(): day_pressed.emit(); sync_clock())
	controls.add_child(day_button)
	for control in controls.get_children(): Metal.key(control)
	resources_button = preload("res://scripts/ui/hud_button.gd").new()
	resources_button.text = ""
	resources_button.icon = Metal.glyph("energy")
	resources_button.expand_icon = true
	resources_button.add_theme_constant_override("icon_max_width",17)
	resources_button.custom_minimum_size = Vector2(30,24)
	resources_button.toggle_mode = true
	resources_button.tooltip_text = "Suroviny a energia · Výroba, spotreba, sklady a elektrická bilancia tvojich firiem"
	Chrome.button(resources_button)
	Metal.key(resources_button)
	resources_button.pressed.connect(func(): resources_pressed.emit())
	energy_slot.add_child(resources_button)
	credit_label = Label.new() # Kept for existing integrations; title is in the window caption.
	credit_label.visible = false
	add_child(credit_label)
	resized.connect(_layout)
	GameState.day_passed.connect(_on_day)
	_layout()

func _clock_button(parent: Container, icon_id: String, tip: String) -> Button:
	var b := preload("res://scripts/ui/hud_button.gd").new()
	if icon_id=="pause":
		b.icon = Chrome.mark("pause")
		b.add_theme_color_override("icon_pressed_color",Color.WHITE)
		b.add_theme_color_override("icon_hover_pressed_color",Color.WHITE)
	else:
		b.text = icon_id.trim_prefix("speed_").replace("x","×")
	b.expand_icon = true
	b.add_theme_constant_override("icon_max_width",24)
	b.custom_minimum_size = Vector2(39,29)
	b.tooltip_text = tip
	Chrome.button(b)
	Chrome.quiet(b)
	parent.add_child(b)
	return b

func _metric(parent: Container, spec: Array, width: int) -> void:
	var panel := preload("res://scripts/ui/hud_metric.gd").new()
	panel.name = "Metric_"+spec[0]
	var well := StyleBoxFlat.new()
	well.bg_color = Color("15161a")
	well.border_width_right = 1
	well.border_color = Color("605746")
	well.content_margin_left = 3
	well.content_margin_right = 3
	panel.add_theme_stylebox_override("panel",well)
	panel.custom_minimum_size = Vector2(width,24)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(panel)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation",3)
	panel.add_child(row)
	var texture: Texture2D = Chrome.art("coin") if spec[0]=="cash" else Chrome.icon("../metal/m_"+str(spec[0]))
	var stamp := TextureRect.new()
	stamp.texture = texture
	stamp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stamp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	stamp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	stamp.custom_minimum_size = Vector2(19,19)
	stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(stamp)
	var texts := VBoxContainer.new()
	texts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.add_theme_constant_override("separation",0)
	row.add_child(texts)
	var title := Label.new()
	title.text = str(spec[1]).to_upper()
	title.add_theme_font_size_override("font_size",10)
	title.add_theme_color_override("font_color",Chrome.MUTED)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.add_child(title)
	title.visible = false
	var value := Label.new()
	value.text = "—"
	value.add_theme_font_size_override("font_size",14 if parent == finance else 12)
	value.clip_text = parent == status
	if parent == status: value.custom_minimum_size.x = 39
	value.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.add_child(value)
	var arrow := TextureRect.new()
	arrow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	arrow.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	arrow.custom_minimum_size = Vector2(9,9)
	arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	value.add_child(arrow)
	arrow.position = Vector2(-12,10)
	cards[spec[0]] = {"panel":panel,"value":value,"arrow":arrow,"money":spec[3],"title":spec[1]}

func _layout() -> void:
	if first == null: return
	country_name.visible = size.x>=970
	region.tooltip_text = country_name.text
	standard.visible = size.x>=820
	first.vertical = size.x<730
	for key in ["cash","debt","worth"]:
		cards[key].panel.get_child(0).get_child(0).visible = size.x>=900
	region.visible = true
	var wide := size.x >= 1240
	ledger.visible = not wide
	if wide and more.get_parent() != first:
		preload("res://scripts/ui/node_drop.gd").reparent(more, first)
		first.move_child(more,2)
	elif not wide and more.get_parent() == first:
		preload("res://scripts/ui/node_drop.gd").reparent(more, self)
	more.visible = wide or ledger.button_pressed
	status.custom_minimum_size.x = 476 if wide else minf(330,maxf(120,size.x-28))
	clock_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL if first.vertical else Control.SIZE_SHRINK_END

func _on_day(_day: int) -> void:
	# Keep exact daily samples; render the text at the host's throttled UI refresh.
	if GameState.running: trends.sample(Data.values(),GameState.day_index,GameState.state_revision)

func refresh() -> void:
	if not GameState.running: return
	var home := str(GameState.player.get("home","SK"))
	var sel := str(GameState.selected_iso)
	if sel.is_empty(): sel = home
	if displayed_iso != home:
		displayed_iso = home
		var path := "res://assets/ui/metal/" + home + ".png"
		standard.texture = load(path) if ResourceLoader.exists(path) else null
		var home_name := str(GameState.world.get(home,{}).get("name_sk",home))
		standard.tooltip_text = home_name
		country_name.text = home_name
		country_name.tooltip_text = home_name
		region.tooltip_text = home_name
	var sel_name := str(GameState.world.get(sel,{}).get("name_sk",sel))
	if sel != home:
		selected_label.text = "Vybrané: " + sel_name
		selected_label.tooltip_text = sel_name
		selected_label.visible = true
	else:
		selected_label.visible = false
		selected_label.text = ""
	trends.sample(Data.values(),GameState.day_index,GameState.state_revision)
	for key in cards:
		var card: Dictionary = cards[key]
		var value := float(trends.current.get(key,0))
		var overview: bool = card.panel.get_parent() == status
		if overview:
			card.value.clip_text = false
			card.value.text = EconMath.eur(value) if card.money else str(int(round(value)))
		else:
			card.value.text = Data.compact(value,card.money)
		var change := float(trends.delta.get(key,0))
		var col := Chrome.TEXT
		if trends.delta.has(key) and not is_zero_approx(change):
			col = Chrome.UP if (change>0) != (key=="debt") else Chrome.DOWN
		card.arrow.texture = Chrome.mark("up" if change>0 else ("down" if change<0 else "steady")) if trends.delta.has(key) else null
		card.arrow.modulate = col if not is_zero_approx(change) else Color(Chrome.MUTED,.48)
		card.value.add_theme_color_override("font_color",Chrome.DOWN if key=="cash" and value<0 else col)
		card.panel.tooltip_text = card.title+"\n"+Data.sources(key)+"\n\n"+trends.trend_text(key,card.money)
	sync_clock()

func sync_clock() -> void:
	date_label.text = EconMath.date_sk(int(GameState.date.y),int(GameState.date.m),int(GameState.date.d))
	date_label.tooltip_text = "Herný dátum · čas plynie iba pri spustenej simulácii"
	clock_status.text = "PAUZA" if GameState.paused else "BEŽÍ"
	pause_button.set_pressed_no_signal(GameState.paused)
	mark_speed(GameState.speed_index)

func mark_speed(index: int) -> void:
	for key in speed_buttons: speed_buttons[key].set_pressed_no_signal(int(key)==index and not GameState.paused)

func set_cash(_amount: float) -> void:
	refresh()

func set_debt(_text: String) -> void:
	pass # Updated together with all other metrics, from the numeric source.

func _input(event: InputEvent) -> void:
	if not more.visible or not ledger.visible: return
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		ledger.button_pressed = false
		get_viewport().set_input_as_handled()
	if event is InputEventMouseButton and event.pressed and not more.get_global_rect().has_point(event.position) and not ledger.get_global_rect().has_point(event.position):
		ledger.button_pressed = false

var spine := Metal.surface()
func _draw() -> void:
	draw_style_box(spine,Rect2(0,0,size.x,39))
