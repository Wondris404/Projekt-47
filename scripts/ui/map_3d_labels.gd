extends Control

const SK_NAMES = {"CZ":"Česko","PL":"Poľsko","AT":"Rakúsko","HU":"Maďarsko","FR":"Francúzsko","US":"Spojené štáty","CN":"Čína","SA":"Saudská Arábia","NO":"Nórsko","GB":"Spojené kráľovstvo","BR":"Brazília"}

var map_view: Control
var _countries: Array = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for shape in map_view._map.shapes:
		var country: Dictionary = DataLoader.countries.get(str(shape.iso), {})
		var name = str(SK_NAMES.get(shape.iso,country.get("name_sk", "")))
		if name != "" and not shape.main_poly.is_empty():
			var poly: PackedVector2Array = shape.main_poly
			var bounds := Rect2(poly[0],Vector2.ZERO)
			for v in poly: bounds = bounds.expand(v)
			# Put the name inside a broad part of the mainland.
			var pos := bounds.get_center()
			var best := -1.0
			for i in range(1,10):
				for j in range(1,8):
					var q := bounds.position + bounds.size * Vector2(i*.1,j*.125)
					if not Geometry2D.is_point_in_polygon(q,poly): continue
					var score := 0.0
					for d in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP*.4,Vector2.DOWN*.4]:
						for k in range(1,6):
							if not Geometry2D.is_point_in_polygon(q+d*bounds.size.x*.065*k,poly): break
							score += 1.0/k
					score -= q.distance_to(bounds.get_center()) / maxf(bounds.size.x,0.01)
					if score > best:
						pos = q
						best = score
			var anchors := {"ES":Vector2(-3.1,39.0),"IT":Vector2(11.9,44.1),"GB":Vector2(-2.2,54.3),"PL":Vector2(18.9,50.9),"FR":Vector2(2.1,46.6),"SK":Vector2(19.6,48.76)}
			if anchors.has(shape.iso):
				var geo: Vector2 = anchors[shape.iso]
				pos = Vector2((geo.x+180)*4,(90-geo.y)*4)
			if Geometry2D.is_point_in_polygon(pos,poly):
				_countries.append({"name": name.to_upper(), "pos": map_view._mesh_point(pos),"width":bounds.size.x,"iso":shape.iso})

func _draw() -> void:
	if map_view == null or map_view._camera == null: return
	var camera: Camera3D = map_view._camera
	_outline(camera)
	_draw_transport(camera)
	var occupied: Array[Rect2] = []
	for panel in map_view._map.map_overlay_controls:
		if panel.is_visible_in_tree():
			occupied.append(Rect2(panel.global_position-global_position,panel.size).grow(6))
	occupied.append(Rect2(0,size.y-65,188,65))
	var font = ThemeDB.fallback_font
	var serif: Font = preload("res://assets/fonts/NotoSans-Regular.ttf")
	if camera.size <= 150.0:
		for city in map_view._cities:
			if camera.size > 66 and not city.capital: continue
			var wp: Vector2 = city.pos
			var screen: Vector2 = camera.unproject_position(Vector3(wp.x, map_view._height(wp)+.015, wp.y)) * size / Vector2(map_view._viewport.size)
			if not Rect2(Vector2.ZERO,size).grow(12).has_point(screen): continue
			if city.capital:
				var star := PackedVector2Array()
				for i in 10:
					star.append(screen+Vector2.UP.rotated(i*PI/5)*(10 if i%2==0 else 4.5))
				draw_colored_polygon(star,Color("f6ce74") if city.iso==GameState.selected_iso else Color("d7d4be"))
				star.append(star[0])
				draw_polyline(star,Color("141824"),1.7,true)
			else:
				draw_circle(screen,4.8,Color("ded9c8"),true,-1,true)
				draw_circle(screen,3.8,Color("17212c"),true,-1,true)
			occupied.append(Rect2(screen-Vector2(9,9),Vector2(18,18)))
			var names := {"Athens":"Atény","Warsaw":"Varšava","Tirana":"Tirana","Munich":"Mníchov","Copenhagen":"Kodaň","Belgrade":"Belehrad","Paris":"Paríž","Rome":"Rím","Brussels":"Brusel","Bucharest":"Bukurešť"}
			var label := str(names.get(city.name,city.name))
			for offset in [Vector2(0,-14),Vector2(0,26),Vector2(42,5),Vector2(-42,5)]:
				var count := occupied.size()
				_draw_label(font,label,screen+offset,occupied)
				if occupied.size()>count: break

	for country in _countries:
		var wp: Vector2 = country.pos
		var point := camera.unproject_position(Vector3(wp.x, map_view._height(wp)+0.05, wp.y)) * size / Vector2(map_view._viewport.size)
		var width: float = country.width * size.y / camera.size
		if width > size.x*.84 or width < 60: continue
		var label: String = country.name
		var fs := clampi(int(width*.088),13,29)
		var extent := serif.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,fs)
		if extent.x > width*.75: continue
		for dy in [0,1,-1,2,-2]:
			if abs(dy)*fs*.8 > width*.115: continue
			var candidate := point + Vector2(0,dy*fs*.8)
			var test := Rect2(candidate-extent*.5,extent).grow(3)
			if not Rect2(Vector2.ZERO,size).encloses(test): continue
			if not occupied.any(func(other): return other.intersects(test)):
				point = candidate
				break
		var box := Rect2(point-extent*.5,extent).grow(3)
		if not Rect2(Vector2(0,30),size-Vector2(0,60)).encloses(box): continue
		if occupied.any(func(other): return other.intersects(box)): continue
		occupied.append(box)
		var at := point + Vector2(-extent.x*.5,fs*.34)
		var tilt := float({"FR":-18,"GB":47,"IT":35,"SE":-52,"ES":-10,"SK":-9,"AT":-15,"NO":-52,"PT":-75,"CL":72,"JP":-43}.get(country.iso,0))
		draw_set_transform(point,deg_to_rad(tilt))
		at -= point
		var tint := Color("30261c") if country.iso == GameState.selected_iso else Color("151926eb")
		draw_string_outline(serif,at,label,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,3,Color("eee3ccbb"))
		draw_string(serif,at,label,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,tint)
		draw_set_transform(Vector2.ZERO)
func _draw_label(font: Font, label: String, point: Vector2, occupied: Array[Rect2]) -> void:
	if not Rect2(Vector2.ZERO, size).has_point(point): return
	var text_size = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
	var box = Rect2(point - Vector2(text_size.x * 0.5, text_size.y), text_size).grow(2.0)
	if not Rect2(Vector2.ZERO, size).encloses(box): return
	for previous in occupied:
		if previous.intersects(box): return
	occupied.append(box)
	draw_string_outline(font, point - Vector2(text_size.x * 0.5, 0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 3, Color("1a2020"))
	draw_string(font, point - Vector2(text_size.x * 0.5, 0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("f2ead6"))

var _selection := ""
var _transport_count := -1

func _process(_delta: float) -> void:
	var tcount := Transport.lines().size() if has_node("/root/Transport") else 0
	if _selection != GameState.selected_iso or _transport_count != tcount:
		_selection = GameState.selected_iso
		_transport_count = tcount
		queue_redraw()

func _draw_transport(camera: Camera3D) -> void:
	if size.x <= 0.0 or size.y <= 0.0 or not has_node("/root/Transport"):
		return
	var lines: Array = Transport.lines()
	if lines.is_empty():
		return
	var ratio := size / Vector2(map_view._viewport.size)
	var bounds := Rect2(Vector2.ZERO, size).grow(32.0)
	var k := smoothstep(0.0, 1.0, clampf(52.0 / maxf(camera.size, 1.0), 0.0, 1.0))
	var w := 2.4 + 2.2 * k
	for l in lines:
		var wa: Vector2 = map_view._mesh_point(Transport._pt(l.a))
		var wb: Vector2 = map_view._mesh_point(Transport._pt(l.b))
		var steps := clampi(ceili(wa.distance_to(wb) / 1.5), 2, 64)
		var pts := PackedVector2Array()
		var any_vis := false
		for i in range(steps + 1):
			var p := wa.lerp(wb, float(i) / float(steps))
			var sp: Vector2 = camera.unproject_position(Vector3(p.x, map_view._height(p) + 0.04, p.y)) * ratio
			if bounds.has_point(sp):
				any_vis = true
			if pts.is_empty() or pts[-1].distance_squared_to(sp) > 0.25:
				pts.append(sp)
		if pts.size() < 2 or not any_vis:
			continue
		if str(l.get("kind", "rail")) == "rail":
			draw_polyline(pts, Color(0.08, 0.08, 0.09, 0.92), w + 2.2, true)
			draw_polyline(pts, Color(0.76, 0.78, 0.82, 0.95), maxf(1.2, w * 0.55), true)
			for i in range(pts.size() - 1):
				var seg := pts[i + 1] - pts[i]
				var slen := seg.length()
				if slen < 6.0:
					continue
				var nrm := Vector2(-seg.y, seg.x) / slen * (w * 0.9)
				var mid := (pts[i] + pts[i + 1]) * 0.5
				draw_line(mid - nrm, mid + nrm, Color(0.38, 0.28, 0.18, 0.9), 1.5, true)
		else:
			draw_polyline(pts, Color(0.12, 0.08, 0.04, 0.92), w + 2.6, true)
			draw_polyline(pts, Color(0.84, 0.56, 0.20, 0.95), w, true)
		for ep in [pts[0], pts[pts.size() - 1]]:
			if bounds.has_point(ep):
				draw_circle(ep, maxf(2.6, w * 0.85), Color(0.1, 0.1, 0.1))
				draw_circle(ep, maxf(1.6, w * 0.52), UiPalette.ACCENT)

func _outline(camera: Camera3D) -> void:
	if size.x<=0 or size.y<=0 or map_view.boundaries.is_empty(): return
	var a: Vector2 = map_view._ground(Vector2.ZERO)
	var b: Vector2 = map_view._ground(size)
	var view := Rect2(a,b-a).abs().grow(5.0)
	var ratio := size/Vector2(map_view._viewport.size)
	var normal: Array[PackedVector2Array] = []
	var picked: Array[PackedVector2Array] = []
	for row in map_view.boundaries:
		if not view.intersects(row.bounds): continue
		var points := PackedVector2Array()
		for p in row.line:
			var loc:Vector3=p
			if camera.size<=30 and view.has_point(Vector2(loc.x,loc.z)):
				loc.y=map_view._height(Vector2(loc.x,loc.z))
			var q: Vector2 = camera.unproject_position(loc)*ratio
			if points.is_empty() or points[-1].distance_squared_to(q)>0.20:
				points.append(q)
		if points.size()<2: continue
		if row.iso == GameState.selected_iso: picked.append(points)
		else: normal.append(points)
	var k := smoothstep(0.0,1.0,clampf(52.0/camera.size,0.0,1.0))
	for points in normal: draw_polyline(points,Color("191c30b0"),2.3+1.1*k,true)
	for points in normal: draw_polyline(points,Color("c4c6de46"),.8+.55*k,true)
	for points in picked:
		draw_polyline(points,Color("402d18ba"),4.1+2.1*k,true)
		draw_polyline(points,Color("e6be72"),2.4+1.4*k,true)
		draw_polyline(points,Color("fff1bd"),.8+.45*k,true)
