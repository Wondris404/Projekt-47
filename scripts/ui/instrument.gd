extends RefCounted

const SERIF = preload("res://assets/fonts/NotoSerif-Variable.ttf")
const CUTS = {
"industry":"M2 27V14L11 9V14L19 9V17H22L23 4H27L29 27ZM6 20V24H9V20ZM13 20V24H16V20ZM20 20V24H23V20Z",
"exchange":"M1 11L16 3L31 11ZM4 13H28V15H4ZM6 16H10V24H6ZM14 16H18V24H14ZM22 16H26V24H22ZM3 25H29V28H3Z",
"book":"M2 6Q10 5 15 9V26Q10 22 2 23ZM17 9Q22 5 30 6V23Q22 22 17 26ZM5 10V11L12 13V12ZM5 14V15L12 17V16ZM20 12V13L27 11V10ZM20 16V17L27 15V14Z",
"build":"M4 28L2 25L19 8L22 11ZM12 6L17 2L29 14L25 18ZM3 11L7 7L13 13L9 17ZM16 20L20 16L29 25L25 29Z",
"fleet":"M2 19L16 15L30 19L24 26L16 24L8 26ZM7 16V10H12V6H15V2H17V6H20V10H25V16L16 13ZM2 28L8 27L16 29L24 27L30 28V30L24 29L16 31L8 29L2 30Z",
"gazette":"M3 5H26V24L30 21V26H4ZM6 8V11H23V8ZM6 13V22H13V13ZM15 13V15H23V13ZM15 17V19H23V17ZM15 21V23H23V21Z",
"map":"M2 7L11 3V25L2 29ZM13 3L20 7V29L13 25ZM22 7L30 3V25L22 29Z",
"energy":"M18 1L5 19H14L11 31L27 12H18L22 1Z"
}
static func glyph(id: String) -> Texture2D:
	var im := Image.new()
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="32" height="32"><path fill="#ffffff" fill-rule="evenodd" d="%s"/></svg>' % CUTS[id]
	im.load_svg_from_string(svg,3.0)
	for y in im.get_height():
		var ink := Color("ffe7ab").lerp(Color("ac7b41"),float(y)/im.get_height())
		for x in im.get_width():
			var a := im.get_pixel(x,y).a
			if a > 0.0: im.set_pixel(x,y,Color(ink,a))
	return ImageTexture.create_from_image(im)

static func plate(kind:String) -> StyleBoxFlat:
	var p:=StyleBoxFlat.new()
	p.bg_color=Color("101f20fa") if kind=="frame" else Color.TRANSPARENT
	p.border_color=Color("b29a66")
	p.border_width_bottom=1 if kind=="frame" else 0
	p.content_margin_left=8
	p.content_margin_right=8
	p.content_margin_top=3
	p.content_margin_bottom=3
	if kind=="frame":
		p.shadow_color=Color("07111368")
		p.shadow_size=6
	return p

static func key(b:Button) -> void:
	for state in ["normal","hover","pressed","hover_pressed","disabled","focus"]:
		var p := plate("none")
		p.border_width_bottom=0
		if state in ["hover","pressed","hover_pressed","focus"]:
			p.bg_color=Color("30413c") if state=="hover" else Color("4a3e2c")
			p.border_width_left=3
			p.border_color=Color("f7c873")
		b.add_theme_stylebox_override(state,p)
	for kind in ["normal","hover","pressed","hover_pressed"]:
		b.add_theme_color_override("icon_"+kind+"_color",Color("d4b77c") if kind=="normal" else Color("ffdf94"))
	b.add_theme_color_override("font_color",Color("ede6d3"))
	b.add_theme_color_override("font_pressed_color",Color("ffdb90"))
	b.add_theme_color_override("font_hover_color",Color("ffffff"))
	b.add_theme_font_size_override("font_size",13)

static var stock: ImageTexture
static func surface() -> StyleBoxTexture:
	if stock==null:
		var im := Image.create(192,96,false,Image.FORMAT_RGBA8)
		var rng := RandomNumberGenerator.new()
		rng.seed=47
		for y in 96:
			for x in 192:
				var ink := Color("213536").lerp(Color("0b1719"),float(y)/95)
				var grain := rng.randf_range(-.017,.017)
				ink += Color(grain,grain,grain,0)
				if y==0 or y==95: ink=Color("090e10")
				if y==1 or y==93: ink=Color("b09158")
				if y==4 or y==90: ink=Color("63553d")
				im.set_pixel(x,y,ink)
		stock=ImageTexture.create_from_image(im)
	var box:=StyleBoxTexture.new()
	box.texture=stock
	box.set_texture_margin_all(7)
	box.axis_stretch_horizontal=StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	box.axis_stretch_vertical=StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	box.set_content_margin_all(7)
	return box
