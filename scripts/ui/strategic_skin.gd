extends RefCounted
const DIR := "res://assets/ui/strategic/"
const TEXT := Color("e6dcc5")
const MUTED := Color("d4c098")
const GOLD := Color("d6b876")
const UP := Color("92c79b")
const DOWN := Color("e08d7b")
const AMBER := Color("ddb56a")
static var textures: Dictionary = {}

static func icon(id: String) -> Texture2D:
	if not textures.has(id): textures[id] = preload("res://scripts/ui/tex_util.gd").load_tex(DIR+id+".png")
	return textures[id]

static func frame(panel: bool = false) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color("101e25") if panel else Color("15262d")
	box.border_color = Color("977c51") if panel else Color("374a50")
	box.border_width_bottom = 1
	box.border_width_right = 0 if panel else 1
	box.set_content_margin_all(7 if panel else 5)
	return box

static func art(id: String) -> Texture2D:
	return icon("../dunaj/"+id)

static func metal(material: String) -> StyleBoxTexture:
	var surface := StyleBoxTexture.new()
	surface.texture = art({"well":"sheet","hot":"amber","hover":"lit","iron":"tab","shell":"ink"}[material])
	surface.set_texture_margin_all(13)
	surface.set_content_margin_all(8)
	return surface

static func button(button: Button) -> void:
	for state in ["normal","hover","pressed","hover_pressed","disabled"]:
		var active: bool = state in ["pressed","hover_pressed"]
		var box := metal("hot" if active else ("hover" if state=="hover" else "iron"))
		box.content_margin_top = 4
		box.content_margin_bottom = 4
		box.content_margin_left = 8
		box.content_margin_right = 8
		button.add_theme_stylebox_override(state,box)
	button.add_theme_color_override("font_color",TEXT)
	button.add_theme_color_override("font_pressed_color",Color("fff3c9"))
	button.add_theme_color_override("font_hover_color",Color("fff0cc"))
	button.add_theme_color_override("font_hover_pressed_color",Color("fff3c9"))
	button.add_theme_font_size_override("font_size",13)

# Original small vector marks. Rasterize each only once.
const MARKS := {
	"pause":"M9 5V19M15 5V19",
	"up":"M5 11L12 4L19 11M12 4V20",
	"down":"M5 13L12 20L19 13M12 20V4",
	"steady":"M4 12H20",
	"energy":"M14 2L4 14H11L10 22L20 10H13Z",
	"cash":"M18 5C8 0 3 19 18 19M4 10H15M4 14H14",
	"debt":"M3 4L11 12L15 8L21 16M14 16H21V9M3 21H21",
	"worth":"M2 9L12 3L22 9ZM5 11V18M10 11V18M15 11V18M20 11V18M2 21H22",
	"employees":"M12 7A4 4 0 1 1 4 7A4 4 0 1 1 12 7M1 21V19Q1 14 8 14Q15 14 15 19V21M16 4Q22 8 16 11M18 15Q22 16 22 21",
	"influence":"M12 4A8 8 0 1 0 20 12M12 8A4 4 0 1 0 16 12M12 12L21 3M17 3H21V7",
	"popularity":"M12 21L3 12C-2 5 7 0 12 7C17 0 26 5 21 12Z",
	"security":"M12 2L21 6L20 14Q18 19 12 22Q6 19 4 14L3 6ZM8 12L11 15L16 9",
	"firms":"M2 21H22M5 21V3H15V21M15 10H20V21M8 7H11M8 11H11M8 15H11",
	"states":"M5 22V3M5 4Q10 1 15 4L21 3V14Q16 16 12 13L5 14",
	"clock":"M22 12A10 10 0 1 1 2 12A10 10 0 1 1 22 12M12 6V12L16 15",
	"left":"M15 5L8 12L15 19","right":"M9 5L16 12L9 19",
	"panel":"M2 4H22V20H2ZM9 4V20","chart":"M3 3V21H22M6 15L11 10L14 13L21 5",
	"bag":"M2 8H22V21H2ZM8 8V4H16V8M2 13H22M12 13V16",
	"map":"M2 5L9 2L15 5L22 2V19L15 22L9 19L2 22ZM9 2V19M15 5V22",
	"zoom":"M17 10A7 7 0 1 1 3 10A7 7 0 1 1 17 10M15 15L22 22M7 10H13M10 7V13"
}

static func mark(id: String) -> Texture2D:
	var key := "line_"+id
	if not textures.has(key):
		var image := Image.new()
		var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="22" height="22" viewBox="0 0 24 24"><path d="%s" stroke="%s" fill="none" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/></svg>' % [MARKS[id],"#ffffff" if id in ["up","down","steady","pause","energy"] else "#e0bf85"]
		image.load_svg_from_string(svg)
		textures[key] = ImageTexture.create_from_image(image)
	return textures[key]

static func badge(texture: Texture2D, background: Color = Color("343c3c"), extent: int = 28) -> PanelContainer:
	var panel := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = background if extent == 24 else Color.TRANSPARENT
	box.border_color = Color("76674e")
	box.set_border_width_all(0)
	panel.add_theme_stylebox_override("panel",box)
	panel.custom_minimum_size = Vector2(extent,extent)
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var img := TextureRect.new()
	img.texture = texture
	img.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(img)
	return panel

static func quiet(b: Button) -> void:
	for state in ["normal","hover","pressed","hover_pressed","disabled"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color.TRANSPARENT
		if state in ["pressed","hover_pressed","hover"]:
			box.bg_color = Color("42606c99") if state=="hover" else Color("70542eaa")
			box.border_color = Color("ebc27c")
			box.border_width_bottom = 2
		box.set_content_margin_all(4)
		box.content_margin_left = 7
		box.content_margin_right = 7
		b.add_theme_stylebox_override(state,box)
