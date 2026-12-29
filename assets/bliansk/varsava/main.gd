extends Node3D
var surface_cache={}
var storm=preload("res://storm.gd").new()
var road_path=preload("res://path.gd").new()
var entrance=Vector3(0,3.06,13)
var stairs=0.

var stunned=0.
var cam=Camera3D.new()
var family=[]
var dead=[]
var blocks=[]
var debris=[]
var hands=[]
var shards=[]
var smoke=[]
var route=[]
var house
var street_time=-1.
var street=Node3D.new()
var menu=ColorRect.new()
var look=Vector2.ZERO
var ui=CanvasLayer.new()
var caption=Label.new()
var title=Label.new()
var fade=ColorRect.new()
var blood=Control.new()
var sound={}
var dist=0.
var side=0.
var elapsed=0.
var room=0.
var ending=-1.
var shake=0.
var block=-1
var saved=0
var started=false
var waiting=false
var test="test" in OS.get_cmdline_user_args()
var sim="sim" in OS.get_cmdline_user_args()
var chapters=["Za bránou","Koľajnice","Cez dvor","Horiaci blok","Za tlačiarňou","Posledný priechod"]
var words=["Mama  •  Drž sa brata!","Otec  •  Pozor na sutiny!","Brat  •  Počkaj, pomôžem ti.","Mama  •  Zakry si ústa rukávom.","Otec  •  Popri múre. Už len kúsok.","Brat  •  Vidíš tie stromy? Tam pôjdeme."]
func asset(id):
 var doc=GLTFDocument.new()
 var state=GLTFState.new()
 assert_file(doc.append_from_file("res://"+id+".glb",state))
 var scene=doc.generate_scene(state)
 if id.begins_with("Block") or id in ["House","SM_Ruin","SM_Rubble","SM_Shards"]:
  for item in scene.find_children("*","MeshInstance3D",true,false):
   for j in item.mesh.get_surface_count():
    var m=item.mesh.surface_get_material(j)
    var color=m.resource_name.trim_prefix("MAT_")
    if color not in ["696056","643a26","967859","dfd1b6","c4a880","444449","464c43","92452b","b67d63","807565"]:continue
    var key=color+str(id=="House")
    if not surface_cache.has(key):
     var aged=ShaderMaterial.new();aged.shader=load("res://plaster.gdshader")
     aged.set_shader_parameter("tint",m.albedo_color)
     aged.set_shader_parameter("wood",color in ["643a26","967859"])
     aged.set_shader_parameter("outside",id!="House")
     aged.set_shader_parameter("grain",storm.grain)
     surface_cache[key]=aged
    item.mesh.surface_set_material(j,surface_cache[key])
 return scene
func assert_file(code):
 if code!=OK:push_error(str(code));get_tree().quit(2)
func box(parent,p,size,color):
 var o=MeshInstance3D.new()
 var m=BoxMesh.new();m.size=size
 var mat=StandardMaterial3D.new();mat.albedo_color=Color(color)
 m.material=mat;o.mesh=m;parent.add_child(o);o.position=p
 return o
func actor(id,h):
 var obj=asset(id)
 var pivot=Node3D.new();add_child(pivot);pivot.add_child(obj)
 for m in obj.find_children("*","MeshInstance3D",true,false):
  if "Gear" in m.name:m.hide()
  for k in m.mesh.get_surface_count():
   var mat=m.mesh.surface_get_material(k)
   if mat and "male_suit_tie" in m.name:
    mat.normal_enabled=false
    mat.metallic=0.;mat.roughness=.92;mat.metallic_specular=.14
    mat.cull_mode=BaseMaterial3D.CULL_DISABLED
   if mat and mat.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA:
    mat.transparency=BaseMaterial3D.TRANSPARENCY_DISABLED;mat.metallic=0;mat.roughness=1;mat.metallic_specular=0
    mat.alpha_scissor_threshold=.4
 var a=obj.find_children("*","AnimationPlayer",true,false)[0]
 a.play("Wait");a.pause();a.seek(.04,true)
 obj.scale=Vector3.ONE*h
 obj.rotation.y=PI
 return [pivot,a,obj.find_children("*","Skeleton3D",true,false)[0],obj]
func _ready():
 if record or test:seed(193925)
 add_child(cam);cam.fov=65;cam.near=.04
 var env=Environment.new();cam.environment=env
 env.background_mode=Environment.BG_COLOR;env.background_color=Color("111b2b")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("7891bc");env.ambient_light_energy=.39
 env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED;env.fog_enabled=true;env.fog_light_color=Color("263348");env.fog_density=.021
 var sun=DirectionalLight3D.new();add_child(sun);sun.rotation_degrees=Vector3(-42,-39,0);sun.shadow_enabled=true;sun.directional_shadow_max_distance=19.;sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL;sun.light_color=Color("94bbff");sun.light_energy=.24
 house=asset("House");add_child(house);house.rotation.y=PI;house.position=entrance;add_child(street);street.hide()
 house.add_child(asset("SM_Pokoj"))
 family=[actor("Otec",.963),actor("Mama",1.),actor("Brat",1.)]
 for suffix in ["l","r"]:
  var hand=asset("POV_"+suffix);cam.add_child(hand);hands.append(hand);hand.hide()
  for m in hand.find_children("*","MeshInstance3D",true,false):
   m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   if m.mesh.get_faces().size()<4000:
    m.mesh.surface_get_material(0).albedo_color=Color("82a2b8")
 for j in 3:
  var twin=asset("Fall"+str(3+j))

  var shadow=MeshInstance3D.new();shadow.mesh=PlaneMesh.new();shadow.mesh.size=Vector2(1.05,1.72)
  shadow.material_override=ShaderMaterial.new();shadow.material_override.shader=load("res://shade.gdshader")
  shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  street.add_child(shadow);family[j].append(shadow)
  street.add_child(twin);dead.append(twin)
  twin.position=Vector3(-3+j*3,.22,-17)
  family[j][0].position=entrance+Vector3((j-1)*.65,0,-4.5-abs(j-1)*.52)
  family[j][0].rotation.y=PI
  var contact=shadow.duplicate();add_child(contact);contact.position=family[j][0].position+Vector3.UP*.021
  contact.scale=Vector3(1.,1.,.51);family[j].append(contact)
 for i in 5:blocks.append(asset("Block"+str(i)))
 for i in 20:
  var o=blocks[i%5].duplicate()
  street.add_child(o);route.append(o)
 var opposite=blocks[1].duplicate();house.add_child(opposite)
 opposite.position=Vector3(0,-7,-19);opposite.rotation.y=0
 build_lanes()
 for o in blocks:o.free()
 var road=box(street,Vector3(0,-.17,-1800),Vector3(84,.34,3650),"635c55")
 for sign_x in [-1,1]:
  var start=-25.
  for center in road_path.LANES:
   if road_path.LANES[center]!=sign_x:continue
   pavement(sign_x,start,center-road_path.HALF)
   start=center+road_path.HALF
  pavement(sign_x,start,465.)
  for x in [1.1,2.52]:box(street,Vector3(x*sign_x,-.0115,-1800),Vector3(.062,.025,3650),"373231")
 var rubble=asset("SM_Rubble");var grit=asset("SM_Shards")
 for row in road_path.PILES:
  var o=rubble.duplicate();street.add_child(o);debris.append(o)
  o.position=Vector3(row[1],0,-row[0]);o.scale=Vector3(row[2]/2.52,1.,row[3]/2.)
  if row[1]<0:o.rotation.y=PI
 for j in 6:
  var o=grit.duplicate();street.add_child(o);shards.append(o)
 rubble.free();grit.free()
 for j in 12:
  var puff=Sprite3D.new();street.add_child(puff);puff.texture=load_cloud(j)
  puff.billboard=BaseMaterial3D.BILLBOARD_ENABLED;puff.pixel_size=.115;puff.modulate=Color(.19,.155,.14,.72)
  smoke.append(puff)
 raid()
 add_child(storm);storm.setup(self,road)
 for a in [-1,1]:
  box(house,Vector3(a*.58,1.52,-.092),Vector3(1.,1.43,.04),"342d2a")
 for j in 19:
  var y=3.06-j*.17
  box(self,Vector3(0,y-.095,7.14-j*.31),Vector3(3.35,.19,.319),"624536")
  for a in [-1,1]:
   box(self,Vector3(a*1.41,y+.46,7.14-j*.31),Vector3(.048,.93,.048),"392518")
   box(self,Vector3(a*1.41,y+.92,7.14-j*.31),Vector3(.088,.09,.38),"876549").rotation.x=-.5
 for a in [-1,1]:box(self,Vector3(1.76*a,2.92,4.46),Vector3(.16,5.88,5.76),"57483a")
 box(self,Vector3(0,5.92,4.46),Vector3(3.68,.22,5.76),"473b32")
 box(self,Vector3(0,4.82,1.62),Vector3(3.6,2.22,.19),"473b32")
 box(self,Vector3(0,.012,.75),Vector3(3.5,.024,1.56),"584f47")
 # Return elevation around the stairwell. Leave the existing door opening clear.
 var entry=Node3D.new();entry.name="Courtyard";add_child(entry)
 for sign_x in [-1,1]:
  box(entry,Vector3(5.41*sign_x,7.,1.76),Vector3(7.16,14.,.4),"635044")
  box(entry,Vector3(5.41*sign_x,.44,1.50),Vector3(7.16,.88,.18),"41342f")
  box(entry,Vector3(sign_x*1.80,1.84,1.43),Vector3(.32,3.68,.37),"9d8870")
  for x in [3.47,6.86]:
   for floor_id in 4:
    var at=Vector3(x*sign_x,2.1+floor_id*3.13,1.53)
    box(entry,at,Vector3(1.44,2.12,.14),"261d1a")
    box(entry,at+Vector3(0,0,-.083),Vector3(1.28,1.97,.04),"15171b")
    box(entry,at+Vector3(0,0,-.13),Vector3(.062,1.97,.074),"725c46")
    box(entry,at+Vector3(0,.35,-.13),Vector3(1.32,.08,.08),"725c46")
    box(entry,at+Vector3(0,-1.11,-.13),Vector3(1.62,.12,.34),"87715d")
 box(entry,Vector3(0,9.95,1.76),Vector3(3.66,8.1,.4),"635044")
 for y in [3.79,6.88,10.02,13.23]:
  box(entry,Vector3(0,y,1.36),Vector3(18.,.19,.44),"897464")
 for i in 9:
  box(entry,Vector3((i-4)*.36,4.76,1.46),Vector3(.26,1.52,.25),"594737")
 storm.lamp.position+=entrance;storm.lamp.light_energy=.33;storm.window.position+=entrance
 storm.light(Vector3(0,4.4,5.6),7.,"ffc589",.91)
 add_child(ui)
 var grain=ColorRect.new();ui.add_child(grain);grain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 grain.material=ShaderMaterial.new();grain.material.shader=load("res://grain.gdshader")
 for n in [title,caption]:
  ui.add_child(n);n.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE);n.offset_bottom=95;n.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
  n.add_theme_font_size_override("font_size",32 if n==title else 21)
  n.add_theme_color_override("font_shadow_color",Color.BLACK);n.add_theme_constant_override("shadow_offset_y",2)
 title.position.y=65;caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE);caption.offset_top=-107;caption.offset_bottom=-12
 ui.add_child(blood);blood.hide();blood.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);blood.resized.connect(blood.queue_redraw)
 blood.draw.connect(draw_blood)
 ui.add_child(fade);fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 ui.add_child(menu);menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 menu.color=Color(0.02,0.025,0.036,.89);menu.hide()
 var prompt=Label.new();menu.add_child(prompt);prompt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 prompt.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;prompt.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
 prompt.add_theme_font_size_override("font_size",26)
 prompt.text="PAUZA\n\nEnter / Esc    Pokračovať\nQ    Ukončiť a zahodiť postup"
 for id in [165910,220814,87962,689180,476898,363092,491405,173945,209769,446625]:
  var spatial=id in [165910,220814,173945,446625,491405,363092,209769]
  var a=AudioStreamPlayer3D.new() if spatial else AudioStreamPlayer.new()
  if spatial:a.unit_size=12.;a.max_distance=100.
  add_child(a);a.stream=AudioStreamMP3.load_from_file("res://%s.mp3"%id)
  a.stream.loop=id in [87962,689180,363092,491405];sound[id]=a
 render_state(0.)
 if record:seed(2539)
 if sim:call_deferred("simulate")
 if test:call_deferred("check")
func load_cloud(j):
 var im=Image.create(128,128,false,Image.FORMAT_RGBA8)
 var noise=FastNoiseLite.new();noise.frequency=.041;noise.seed=j
 for x in 128:
  for y in 128:
   var alpha=clampf((1.-Vector2(x-64,y-64).length()/60.)*1.6+noise.get_noise_2d(x,y)*.49,0.,1.)
   im.set_pixel(x,y,Color(1,1,1,alpha*smoothstep(0.,15.,min(min(x,y),min(127-x,127-y)))))
 return ImageTexture.create_from_image(im)
func draw_blood():
 var rng=RandomNumberGenerator.new();rng.seed=25
 for j in 106:
  var uv=Vector2(rng.randf(),rng.randf())
  if ((uv-Vector2(.5,.5))*Vector2(1.45,1)).length()<.49:continue
  var points=PackedVector2Array()
  var r=pow(rng.randf(),4)*17+1
  for i in 18:
   points.append(uv*blood.size+Vector2.from_angle(i*TAU/18.)*Vector2(.87,1.35)*r*rng.randf_range(.62,1.16))
  blood.draw_colored_polygon(points,Color(.19,.012,.007,rng.randf_range(.25,.68)))
func play(id,db,at=null):
 if sound[id] is AudioStreamPlayer3D:sound[id].position=at if at!=null else cam.position+Vector3(0,1,-4)
 if record:print("SFX ",shotframe," ",id," ",db," ",sound[id].pitch_scale)
 sound[id].volume_db=db;sound[id].play()
func _exit_tree():
 for a in sound.values():a.stop()
func pause_game(value):
 fly.stream_paused=value
 menu.visible=value
 for a in sound.values():a.stream_paused=value
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if value or not started else Input.MOUSE_MODE_CAPTURED
func _input(e):
 if menu.visible:
  if e is InputEventKey and e.pressed and not e.echo:
   if e.keycode in [KEY_ESCAPE,KEY_ENTER]:pause_game(false)
   if e.keycode==KEY_Q:shutdown()
  return
 if e is InputEventMouseMotion and room>=6 and ending<0:
  look=(look-e.relative*.002).clamp(Vector2(-1.25,-.85),Vector2(1.25,.85))
  return
 if not e is InputEventKey or not e.pressed or e.echo:return
 if e.keycode==KEY_ENTER:
  if ending>=15:get_tree().reload_current_scene();return
  if not started:started=true;play(87962,-25);Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
  elif waiting:waiting=false;saved+=1
 if e.keycode==KEY_F:storm.quiet=not storm.quiet
 if e.keycode==KEY_ESCAPE:pause_game(true)
func _process(dt):
 if menu.visible:return
 if record:film()
 elif not test and not sim:render_state(dt)
func render_state(dt):
 if menu.visible:return
 if not started:
  cam.position=entrance+Vector3(0,1.08,-1.03);cam.look_at(entrance+Vector3(-.105,.91,0))
  title.text="VARŠAVA    /    25. SEPTEMBER 1939"
  caption.text="Nálety, záblesky, smrť civilistov   ·   F   Stlmiť záblesky     ·     Enter   Začať"
  fade.color=Color(0,0,0,.12);return
 elapsed+=dt
 storm.update(dt,mini(5,int(dist/64)))
 title.text="";fade.color=Color.TRANSPARENT
 if room<6:
  room=minf(5.9,room+dt)
  var t=smoothstep(1.5,3.67,elapsed)
  var punch=exp(-maxf(0.,elapsed-1.6)*6.) if elapsed>=1.6 else 0.
  cam.rotation=Vector3(-.16+.072*t+.058*punch*sin(elapsed*59.),(PI-.101)*(1.-t),-.055*sin(t*PI)+.032*punch)
  var go=elapsed>3.8 and (sim or test or record or Input.is_key_pressed(KEY_W) or Input.get_joy_axis(0,JOY_AXIS_LEFT_Y)<-.3)
  if go:stairs=minf(11.97,stairs+dt*1.94)
  if stairs>2. and not street.visible:
   layout(0);street.show();storm.update(0.,0)
  var z=11.97-stairs
  cam.position=Vector3(0,height_at(z)+1.08,z)
  cam.rotation.x-=.33*smoothstep(2.,5.,stairs)*(1.-smoothstep(9.,11.97,stairs))
  for j in 3:
   var lead=family[j][0]
   var w=smoothstep(.15+j*.76,2.1+j*.68,stairs)
   var pos_z=lerpf(8.5-abs(j-1)*.52,minf(8.5-abs(j-1)*.52,z-[5.1,3.8,2.38][j]),w)
   var lane=lerpf((j-1)*.65,[-.38,.22,.0][j],smoothstep(.2,2.,stairs))
   lead.position=Vector3(lerpf(lane,road_path.family_x(-pos_z,j),smoothstep(9.,11.97,stairs)),height_at(pos_z),pos_z)
   lead.rotation.y=PI*(1.-smoothstep(j*.55,1.24+j*.55,stairs))*(-1 if j==2 else 1)
   family[j][5].position=lead.position+Vector3.UP*.021
   stride_pose(j,go and w>.05 and pos_z<8.5-abs(j-1)*.52)
  caption.text="Mama  •  Od okna! Rýchlo, poď za nami!" if elapsed<3.8 else ("W   Bež za rodinou k dverám" if stairs<3. else "Brat  •  Chyť sa zábradlia!")
  if elapsed>=1.6 and elapsed-dt<1.6:play(165910,-12)
  fade.color=Color(1,.79,.53,(.04 if storm.quiet else .33)*maxf(0,1.-absf(elapsed-1.6)*5.))
  if go and not sound[689180].playing:play(689180,-17)
  if not go:sound[689180].stop()
  if stairs<11.97:return
  house.hide();room=6.;street_time=elapsed
  for a in family:a[0].rotation.y=0;a[5].hide()
 if ending>=0:
  finish(dt);return
 var chapter=mini(5,int(dist/64))
 effects(chapter)
 var axis=Input.get_joy_axis(0,JOY_AXIS_LEFT_Y)
 var forward=1 if test or sim or record or Input.is_key_pressed(KEY_W) or axis<-.3 else (-1 if Input.is_key_pressed(KEY_S) or axis>.3 else 0)
 var walk=forward!=0 and not waiting
 var stick=Vector2(Input.get_joy_axis(0,JOY_AXIS_RIGHT_X),Input.get_joy_axis(0,JOY_AXIS_RIGHT_Y))
 if stick.length()>.19:look=(look-stick*dt*2.).clamp(Vector2(-1.25,-.85),Vector2(1.25,.85))
 var turn=int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A))
 var lateral=Input.get_joy_axis(0,JOY_AXIS_LEFT_X)
 if absf(lateral)>.25:turn=signi(roundi(lateral*4))
 stunned=maxf(0.,stunned-dt)
 walk=walk and stunned<=0.
 var previous_dist=dist
 var obstacle=false
 var reason=""
 if walk:
  var steps=maxi(1,ceili(dt/.025))
  for step in steps:
   var lateral_x=side+turn*3.35*dt/steps
   if contact(lateral_x,dist)=="":side=lateral_x
   var target=clampf(dist+2.25*forward*dt/steps,0.,384.)
   reason=contact(side,target)
   if reason!="":obstacle=true;break
   dist=target
   for fork in road_path.forks:
    if dist<fork-17. and dist>fork-22. and absf(side)>.65:road_path.forks[fork]=signf(side)
 walk=walk and (dt==0. or dist!=previous_dist)
 if walk and not obstacle and not sound[689180].playing:play(689180,-17)
 if not walk or obstacle:sound[689180].stop()
 shake=maxf(0.,shake-dt*1.9)
 var stride=TAU*dist/1.26
 var sway=.014*sin(stride)
 cam.position=Vector3(side+.034*sin(stride),1.105+.029*sin(2.*stride-.8),-dist)+Vector3(randf()-.5,randf()-.5,0)*shake*(.012 if storm.quiet else .082)
 cam.rotation=Vector3(-.050+shake*.053+.009*sin(stride*2.)+.012*sin(elapsed*2.),sway+.21*atan2(side-path_x(dist+4.),3.8),shake*sin(elapsed*60.)*(.012 if storm.quiet else .046)-sway)
 cam.rotation+=Vector3(look.y,look.x,0)
 fade.color=Color(1,.74,.43,shake*shake*(.025 if storm.quiet else .117))

 swing_arms(stride,walk and not obstacle,dt)
 if block!=int(dist/16):layout(int(dist/16))
 for j in 12:
  smoke[j].position.y=3.65+j%4*2.7+sin(elapsed*.8+j)*1.3
  smoke[j].position.x=(-1 if j%2 else 1)*(5.4+j%4*.71)+sin(elapsed*.65+j)*1.82
 for j in 3:
  var person=family[j]
  var z=dist+[5.1,3.8,2.38][j]
  var dx=path_x(z)
  var x=road_path.family_x(z,j)
  person[0].position=Vector3(x,0,-z)
  person[0].rotation.y=street_yaw(z,j)
  person[4].position=Vector3(x,.007,-z)
  stride_pose(j,walk and not obstacle,true)
 caption.text="%s     ·     %d m     ·     W / S   Vpred a späť      A / D   Do strán"%[chapters[chapter],384-dist]
 if fmod(dist,64.)<30:caption.text=words[chapter]
 if obstacle:caption.text=reason+"    ·    Obíď prekážku cez A alebo D"
 if absf(side)>5.2:caption.text="Otec  •  Tadiaľ sa nedostaneme! Späť na koľajnice.   "+("W + A" if side>0 else "W + D")
 if stunned>0.:caption.text="Otec  •  K zemi!"
 if dist>=384:
  ending=0.;fly.stop();storm.blast(Vector3(-3.7,1.3,-395));sound[491405].stop();sound[173945].stop();sound[363092].volume_db=-29;sound[689180].stop();sound[87962].stop();play(165910,-5,Vector3(-3.7,1.3,-395));play(220814,-12,Vector3(3.,1.5,-390));finish(0.)
func height_at(z):return clampf((z-1.56)*.17/.31,0.,3.06)
func contact(x,z):
 var hit=road_path.hit(x,z)
 if hit!="":return hit
 for a in family:
  if Vector2(x-a[0].position.x,z+a[0].position.z).length()<.58:return "Rodina"
 for row in storm.flashes:
  if row[5]<1.4 and Vector2(x-row[0].position.x,z+row[0].position.z).length()<2.45:return "Výbuch"
 return ""
var lanes={}
var flagstones=ShaderMaterial.new()
func pavement(dir,a,b):
 var walk=box(street,Vector3(8.*dir,.09,-(a+b)*.5),Vector3(5.,.18,b-a),"5b5550")
 walk.material_override=flagstones
func build_lanes():
 flagstones.shader=load("res://sidewalk.gdshader")
 flagstones.set_shader_parameter("grain",storm.grain)
 var rubble=asset("SM_Rubble")
 for center in road_path.LANES:
  var dir=road_path.LANES[center]
  var lane=Node3D.new()
  street.add_child(lane);lanes[center]=lane
  lane.position.z=-center
  for edge in [-1,1]:
   box(lane,Vector3(dir*25.,.09,edge*7.),Vector3(29.,.18,2.),"514945").material_override=flagstones
   for k in 2:
    var face=blocks[posmod(center/16+edge+k,5)].duplicate()
    lane.add_child(face)
    face.position=Vector3(dir*(17.+16*k),0,edge*8.1)
    face.rotation.y=PI if edge==1 else 0.
  for i in 3:
   var heap=rubble.duplicate()
   lane.add_child(heap)
   heap.rotation.y=dir*PI/2
   heap.scale=Vector3(.82,1.+.45*((i+center)%3),.75)
   heap.position=Vector3(dir*13.,0,(i-1)*4.)
  var glow=OmniLight3D.new()
  lane.add_child(glow);glow.position=Vector3(dir*18.,3.,1.)
  glow.light_color=Color("ff863b");glow.omni_range=15.;glow.light_energy=4.
  var flame=storm.sheet(glow,Vector2(4,7),2.)
  flame.position.y=.35
  var haze=Sprite3D.new()
  lane.add_child(haze);haze.texture=load_cloud(2);haze.billboard=BaseMaterial3D.BILLBOARD_ENABLED
  haze.position=Vector3(dir*19.,6.,0);haze.pixel_size=.087;haze.modulate=Color(.19,.155,.14,.72)
 rubble.free()
func layout(n):
 block=n
 for center in lanes:lanes[center].visible=absi(n*16-center)<=128
 for j in 20:
  var idx=n-1+j/2
  var dir=1 if j%2 else -1
  var slot=posmod(2*idx+j%2,route.size())
  var depth=40. if road_path.LANES.get(idx*16)==dir else 8.4+sin(idx*.75)*1.5
  route[slot].position=Vector3(dir*depth,0,-idx*16.)
  route[slot].rotation.y=-dir*PI/2
 for j in 6:
  shards[j].position.z=-(n+j)*16.
  shards[j].rotation.y=PI if (n+j)%2 else 0.
 for j in 12:
  smoke[j].position=Vector3((-1 if j%2 else 1)*7,7,-(int(n/4.)*64+32+j/4*64))
 for j in 3:
  var d=(floori(n/8.)*128.+43+j*7)
  dead[j].visible=d<370
  dead[j].position=Vector3(-4.92 if j!=1 else 4.94,.013,-d)
func finish(dt):
 swing_arms(TAU*dist/1.26,false,dt)
 var before=ending;ending+=dt
 if before<2.4 and ending>=2.4:play(476898,-10)
 if ending>.35:blood.show()
 for j in 3:
  var person=family[j]
  var a=person[1]
  if a.assigned_animation!="Fall":
   a.play("Fall");a.pause()
  a.seek(minf(ending,a.current_animation_length),true)
  var sk=person[2]
  var centre=sk.global_transform*sk.get_bone_global_pose(sk.find_bone("pelvis")).origin
  var contact_shadow=person[4]
  contact_shadow.position=Vector3(centre.x,.009,centre.z)
  contact_shadow.scale.z=lerpf(.72,1.52,smoothstep(.22,1.,ending))
  if ending>1. and not person[0].has_meta("hit"):
   person[0].set_meta("hit",true)
   var pool=MeshInstance3D.new();pool.mesh=PlaneMesh.new();pool.mesh.size=Vector2(1.05,.78)
   pool.material_override=ShaderMaterial.new();pool.material_override.shader=load("res://stain.gdshader")
   street.add_child(pool);pool.position=contact_shadow.position+Vector3(.08,.002,-.27);pool.rotation.y=j
 var t=smoothstep(0.,2.8,ending)
 cam.position=Vector3(0,1.13-.55*t+.01*sin(ending*12),-384.-t)
 cam.rotation=Vector3(-.24*t,.02*sin(ending*3),-.13*t)
 fade.color=Color(.06,.04,.04,1.-smoothstep(.08,.55,ending)) if storm.quiet and ending<2 else Color(1,.87,.61,1.-smoothstep(.08,.55,ending)) if ending<2 else Color(0,0,0,smoothstep(11.,15.,ending))
 caption.text="Mama?   Ocko?   Braček?" if ending>3 and ending<9 else ""
 if ending>=15:
  blood.hide();fade.color=Color.TRANSPARENT;cam.cull_mask=0;cam.environment.background_color=Color.BLACK
  title.text="VARŠAVA    /    25. SEPTEMBER 1939";caption.text="Enter   Znova     ·     Esc   Pauza"
func check():
 for dims in [Vector2i(1280,720),Vector2i(1280,800),Vector2i(3440,1440)]:
  get_window().size=dims
  for frame in 4:await RenderingServer.frame_post_draw
  var view=get_viewport().get_visible_rect().size
  var img=get_viewport().get_texture().get_image()
  var ok=img.get_size()==dims and fade.size.is_equal_approx(view) and blood.size.is_equal_approx(view) and ui.get_child(0).size.is_equal_approx(view) and absf(title.size.x-view.x)<1 and absf(caption.size.x-view.x)<1 and absf(caption.position.y-view.y+107)<1
  print("VIEW ",dims," ",view," ",ok)
  if not ok:get_tree().quit(4);return
  img.save_png(ProjectSettings.globalize_path("res://../shots/%dx%d.png"%[dims.x,dims.y]))
 get_window().size=Vector2i(1280,720)
 seed(193925)
 for step in [0,1,10,8,2,3,11,6,7,9,15,16,4,12,14,13,5]:
  if step==1:started=true;elapsed=3.73;room=4.2
  if step==10:stairs=4.2;elapsed=5.
  if step==11:dist=26.;side=path_x(dist+.8)
  if step==8:stairs=6.;elapsed=6.
  if step==2:stairs=11.97;elapsed=4.;room=5.;cam.position.z=-4.5;render_state(.016);dist=2.91;elapsed+=1.
  if step==3:dist=38.;side=path_x(38.8);storm.delay=0.;storm.wave=3
  if step==6:dist=38.61;side=path_x(dist+.8)
  if step==7:dist=40.37;side=path_x(dist+.8);storm.update(.45,0)
  if step==9:elapsed=14.;look=Vector2(0,.35)
  if step in [15,16]:
   dist=90.2 if step==15 else 92.4
   side=path_x(dist);look=Vector2(-.16,-.12);storm.delay=10.;stunned=0.
  if step==4:look=Vector2.ZERO;dist=384.;storm.update(6.,5)
  if step==5:render_state(5.)
  render_state(.14 if step==3 else .016)
  if step==4:render_state(.42)
  if step==12:render_state(.21)
  if step==14:render_state(.13)
  if step==13:render_state(.434)
  if step in [2,3,6,7,9,15,16]:caption.text=""
  for frame in 2:await RenderingServer.frame_post_draw
  get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../shots/%d.png"%step))
 print("DONE ",dist," ",ending)
 shutdown()
func simulate():
 started=true
 var steps=0
 var stops=0
 while ending<0 and steps<21000:
  side=path_x(dist)
  if room>=6:
   for j in 3:
    var z=dist+[5.1,3.8,2.38][j]
    if road_path.hit(road_path.family_x(z,j),z,.23)!="":
     print("BLOCKED ",z," ",j," ",road_path.hit(road_path.family_x(z,j),z,.23));get_tree().quit(4);return
  render_state(.1)
  steps+=1
  # Flush audio commands regularly during the accelerated playthrough.
  if steps%100==0:await get_tree().process_frame
 print("ROUTE ",dist," gates ",stops," time ",steps*.1)
 if ending<0:get_tree().quit(4);return
 for i in 160:finish(.1)
 print("END ",ending," crying ",sound[476898].playing)
 shutdown()
func shutdown():
 set_process(false)
 set_process_input(false)
 for player in sound.values():
  player.stop()
  player.queue_free()
 fly.stop()
 sound.clear()
 await get_tree().create_timer(.25).timeout
 get_tree().quit()
var plane=Node3D.new()
var fly=AudioStreamPlayer3D.new()
func raid():
 street.add_child(plane);plane.add_child(asset("SM_Bomber"));plane.rotation.y=-PI/2
 plane.add_child(fly);fly.stream=AudioStreamWAV.load_from_file("res://motor.wav")
 fly.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD;fly.stream.loop_end=fly.stream.get_length()*fly.stream.mix_rate
 fly.volume_db=-6.;fly.max_distance=184.;fly.unit_size=43.;fly.doppler_tracking=AudioStreamPlayer3D.DOPPLER_TRACKING_IDLE_STEP
func effects(n):
 if not fly.playing:fly.play()
 plane.position=Vector3((fmod(elapsed,36.)-14.)*27.,23,-dist-56.)
 cam.environment.fog_density=[.024,.028,.023,.042,.032,.018][n]

func path_x(z):return road_path.path(z)
# Calibrate against the actual exported ankle travel. Each descent step spans two treads.
const TRAVEL=[.370,.369,.328]
const ANKLE=[.109,.099,.065]
const PLANTS=preload("res://plants.gd").TRACKS
func street_yaw(d,j):
 return -atan((path_x(d+.25)-path_x(d-.25))*2.+.046*cos(.48*d+j))
func street_plant(j,d,cycle,u,half):
 # Reconstruct the strike from the travelled distance, even on reverse or a skipped frame.
 var track=PLANTS[j*2+int(u>=.5)]
 var strike=d-half*cycle
 var t=minf(half,.25)
 var frame=t*100.
 var i=mini(24,floori(frame))
 var local=track[i].lerp(track[i+1],frame-i)
 var anchor=Vector3(road_path.family_x(strike,j),.002,-strike)
 anchor+=Vector3(track[0].x,0,track[0].z).rotated(Vector3.UP,street_yaw(strike,j))
 var sample=strike+t*cycle
 var origin=Vector3(road_path.family_x(sample,j),0,-sample)
 var offset=(anchor-origin).rotated(Vector3.UP,-street_yaw(sample,j))-local
 return offset*(1.-smoothstep(.25,.49,half))*smoothstep(0.,2.,d)*(1.-smoothstep(382.,384.,d))
func stride_pose(j,run,on_street=false):
 var person=family[j]
 var pivot=person[0]
 var body=person[3]
 body.position=Vector3.ZERO
 var z=pivot.position.z
 var cycle=TRAVEL[j]*4.
 var start=7.14+[.218,.218,.167][j]
 var landing=1.56
 var phase=(start-maxf(z,landing))/1.24+maxf(0.,landing-z)/cycle
 phase+=.000001
 pose(person,phase,run)
 if not run:return
 var u=fposmod(phase,1.)
 var half=fposmod(u,.5)
 if on_street:
  body.position=street_plant(j,-z,cycle,u,half)
  return
 var sk=person[2]
 var bone=sk.find_bone("foot_l" if u<.5 else "foot_r")
 var foot=sk.global_transform*sk.get_bone_global_pose(bone).origin
 var down=clampf((z-1.1)/.46,0.,1.)
 var reach=lerpf(cycle,1.24,down)
 # Keep the planted ankle at a fixed depth, easing back during flight.
 var advance=minf(half,.25)
 var depth=-[.218,.218,.167][j]+advance*reach
 var correction=depth-(pivot.to_local(foot)).z
 if half>.25:correction=(reach-cycle)*.25
 var release=1.-smoothstep(.25,.48,half)
 body.position.z=correction*release
 if z>0.:
  var plant_z=z+half*reach-[.218,.218,.167][j]
  var tread=roundi((7.14-plant_z)/.31)
  var level=clampf(3.06-tread*.17,0.,3.06)
  var next_level=clampf(3.06-(tread+2)*.17,0.,3.06)
  var surface=lerpf(level,next_level,smoothstep(.25,.5,half))
  if z<1.53:surface=.024*smoothstep(0.,.25,z)*(1.-smoothstep(1.34,1.53,z))
  var lift=surface-pivot.position.y
  if half<=.25:lift+=ANKLE[j]-(foot.y-pivot.position.y)
  body.position.y=lift
func pose(person,phase,run):
 var a=person[1]
 var clip="Run" if run else "Wait"
 if a.assigned_animation!=clip:
  a.play(clip);a.pause()
 if run:
  a.seek((1.+fposmod(phase,1.)*20.)/30.,true)
 else:
  var actor_index=family.find(person)
  var clock=elapsed*[.97,1.04,1.21][actor_index]+[.0,.91,1.63][actor_index]
  a.seek(fposmod(clock,3.),true)
var arm_drive=0.
func swing_arms(stride,run,dt):
 # Keep the transition reversible. The mesh stays live below the camera until settled.
 var duration=.20 if run else .28
 arm_drive=move_toward(arm_drive,1. if run else 0.,dt/duration)
 var weight=smoothstep(0.,1.,arm_drive)
 for j in 2:
  var hand=hands[j]
  hand.visible=arm_drive>0.
  hand.scale=Vector3.ONE*.85
  var direction=-1. if j==0 else 1.
  var rise=.5+.5*direction*sin(stride-.6)
  var rest=Vector3(direction*.215,-.48,-.205)
  var pump=Vector3(direction*(.239-.022*rise),-.373+.199*rise+.012*sin(stride*2.),-.16-.17*rise)
  hand.position=rest.lerp(pump,weight)
  hand.rotation=Vector3(-.68,PI+direction*.082,direction*-.14).lerp(Vector3(-.21-.32*rise,PI+direction*.082,direction*(-.22-.26*rise)),weight)
var record="film" in OS.get_cmdline_user_args()
const FPS=20
const CUT=6*FPS
const END_FRAME=12*FPS
var shotframe=0
func film():
 if shotframe>=END_FRAME-6:
  if shotframe==END_FRAME-6:
   for player in sound.values():
    player.stop()
    player.queue_free()
   sound.clear()
   fly.stop()
  fade.color=Color.BLACK
  shotframe+=1
  if shotframe==END_FRAME:
   # The headless dummy mixer runs in wall time even with accelerated physics.
   if DisplayServer.get_name()=="headless" and AudioServer.get_driver_name()=="Dummy":OS.delay_msec(500)
   print("DONE FILM ",shotframe," ",ending)
   get_tree().quit()
  return
 var f=shotframe
 if f==0:
  started=true;stairs=11.97;elapsed=11.4
  storm.wave=1;storm.delay=.5
  play(87962,-25)
 if f==CUT:
  dist=382.4;stunned=0.;storm.delay=10.
  for row in storm.flashes:row[5]=6.
 if f<CUT:
  look.y=.31*sin(PI*f/CUT)
 render_state(1./FPS)
 if ending<0:caption.text=""
 if abs(f-CUT)<7:fade.color=Color(0,0,0,1.-smoothstep(0.,7.,absf(f-CUT)))
 if f>=END_FRAME-18:
  var opacity=smoothstep(float(END_FRAME-18),float(END_FRAME-6),float(f))
  fade.color=Color(0,0,0,opacity)
  AudioServer.set_bus_volume_db(0,-38.*opacity*opacity)
 if f%20==0:print("FRAME ",f," ",dist," ",ending," plane ",fly.playing)
 shotframe+=1
