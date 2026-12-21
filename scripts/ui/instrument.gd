extends RefCounted

# Small repeatable cast-metal surfaces, with a separate contact edge for pressed keys.
static var surfaces := {}
static func plate(kind: String) -> StyleBoxTexture:
	if not surfaces.has(kind):
		var im := Image.create(128,64,false,Image.FORMAT_RGBA8)
		var rng := RandomNumberGenerator.new()
		rng.seed = 47
		var active := kind=="down"
		var rim := kind=="frame"
		var base := Color({"frame":"292b2d","key":"393a38","hover":"524d40","down":"4c3924","well":"171b1e"}[kind])
		for y in 64:
			var brushed := rng.randf_range(-.012,.012)
			for x in 128:
				var edge := mini(mini(x,127-x),mini(y,63-y))
				var light := brushed+rng.randf_range(-.016,.016)+(.5-y/63.)*.075
				var c := base+Color(light,light,light,0)
				if edge==0: c=Color("111215")
				elif edge==1: c=Color("88785b" if rim else "64615a") if y<32 else Color("262423")
				elif edge==2 and rim: c=Color("393837")
				if active and y>=60: c=Color("f4bd63")
				if rim and (x<10 or x>=118) and (y<10 or y>=54):
					var d:=Vector2(mini(x,127-x)-6,mini(y,63-y)-6).length()
					if d<2.8: c=Color("101112")
					if d<1.9: c=Color("b29a6e" if y%2==0 else "706250")
				im.set_pixel(x,y,c)
		surfaces[kind]=ImageTexture.create_from_image(im)
	var box := StyleBoxTexture.new()
	box.texture=surfaces[kind]
	box.set_texture_margin_all(10)
	box.set_content_margin_all(4)
	return box

static func key(b: Button) -> void:
	for state in ["normal","hover","pressed","hover_pressed","disabled"]:
		b.add_theme_stylebox_override(state,plate("down" if "pressed" in state else ("hover" if state=="hover" else "key")))
	b.add_theme_color_override("font_color",Color("eae4d7"))
	b.add_theme_color_override("font_pressed_color",Color("ffdb90"))
	b.add_theme_color_override("font_hover_color",Color("fff1cb"))
	b.add_theme_font_size_override("font_size",13)
