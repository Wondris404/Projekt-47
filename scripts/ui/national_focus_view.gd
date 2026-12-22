extends Control
# Narodny pribeh krajiny (Evin strom). Firemne ciele ostavaju vo focus_tree_view.
signal national_pressed(fid: String)
const NW = 150.0
const NH = 52.0
const GX = 170.0
const GY = 86.0
const BRANCH_SK = {
	"trunk": "Kmeň",
	"detroit": "Detroit Európy",
	"tiger": "Tatra Valley",
	"capture": "Naši ľudia",
	"warlord": "Karpatské železo",
	"autarky": "Pevnosť Tatry",
	"secret_hegemon": "Tichá hegemónia",
	"domestic": "Mestá",
}
var nodes: Dictionary = {}

func _node_pos(f: Dictionary) -> Vector2:
	return Vector2(10.0 + float(f.get("x", 0)) * GX, 28.0 + float(f.get("y", 0)) * GY)

func _emit(fid: String) -> void:
	national_pressed.emit(fid)

func rebuild() -> void:
	for c in get_children():
		preload("res://scripts/ui/node_drop.gd").drop(c)
	nodes.clear()
	var iso = str(GameState.player.get("home", "")) if GameState.running else ""
	if not PoliticsSystem.has_national_tree(iso):
		var empty = Label.new()
		empty.name = "NationalEmpty"
		empty.text = PoliticsSystem.NO_NATIONAL
		empty.position = Vector2(8, 8)
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty.custom_minimum_size = Vector2(420, 28)
		add_child(empty)
		custom_minimum_size = Vector2(440, 48)
		queue_redraw()
		return
	var rows: Array = PoliticsSystem.national_nodes(iso)
	var st: Dictionary = PoliticsSystem.national_state()
	var cur = str(st.get("current", ""))
	var maxx = 440.0
	var maxy = 80.0
	for f in rows:
		if typeof(f) != TYPE_DICTIONARY:
			continue
		var fid = str(f.get("id", ""))
		if fid == "":
			continue
		var b = Button.new()
		b.name = "National_" + fid
		var done = PoliticsSystem.national_done(fid)
		var avail = PoliticsSystem.national_available(iso, fid)
		var mark = "✔ " if done else ("▶ " if cur == fid else ("○ " if avail else "🔒 "))
		var branch = str(BRANCH_SK.get(str(f.get("branch", "")), str(f.get("branch", ""))))
		b.text = "%s%s\n%d dní" % [mark, str(f.get("name", fid)), int(f.get("days", 0))]
		b.add_theme_font_size_override("font_size", 11)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.position = _node_pos(f)
		b.size = Vector2(NW, NH)
		b.custom_minimum_size = Vector2(NW, NH)
		b.clip_text = true
		var reqs: Array = f.get("req", []) if typeof(f.get("req", [])) == TYPE_ARRAY else []
		var excls: Array = f.get("excl", []) if typeof(f.get("excl", [])) == TYPE_ARRAY else []
		var req_names: PackedStringArray = PackedStringArray()
		for r in reqs:
			req_names.append(str(PoliticsSystem.national_def(iso, str(r)).get("name", r)))
		var ex_names: PackedStringArray = PackedStringArray()
		for ex in excls:
			ex_names.append(str(PoliticsSystem.national_def(iso, str(ex)).get("name", ex)))
		var tip = "%s\n%s · %d dní" % [str(f.get("name", fid)), branch, int(f.get("days", 0))]
		var flavor = str(f.get("flavor", ""))
		if flavor != "":
			tip += "\n" + flavor
		if req_names.size() > 0:
			tip += "\nVyžaduje: " + ", ".join(req_names)
		if ex_names.size() > 0:
			tip += "\nZatvorí: " + ", ".join(ex_names)
		b.tooltip_text = tip
		b.disabled = (not avail) or cur != ""
		if done:
			b.modulate = Color(0.75, 1.0, 0.75)
		b.pressed.connect(_emit.bind(fid))
		add_child(b)
		nodes[fid] = f
		maxx = max(maxx, b.position.x + NW)
		maxy = max(maxy, b.position.y + NH)
	custom_minimum_size = Vector2(maxx + 16.0, maxy + 16.0)
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), UiPalette.BG_1)
	for fid in nodes.keys():
		var f: Dictionary = nodes[fid]
		var p = _node_pos(f) + Vector2(NW * 0.5, 0)
		var reqs: Array = f.get("req", []) if typeof(f.get("req", [])) == TYPE_ARRAY else []
		for r in reqs:
			if not nodes.has(str(r)):
				continue
			var q = _node_pos(nodes[str(r)]) + Vector2(NW * 0.5, NH)
			var col = UiPalette.ACCENT if PoliticsSystem.national_done(str(r)) else UiPalette.BORDER_HI
			var mid = (p.y + q.y) * 0.5
			draw_polyline(PackedVector2Array([q, Vector2(q.x, mid), Vector2(p.x, mid), p]), col, 2.0)
		var excls: Array = f.get("excl", []) if typeof(f.get("excl", [])) == TYPE_ARRAY else []
		for e in excls:
			if nodes.has(str(e)) and str(fid) < str(e):
				var a = _node_pos(f) + Vector2(NW, NH * 0.5)
				var bpos = _node_pos(nodes[str(e)]) + Vector2(0, NH * 0.5)
				if a.x > bpos.x:
					a = _node_pos(f) + Vector2(0, NH * 0.5)
					bpos = _node_pos(nodes[str(e)]) + Vector2(NW, NH * 0.5)
				draw_dashed_line(a, bpos, UiPalette.BAD, 2.0, 5.0)
				draw_string(get_theme_default_font(), (a + bpos) * 0.5 + Vector2(-6, -4), "✕", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UiPalette.BAD)
