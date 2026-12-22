extends SubViewportContainer

signal return_requested
signal country_selected(iso: String)
signal city_selected(iso: String, city: String)
signal firm_selected(id: String)

const INDUSTRIAL_TYPES = ["steel_mill", "chem_plant", "textile_mill", "electronics_plant", "auto_plant", "arms_plant", "chip_fab", "aircraft_plant", "oil_refinery", "gas_works", "warehouse", "logistics_hub"]

var _map: Control
var _camera: Camera3D
var _viewport: SubViewport
var _dragging := false
var _moved := false
var _cities: Array = []
var _firms: Array = []
var _firm_key: Array = []
var _firm_layer: MultiMeshInstance3D
var _industrial_layer: MultiMeshInstance3D
var _city_layer: MultiMeshInstance3D
var _countries_ready := false
var _labels: Control

func setup(source_map: Control) -> void:
	_map = source_map
	stretch = true
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(1280, 720)
	_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(_viewport)
	var world = Node3D.new()
	_viewport.add_child(world)
	var lighting = WorldEnvironment.new()
	var environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("16263a")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color.WHITE
	environment.ambient_light_energy = 1.0
	lighting.environment = environment
	world.add_child(lighting)
	if not _install_atlas(world):
		_build_countries.call_deferred(world)
	var back := Button.new()
	back.text = "Späť na Atlas"
	back.z_index = 2
	back.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	back.position = Vector2(16, -58)
	back.custom_minimum_size = Vector2(148, 42)
	back.pressed.connect(func(): return_requested.emit())
	add_child(back)
	resized.connect(func(): back.position = Vector2(16, size.y-58))
	back.position = Vector2(16,size.y-58)
	_add_cities(world)
	_add_firms(world)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.far = 5000.0
	world.add_child(_camera)
	sync_from_map()
	_camera.current = true
	_labels = load("res://scripts/ui/map_3d_labels.gd").new()
	_labels.map_view = self
	add_child(_labels)
	resized.connect(_labels.queue_redraw)
	gui_input.connect(_input_3d)

func _build_countries(world: Node3D) -> void:
	var converter = load("res://scripts/ui/map_mesh_3d.gd")
	var world_texture: Texture2D = preload("res://scripts/ui/tex_util.gd").load_tex("res://assets/atlas/world.jpg")
	var border_vertices = PackedVector3Array()
	var started = Time.get_ticks_usec()
	for shape in _map.shapes:
		if not is_instance_valid(world) or is_queued_for_deletion(): return
		var mesh: ArrayMesh = converter.convert(shape.mesh)
		if mesh.get_surface_count() == 0: continue
		var item = MeshInstance3D.new()
		item.mesh = mesh
		var material = StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		var shade = float(absi(str(shape.iso).hash()) % 20) / 100.0
		if world_texture != null:
			material.albedo_texture = world_texture
			material.albedo_color = Color(0.84 + shade * 0.5, 0.84 + shade * 0.5, 0.84 + shade * 0.5)
		else:
			material.albedo_color = Color(0.25 + shade, 0.34 + shade, 0.23 + shade)
		item.material_override = material
		world.add_child(item)
		for polygon in shape.polys:
			if polygon.size() < 2: continue
			for i in polygon.size():
				var a: Vector2 = polygon[i]
				var b: Vector2 = polygon[(i + 1) % polygon.size()]
				border_vertices.append(Vector3(a.x, 0.03, a.y))
				border_vertices.append(Vector3(b.x, 0.03, b.y))
		if Time.get_ticks_usec() - started >= 2000:
			await get_tree().process_frame
			started = Time.get_ticks_usec()
	if not border_vertices.is_empty() and is_instance_valid(world) and not is_queued_for_deletion():
		var arrays = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = border_vertices
		var borders = ArrayMesh.new()
		borders.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arrays)
		var outline = MeshInstance3D.new()
		outline.mesh = borders
		var border_material = StandardMaterial3D.new()
		border_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		border_material.albedo_color = Color("1a2020")
		outline.material_override = border_material
		world.add_child(outline)
	_countries_ready = true

func _add_firms(world: Node3D) -> void:
	var building = BoxMesh.new()
	building.size = Vector3(1.2, 1.8, 1.2)
	var material = StandardMaterial3D.new()
	material.albedo_color = Color("efad43")
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	building.material = material
	var instances = MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.mesh = building
	_firm_layer = MultiMeshInstance3D.new()
	_firm_layer.multimesh = instances
	world.add_child(_firm_layer)
	_load_industrial.call_deferred(world)
	refresh_firms()

func _load_industrial(world: Node3D) -> void:
	var path = "res://assets/models/industrial_kenney/building-a.glb"
	if not ResourceLoader.exists(path) or ResourceLoader.load_threaded_request(path, "PackedScene", false) != OK: return
	var status = ResourceLoader.load_threaded_get_status(path)
	while status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
		if not is_instance_valid(world) or is_queued_for_deletion(): return
		status = ResourceLoader.load_threaded_get_status(path)
	if status != ResourceLoader.THREAD_LOAD_LOADED: return
	var scene: PackedScene = ResourceLoader.load_threaded_get(path)
	if scene == null or not is_instance_valid(world) or is_queued_for_deletion(): return
	var model = scene.instantiate()
	var parts = model.find_children("*", "MeshInstance3D", true, false)
	if not parts.is_empty() and parts[0].mesh != null:
		var industrial = MultiMesh.new()
		industrial.transform_format = MultiMesh.TRANSFORM_3D
		industrial.mesh = parts[0].mesh
		_industrial_layer = MultiMeshInstance3D.new()
		_industrial_layer.multimesh = industrial
		world.add_child(_industrial_layer)
	model.free()
	_firm_key.clear()
	refresh_firms()

func refresh_firms() -> void:
	var entries: Array = []
	for firm in GameState.player_firms():
		entries.append({"id": str(firm.id), "pos": _map.firm_world_pos(firm), "industry": str(firm.get("industry", "")), "level": clampi(IndustrySystem.firm_level(firm),1,3)})
	if entries == _firm_key: return
	for child in _details:
		child.queue_free()
	_details.clear()
	_firm_key = entries.duplicate(true)
	_firms = entries
	var mesh = _firm_layer.multimesh
	mesh.instance_count = entries.size()
	var industrial_entries: Array = []
	for i in entries.size():
		var p: Vector2 = entries[i].pos
		var path := "res://assets/atlas/podniky/%s_%d.glb" % [entries[i].industry,entries[i].level]
		if _details.size() < 64 and ResourceLoader.exists(path):
			var scene := load(path) as PackedScene
			if scene != null:
				var obj := scene.instantiate() as Node3D
				obj.scale = Vector3.ONE * 0.054
				obj.position = Vector3(p.x,_height(p)+0.06,p.y)
				_firm_layer.add_child(obj)
				_details.append(obj)
				mesh.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*0.001),obj.position))
				continue
		if _industrial_layer != null and entries[i].industry in INDUSTRIAL_TYPES:
			industrial_entries.append(entries[i])
			mesh.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(0.25, 0.25, 0.25)), Vector3(p.x, _height(p)+1.8, p.y)))
		else:
			mesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(p.x, _height(p)+0.9, p.y)))
	if _industrial_layer != null:
		var factories = _industrial_layer.multimesh
		factories.instance_count = industrial_entries.size()
		for i in industrial_entries.size():
			var p: Vector2 = industrial_entries[i].pos
			factories.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(p.x, _height(p)+0.0, p.y)))

func _firm_at(local_pos: Vector2) -> String:
	if _camera.size > 150.0: return ""
	var best = ""
	var distance = 12.0
	for firm in _firms:
		var pos: Vector2 = firm.pos
		var screen = _camera.unproject_position(Vector3(pos.x, _height(pos)+0.9, pos.y)) * size / Vector2(_viewport.size)
		var d = screen.distance_to(local_pos)
		if d < distance:
			distance = d
			best = firm.id
	return best

func _add_cities(world: Node3D) -> void:
	for iso in DataLoader.country_ids:
		for city in TerrainSystem.cities(str(iso)):
			_cities.append(city)
	if _cities.is_empty(): return
	var building = BoxMesh.new()
	building.size = Vector3(1.1, 0.9, 1.1)
	var instances = MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.mesh = building
	instances.instance_count = _cities.size()
	for i in _cities.size():
		var p: Vector2 = _cities[i].pos
		instances.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*0.44), Vector3(p.x, _height(p)+0.0, p.y)))
	var layer = MultiMeshInstance3D.new()
	layer.multimesh = instances
	_city_layer = layer
	layer.visible = false
	world.add_child(layer)
	_load_city_model.call_deferred(world)

func _load_city_model(world: Node3D) -> void:
	var path = "res://assets/models/city_kenney/building-a.glb"
	if not ResourceLoader.exists(path) or ResourceLoader.load_threaded_request(path, "PackedScene", false) != OK: return
	var status = ResourceLoader.load_threaded_get_status(path)
	while status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
		if not is_instance_valid(world) or is_queued_for_deletion(): return
		status = ResourceLoader.load_threaded_get_status(path)
	if status != ResourceLoader.THREAD_LOAD_LOADED: return
	var scene: PackedScene = ResourceLoader.load_threaded_get(path)
	if scene == null or not is_instance_valid(world) or is_queued_for_deletion(): return
	var model = scene.instantiate()
	var parts = model.find_children("*", "MeshInstance3D", true, false)
	if not parts.is_empty() and parts[0].mesh != null and is_instance_valid(_city_layer):
		_city_layer.multimesh.mesh = parts[0].mesh
	model.free()

func _city_at(ground: Vector2) -> Dictionary:
	# Same rule as the flat map: a border capital keeps the country stored on the city.
	var best: Dictionary = {}
	var distance := INF
	for city in _cities:
		var pos: Vector2 = city.pos
		var reach := maxf(float(city.get("r", 1.5)), 2.2)
		var d := ground.distance_to(pos)
		if d <= reach and d < distance:
			distance = d
			best = city
	return best

func sync_from_map() -> void:
	if _map.size.x <= 0.0 or _map.size.y <= 0.0:
		_camera.size = 850.0
		_camera.position = Vector3(720, 1200, 960)
		_camera.look_at(Vector3(720, 0, 360), Vector3.FORWARD)
		return
	var center: Vector2 = _map._to_world(_map.size * 0.5)
	_camera.size = _map.size.y / maxf(_map._fit() * _map.zoom, 0.0001)
	_camera.position = Vector3(center.x, 1200, center.y + 600)
	_camera.look_at(Vector3(center.x, 0, center.y), Vector3.FORWARD)

func toggle_detail() -> void:
	var overview := size.y / maxf(_map._fit(), 0.0001)
	var detail := maxf(_map.DETAIL_ZOOM, 3.5)
	_camera.size = overview if _camera.size <= overview / _map.DETAIL_ZOOM else overview / detail
	_labels.queue_redraw()

func restore_map_camera() -> void:
	if _map.size.y <= 0.0 or size.x <= 0.0 or size.y <= 0.0: return
	var center = _ground(size * 0.5)
	if not is_finite(center.x) or not is_finite(center.y): return
	var fit: float = _map._fit()
	_map.zoom = clampf(_map.size.y / (maxf(fit, 0.0001) * _camera.size), 1.0, _map.MAX_ZOOM)
	_map._zoom_target = _map.zoom
	var map_size = Vector2(float(DataLoader.map.get("w", 1440)), float(DataLoader.map.get("h", 720)))
	var scale: float = fit * _map.zoom
	_map.pan = _map.size * 0.5 - ( _map.size - map_size * scale) * 0.5 - center * scale
	_map.queue_redraw()

func _ground(local_pos: Vector2) -> Vector2:
	if size.x <= 0.0 or size.y <= 0.0: return Vector2(INF, INF)
	var p = local_pos * Vector2(_viewport.size) / size
	var origin = _camera.project_ray_origin(p)
	var direction = _camera.project_ray_normal(p)
	if absf(direction.y) < 0.0001: return Vector2(INF, INF)
	var hit = origin - direction * (origin.y / direction.y)
	for i in 4:
		hit = origin + direction * ((_height(Vector2(hit.x,hit.z))-origin.y)/direction.y)
	return Vector2(hit.x, hit.z)

func _input_3d(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			_camera.size = maxf(5.5, _camera.size * 0.8)
			_labels.queue_redraw()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			_camera.size = minf(1500.0, _camera.size * 1.25)
			_labels.queue_redraw()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_dragging = true
				_moved = false
			else:
				_dragging = false
				if not _moved:
					var point = _ground(event.position)
					var iso = _map.country_at_mesh(point)
					var city = _city_at(point)
					var firm = _firm_at(event.position)
					if firm != "":
						firm_selected.emit(firm)
					elif not city.is_empty():
						city_selected.emit(str(city.iso), str(city.name))
					elif iso != "": country_selected.emit(iso)
	elif event is InputEventMouseMotion and _dragging:
		var delta: Vector2 = event.relative
		if delta.length() > 0.1: _moved = true
		var move = delta * (_camera.size / maxf(size.y, 1.0))
		_camera.position.x -= move.x
		_camera.position.z -= move.y / 0.89442719
		_labels.queue_redraw()

var _details: Array[Node3D] = []
# Blender grid 275..293 × 55..66, 40 subdivisions per global cell.
var _local_heights := PackedFloat32Array()
var _heights := PackedFloat32Array()

func _install_atlas(world: Node3D) -> bool:
	var path := "res://assets/atlas/Atlas.glb"
	if not ResourceLoader.exists(path): return false
	var asset := load(path) as PackedScene
	if asset == null: return false
	var model := asset.instantiate() as Node3D
	var parts := model.find_children("*","MeshInstance3D",true,false)
	if parts.is_empty():
		model.free()
		return false
	var terrain := parts[0] as MeshInstance3D
	var detail := ShaderMaterial.new()
	detail.shader = load("res://scripts/ui/atlas_detail.gdshader")
	var surface := terrain.mesh.surface_get_material(0) as BaseMaterial3D
	if surface and surface.albedo_texture:
		detail.set_shader_parameter("political",load("res://assets/atlas/political.png"))
		detail.set_shader_parameter("svet",surface.albedo_texture)
		detail.set_shader_parameter("natural",load("res://assets/atlas/natural.jpg"))
		detail.set_shader_parameter("tatry",load("res://assets/atlas/Tatry.jpg"))
		detail.set_shader_parameter("karpaty",load("res://assets/atlas/Karpaty.jpg"))
		terrain.material_override = detail
	model.position = Vector3(719.5,0,359.5)
	model.scale = Vector3(1439.0/128.0,1.35,719.0/64.0)
	_heights.resize(513*257)
	_local_heights.resize(721*441)
	var vertices: PackedVector3Array = terrain.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for v in vertices:
		var x := clampi(roundi(v.x*4)+256,0,512)
		var z := clampi(roundi(v.z*4)+128,0,256)
		var u := roundi((v.x*4+256-275)*40)
		var w := roundi((v.z*4+128-55)*40)
		if u>=0 and u<=720 and w>=0 and w<=440:
			_local_heights[w*721+u] = v.y*1.35
		if u%40==0 and w%40==0:
			_heights[z*513+x] = v.y*1.35
	world.add_child(model)
	_init_globe(world)
	model.visible=_surface==null
	_prepare_boundaries()
	_countries_ready = true
	return true

# Outlines are stored in 1440×720. The terrain mesh uses project(), which is one pixel shorter.
func _mesh_point(p: Vector2) -> Vector2:
	var mw = float(DataLoader.map.get("w", 1440))
	var mh = float(DataLoader.map.get("h", 720))
	return Vector2(p.x * (mw - 1.0) / mw, p.y * (mh - 1.0) / mh)

func _height(p: Vector2) -> float:
	if _surface:
		var uv := (p/Vector2(1439,719)).clamp(Vector2.ZERO,Vector2(.999999,.999999))
		var coord := Vector2i(uv*Vector2(24,12))
		if _camera and _camera.size<=30 and _textures.has(coord):
			return maxf(0,TerrainSystem.relief.describe(p).meters)*.00031
		var ix:=(int(uv.y*3600)*7200+int(uv.x*7200))*2
		return pow(maxi(0,TerrainSystem.relief.base[ix]-14)/2.5,2)*.00031
	if _heights.is_empty(): return 0.0
	var x := clampf(p.x*512.0/1439.0,0,511.9999)
	var y := clampf(p.y*256.0/719.0,0,255.9999)
	if x>=275 and x<293 and y>=55 and y<66 and not _local_heights.is_empty():
		var a := (x-275)*40
		var b := (y-55)*40
		var j := int(b)*721+int(a)
		var f := a-floorf(a)
		return lerpf(lerpf(_local_heights[j],_local_heights[j+1],f),lerpf(_local_heights[j+721],_local_heights[j+722],f),b-floorf(b))
	var i := int(y)*513+int(x)
	var u := x-floorf(x)
	return lerpf(lerpf(_heights[i],_heights[i+1],u),lerpf(_heights[i+513],_heights[i+514],u),y-floorf(y))


# Cache paths at the height of the terrain. The overlay strokes them in screen pixels.
var boundaries: Array[Dictionary] = []

func _prepare_boundaries() -> void:
	for shape in _map.shapes:
		for polygon in shape.polys:
			if polygon.size() < 3: continue
			var path := PackedVector3Array()
			for i in polygon.size():
				var a: Vector2 = _mesh_point(polygon[i])
				var b: Vector2 = _mesh_point(polygon[(i+1)%polygon.size()])
				if absf(a.x-b.x)>720.0:
					_cache_path(str(shape.iso),path)
					path = PackedVector3Array()
					continue
				var steps := maxi(1,ceili(a.distance_to(b)/(.07 if Rect2(771,153,55,35).has_point(a) else 1.1)))
				for j in range(steps+1):
					if j==0 and not path.is_empty(): continue
					var p := a.lerp(b,float(j)/steps)
					path.append(Vector3(p.x,_height(p),p.y))
			_cache_path(str(shape.iso),path)

func _cache_path(iso: String, path: PackedVector3Array) -> void:
	if path.size()<2: return
	var box := Rect2(Vector2(path[0].x,path[0].z),Vector2.ZERO)
	for v in path: box=box.expand(Vector2(v.x,v.z))
	boundaries.append({"iso":iso,"line":path,"bounds":box.grow(3.0)})

var _surface: MeshInstance3D
var _material: ShaderMaterial
var _origin := Vector2i(-200,-200)
var _textures: Dictionary = {}
var _empty: ImageTexture
var _probe: Label
var _last_point := Vector2.INF
var _last_view := Vector3.INF

func _init_globe(world: Node3D) -> void:
	var raw: PackedByteArray = TerrainSystem.relief.overview()
	if raw.size()!=7200*3600*2:return
	_material = ShaderMaterial.new()
	_material.shader = preload("res://scripts/ui/world_relief.gdshader")
	_material.set_shader_parameter("overview", ImageTexture.create_from_image(Image.create_from_data(7200,3600,false,Image.FORMAT_RG8,raw)))
	for name in ["natural","political","Tatry","Karpaty"]:
		_material.set_shader_parameter(name.to_lower(),load("res://assets/atlas/"+name+(".png" if name=="political" else ".jpg")))
	_empty=ImageTexture.create_from_image(Image.create(1,1,false,Image.FORMAT_RG8))
	var plane:=PlaneMesh.new()
	plane.subdivide_width=639
	plane.subdivide_depth=399
	plane.size=Vector2.ONE
	_surface=MeshInstance3D.new()
	_surface.mesh=plane
	_surface.material_override=_material
	_surface.extra_cull_margin=10
	world.add_child(_surface)
	_probe=Label.new()
	_probe.add_theme_font_size_override("font_size",15)
	_probe.add_theme_color_override("font_color",Color("fff1ce"))
	_probe.add_theme_color_override("font_outline_color",Color("0f1a22"))
	_probe.add_theme_constant_override("outline_size",6)
	_probe.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_probe.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	add_child(_probe)

func _process(_delta:float) -> void:
	if not _surface or not _camera:return
	var center:=Vector2(_camera.position.x,_camera.position.z-600.)
	var span:=_camera.size
	var state:=Vector3(center.x,span,center.y)
	if state!=_last_view:
		_last_view=state
		_last_point=Vector2.INF
		_surface.scale=Vector3(span*1.82,1.,span*1.16+4.)
		_surface.position=Vector3(center.x,0,center.y+1.)
		_material.set_shader_parameter("span",span)
		var start:=Vector2i((center/Vector2(1439,719)*Vector2(24,12)-Vector2(.5,.5)).floor())
		if span<=30. and start!=_origin:
			_origin=start
			_material.set_shader_parameter("first_tile",Vector2(start))
			var next:={}
			for k in 4:
				var pos:=start+Vector2i(k%2,k/2)
				var tex:ImageTexture=_textures.get(pos)
				if not tex:tex=TerrainSystem.relief.tile(pos)
				if not tex:tex=_empty
				next[pos]=tex
				_material.set_shader_parameter("a"+str(k),tex)
			_textures=next
		_labels.queue_redraw()
	var mouse:=get_local_mouse_position()
	if mouse==_last_point:return
	_last_point=mouse
	var point:=_ground(mouse)
	_probe.visible=Rect2(Vector2.ZERO,size).has_point(mouse) and Rect2(0,0,1439,719).has_point(point)
	if _probe.visible:
		var info:Dictionary=TerrainSystem.relief.describe(point)
		_probe.text=str(TerrainSystem.TERRAIN_NAMES[info.kind])
		if info.kind not in ["sea","lake","river"]:
			_probe.text+="   ·   pod hladinou mora" if info.meters<0 else "   ·   približne %d m n. m." % info.meters
		_probe.position=Vector2(size.x-_probe.get_minimum_size().x-25,size.y-44)
