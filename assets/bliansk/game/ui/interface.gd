extends Control
const T=preload("tokens.gd")
signal game_event(action,payload)
var game
var cfg=ConfigFile.new()
var opt={"Štýl UI":0,"Mierka":100,"Jas":100,"FOV":60,"Tiene":1,"Hmla":1,"Dážď":0,"LOD":100,"FPS":0,"V-Sync":1,"Celá obrazovka":0,"Rozlíšenie":0,"Hlasitosť":65,"Stíšiť na pozadí":1,"Myš":100,"Deadzone":20,"Držať skener":0,"Kontrast":0,"Obmedziť pohyb":0,"Okraj":32,"HUD":0,"Tvary":1,"Titulky":1}
var keys=T.DEFAULT.duplicate()
var mode=""
var tab=0
var page=0
var sel=0
var origin="home"
var atlas
var street
var thumbnails={}
func picture(file):
 var image=Image.new()
 if image.load_png_from_buffer(FileAccess.get_file_as_bytes(file))!=OK:return null
 return ImageTexture.create_from_image(image)
func thumb(file):
 if not thumbnails.has(file):thumbnails[file]=picture(file)
 return thumbnails[file]
var confirm=""
var rebind=-1
var scan=false
var debug=false
var hint=""
var timer=0.
var age=0.
var zoom=1.
var waypoint=Vector2.INF
var layers=[true,false,false,true,true,false,true,false]
var balance=0
var bag=[]
var equipped="Prázdne ruky"
var font=ThemeDB.fallback_font
var accent=T.ORANGE
var ink=T.WHITE
var steel=T.BLUE
var bg=Color.BLACK
var v
var edge
var rain=ColorRect.new()
var pin
var player=AudioStreamPlayer.new()
var areas=[]
var map_rect=Rect2()
var last=[]
var delta_text=""
var paid_distance=0.
var immunity=0.
var health=1.
var stamina=1.
var status=1.
var heat=0
var vehicle={}
var current_shot
var view=Camera3D.new()
var wet=[]
var pad=false
var focus_anchor=Button.new()
const sizes=[Vector2i(1280,720),Vector2i(1920,1080),Vector2i(2560,1440),Vector2i(3440,1440)]
const groups=["Obraz","Zvuk","Ovládanie","Prístupnosť"]
func _ready():
 process_mode=Node.PROCESS_MODE_ALWAYS
 mouse_filter=MOUSE_FILTER_IGNORE
 game.add_child(view)
 view.position=Vector3(-1246,5.91,-3116)
 view.look_at(Vector3(-1242,5.7,-3123))
 view.fov=60
 view.environment=game.sky_env
 atlas=picture("res://ui/atlas.png")
 street=picture("res://ui/street.png")
 add_child(player)
 rain.mouse_filter=MOUSE_FILTER_IGNORE
 rain.material=ShaderMaterial.new()
 rain.material.shader=load("res://ui/rain.gdshader")
 rain.show_behind_parent=true
 add_child(rain)
 rain.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
 var image=Image.new()
 image.load_svg_from_string(FileAccess.get_file_as_string("res://ui/pin.svg"))
 pin=ImageTexture.create_from_image(image)
 add_child(focus_anchor)
 focus_anchor.mouse_filter=MOUSE_FILTER_IGNORE
 focus_anchor.modulate.a=0
 focus_anchor.focus_neighbor_bottom=NodePath(".")
 focus_anchor.focus_neighbor_top=NodePath(".")
 focus_anchor.grab_focus()
 for o in game.find_children("*","MeshInstance3D",true,false):
  if not o.mesh:continue
  for i in o.mesh.get_surface_count():
   var mat=o.mesh.surface_get_material(i)
   if mat is StandardMaterial3D and "asphalt" in mat.resource_name.to_lower() and mat not in wet:wet.append(mat)
 if cfg.load(T.CFG)==OK:
  for k in opt:opt[k]=cfg.get_value("ui",k,opt[k])
  keys=cfg.get_value("ui","keys",keys)
  if DisplayServer.get_name()!="headless":
   get_window().mode=Window.MODE_FULLSCREEN if opt["Celá obrazovka"] else Window.MODE_WINDOWED
   get_window().size=sizes[opt["Rozlíšenie"]]
   DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if opt["V-Sync"] else DisplayServer.VSYNC_DISABLED)
 game_event.connect(receive)
 apply(false)
 change("home")
func receive(action,data):
 match action:
  "money":
   balance+=data
   delta_text=("+" if data>=0 else "−")+eur(abs(data))
   notify("Zmena zostatku")
  "vehicle":vehicle=data
  "heat":heat=data
  "health":
   health=clampf(data,0.,1.)
   if health<=0:change("out")
  "status":status=data
  "stamina":stamina=data
 queue_redraw()
func apply(save=true):
 var alt=opt["Štýl UI"]==1
 theme=load("res://ui/"+("kiroshi" if alt else "bliansk")+"_theme.tres")
 accent=Color("#fcee0a") if alt else T.ORANGE
 steel=Color("#00f0ff") if alt else T.BLUE
 ink=theme.get_color("font_color","Label")
 rain.visible=opt["Dážď"]==1
 bg=Color(Color("#0c0f14" if alt else "#111316"),.96 if opt["Kontrast"] else (.86 if rain.visible else .78))
 for m in wet:
  m.roughness=.17 if rain.visible else 1.
  m.metallic=.28 if rain.visible else 1.
  m.albedo_color=Color(.57,.63,.69) if rain.visible else Color.WHITE
 game.cam.fov=opt.FOV
 game.detail=opt.LOD*.01
 game.last36=Vector3.INF
 game.sensitivity=opt["Myš"]*.01
 game.solar.shadow_enabled=opt["Tiene"]==1
 game.sky_env.fog_enabled=opt["Hmla"]==1
 game.sky_env.fog_density=.005 if rain.visible else .0018
 game.sky_env.tonemap_exposure=opt.Jas*.01
 Engine.max_fps=opt.FPS
 AudioServer.set_bus_volume_db(0,linear_to_db(opt["Hlasitosť"]*.01))
 for i in keys.size():
  var a=T.KEYS[i]
  if not InputMap.has_action(a):InputMap.add_action(a)
  InputMap.action_erase_events(a)
  var e=InputEventKey.new()
  e.keycode=keys[i]
  InputMap.action_add_event(a,e)
  if i<4:
   var stick=InputEventJoypadMotion.new()
   stick.axis=i/2
   stick.axis_value=-1 if i%2==0 else 1
   InputMap.action_add_event(a,stick)
   InputMap.action_set_deadzone(a,opt.Deadzone*.01)
 if save:
  for k in opt:cfg.set_value("ui",k,opt[k])
  cfg.set_value("ui","keys",keys)
  if cfg.save(T.CFG)!=OK:notify("Chyba zápisu nastavení")
 queue_redraw()
var quitting72=false
func stop_audio72():
 player.stop()
 player.stream=null

func _exit_tree():
 if is_instance_valid(player):stop_audio72()

func quit72():
 if quitting72:return
 quitting72=true
 stop_audio72()
 for tick in 3:await get_tree().process_frame
 await get_tree().create_timer(.35,true,false,true).timeout
 get_tree().quit()

func tone(freq):
 if quitting72:return
 player.stop()
 var wav=AudioStreamWAV.new()
 wav.mix_rate=16000
 var samples=PackedByteArray()
 for i in 800:samples.append(int(26*sin(i*TAU*freq/16000)*(1-i/800.))&255)
 wav.data=samples
 player.stream=wav
 player.play()
func notify(s):
 hint=s
 timer=3.
 tone(440 if "Chyba" in s else 760)
 queue_redraw()
func change(next):
 mode=next
 sel=0
 confirm=""
 rebind=-1
 view.current=mode=="home"
 if not view.current:game.cam.current=true
 game.active=mode in ["street","wheel","phone"]
 get_tree().paused=not game.active and mode!="home"
 Engine.time_scale=.18 if mode=="wheel" else 1.
 Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if game.active and mode!="phone" else Input.MOUSE_MODE_VISIBLE
 if not opt["Obmedziť pohyb"]:
  modulate.a=.72
  create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_ignore_time_scale(true).tween_property(self,"modulate:a",1.,.14)
 queue_redraw()
func _notification(what):
 if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_FOCUS_IN] and opt["Stíšiť na pozadí"]:AudioServer.set_bus_mute(0,what==NOTIFICATION_APPLICATION_FOCUS_OUT)
func in_house():return game.pos.x> -1241.8 and game.pos.x< -1227 and abs(game.pos.z+3122)<10
func _process(dt):
 if not game:return
 rain.visible=opt["Dážď"]==1 and not in_house()
 if game.active:age+=dt
 if timer>0:
  timer-=dt
  if timer<=0:delta_text="";queue_redraw()
 if game.door_requested and game.pos.distance_to(game.door36.position)>2.35:game.door_requested=false
 if mode=="home" and not opt["Obmedziť pohyb"]:view.rotation.y+=sin(Time.get_ticks_msec()*.00033)*dt*.006
 var signature=[game.pos,game.yaw,game.dark,game.loaded36.size(),game.pending37.size(),int(age),timer>0]
 if signature!=last or scan or debug:
  last=signature
  queue_redraw()
func eur(c):return "%d,%02d €"%[int(c/100),int(c)%100]
func city():return Vector2(game.pos.x+12250,5200-game.pos.z)
func zone():return T.ZONES[1 if city().x<9800 else (2 if city().x>17000 else 0)]
func near_door():return game.pos.distance_to(game.door36.position)<2.05
func near_light():return (game.pos+Vector3.UP*1.5).distance_to(game.get_node("Sconce37").position)<2.25
func use():
 if near_door() and (not game.door_requested or not near_light()):
  game.door_requested=not game.door_requested
  notify("Dvere • "+("otvorené" if game.door_requested else "zatvorené"))
 elif near_light():
  var l=game.get_node("Sconce37")
  l.visible=not l.visible
  notify("Svetlo • "+("zapnuté" if l.visible else "vypnuté"))
var save_prefix="user://koridor43_"
func slot(i):return save_prefix+str(i)+".cfg"
func readslot(i):
 var f=ConfigFile.new()
 if f.load(slot(i))!=OK:return {}
 return f.get_value("game","state",{})
func store_slot(i):

 var f=ConfigFile.new()
 f.set_value("game","state",{"manual":drive.manual,"speed":drive.speed,"heading":game.patrol.rotation.y,"steering":drive.steering,"stamina":stamina,"status":status,"heat":heat,"equipped":equipped,"travel":game.travel,"health":health,"meters":paid_distance,"riding":riding,"parked":parked,"side":side,"elapsed":game.elapsed,"car":game.patrol.position,"stop":stop_time,"angle":door.rotation.y if door else 0.,"lamp":headlamp!=null and headlamp.visible,"beacon":beacon!=null and beacon.visible,"p":game.pos,"yaw":game.yaw,"idx":game.idx,"t":age,"night":game.dark,"rain":opt["Dážď"],"cash":balance,"bag":bag,"zone":zone(),"light":game.get_node("Sconce37").visible,"door":game.door_requested,"point":waypoint})
 if f.save(slot(i))!=OK:notify("Chyba zápisu");return
 if current_shot:current_shot.save_png(slot(i)+".png");thumbnails.erase(slot(i)+".png")
 confirm=""
 notify("Pozícia uložená")
func restore(i):
 var d=readslot(i)
 if d.is_empty():notify("Prázdny slot");return
 reset_vehicle()
 drive.manual=d.get("manual",false)
 drive.speed=d.get("speed",0.)
 drive.steering=d.get("steering",0.)
 game.patrol.rotation.y=d.get("heading",0.)
 stamina=d.get("stamina",1.)
 status=d.get("status",1.)
 heat=d.get("heat",0)
 equipped=d.get("equipped","Prázdne ruky")
 game.travel=d.get("travel",0.)
 health=clampf(d.get("health",1.),0.,1.)
 paid_distance=d.get("meters",0.)
 immunity=1.
 game.elapsed=d.get("elapsed",0.)
 game.patrol.position=d.get("car",Vector3(-1253,4.264,-3122))
 game.pos=d.get("p",game.pos)
 game.yaw=d.get("yaw",game.yaw)
 game.facing=d.get("yaw",game.yaw)
 game.idx=d.get("idx",game.idx)
 game.moving=false
 game.stream36(d.get("p",game.pos))
 game.pose(false)
 game.night(d.get("night",false))
 game.door_requested=d.get("door",false)
 game.open36(game.pos,1.)
 game.get_node("Sconce37").visible=d.get("light",false)
 age=d.get("t",0.)
 balance=d.get("cash",0)
 bag=d.get("bag",[])
 waypoint=d.get("point",Vector2.INF)
 opt["Dážď"]=d.get("rain",0)
 apply(false)
 side=d.get("side",1)
 parked=d.get("parked",false)
 riding=d.get("riding",false)
 stop_time=d.get("stop",0.)
 door=game.patrol.find_child("DoorL" if side==1 else "DoorR",true,false)
 door.rotation.y=d.get("angle",0.)
 game.avatar.visible=not riding
 car_step(0.)
 headlamp.visible=d.get("lamp",false)
 beacon.visible=d.get("beacon",false)
 car_step(0.)
 change("street" if health>0 else "out")

func reset_vehicle():
 drive.manual=false
 drive.speed=0.
 drive.steering=0.
 game.patrol.rotation.y=0.
 game.elapsed=0.
 game.patrol.position=Vector3(-1253,4.264,-3122)
 for w in game.wheels:w.rotation.y=0.
 if door:door.rotation.y=0.
 if beacon:beacon.visible=false
 if headlamp:headlamp.visible=false
 parked=false
 riding=false
 vehicle={}
 stop_time=0.
 game.avatar.visible=true
 game.arm.spring_length=sqrt(12.8)
 game.moving=false

func on_foot(dt,meters):
 immunity=maxf(0.,immunity-dt)
 if not drive.manual and immunity<=0 and not parked and (not door or abs(door.rotation.y)<.01) and game.pos.distance_to(game.patrol.position)<1.9 and abs(cos(game.elapsed*.14))>.16:
  immunity=2.
  game_event.emit("health",health-.5)
  if health<=0:return
  notify("Zrážka so SUV   −50 %")
 paid_distance+=meters
 if paid_distance>=50.:
  paid_distance-=50.
  game_event.emit("money",250)
  notify("Obchôdzka 50 m   +2,50 €")

func settings():
 return [opt.keys().slice(0,12),["Hlasitosť","Stíšiť na pozadí","Hudba","Efekty","Dialógy","Rádio","Prostredie"],["Myš","Deadzone","Držať skener","Vľavo","Vpravo","Dopredu","Dozadu","Interakcia","Skener","Telefón","Vozidlo","Čln","Menu","Reset"],["Kontrast","Obmedziť pohyb","Okraj","HUD","Tvary","Titulky","Trasenie kamery"]][page]
func adjust(dir):
 var name43=settings()[sel]
 if name43=="Reset":keys=T.DEFAULT.duplicate()
 elif page==2 and sel in range(3,10):rebind=sel-3
 elif name43 in opt:
  var bounds={"Mierka":[80,150,10],"FOV":[50,90,5],"Jas":[60,140,10],"LOD":[70,130,10],"FPS":[0,180,30],"Hlasitosť":[0,100,5],"Rozlíšenie":[0,3,1],"Myš":[20,200,10],"Deadzone":[5,60,5],"Okraj":[16,72,8],"HUD":[0,2,1]}.get(name43,[0,1,1])
  var a=opt[name43]+dir*bounds[2]
  opt[name43]=bounds[0] if a>bounds[1] else (bounds[1] if a<bounds[0] else a)

  if name43=="Rozlíšenie":get_window().size=sizes[opt[name43]]
  if name43=="Celá obrazovka":get_window().mode=Window.MODE_FULLSCREEN if opt[name43] else Window.MODE_WINDOWED
  if name43=="V-Sync":DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if opt[name43] else DisplayServer.VSYNC_DISABLED)
 else:notify(T.DEV);return
 apply()
func rows():
 match mode:
  "home":return ["Pokračovať","Nová hra","Načítať","Nastavenia","Kredity","Ukončiť",T.THEMES[opt["Štýl UI"]]]
  "map":return T.LAYERS
  "settings":return settings()
  "save","load":return ["01","02","03"]
  "phone":return ["Správy","Kontakty","Služby","Vozidlo","Mapa"]
  "shop":return ["Káva    2,50 €","Voda    1,20 €"]
  "wheel":return ["Prázdne ruky","Skener"]+game.kit.groups+bag
  "out":return ["Zotaviť sa pri dome č. 24"]
  "other":return [str(bag) if bag.size() else "Prázdny slot",eur(balance),"Dom č. 24  /  Preskúmaj izbu",T.ZONES[0],"%.1f km   /   %d min"%[game.travel/1000.,age/60]][tab-1 if tab in range(1,6) else 0].split("|") if tab!=4 else T.ZONES
  "credits":return ["Projekt-47   /   Błiańsk","Giovanni   ·   Astra   ·   Kim","Späť"]
 return []
func pause_tab(i):
 tab=wrapi(i,0,T.TABS.size())
 origin="map"
 page=0
 change(["map","other","other","other","other","other","save","load","settings","home"][tab])
func back():
 if mode=="out":return
 if confirm!="":confirm="";queue_redraw();return
 if mode in ["load","settings","credits"] and origin=="home":change("home")
 elif mode=="settings":pause_tab(0)
 elif mode=="home":return
 elif mode=="shop":change("phone")
 else:change("street")
func accept():
 tone(580)
 match mode:
  "home":
   origin="home"
   match sel:
    0:
     if age>0:change("street")
     else:restore(0)
    1:
     reset_vehicle()
     paid_distance=0.;immunity=1.
     stamina=1.;status=1.;heat=0;game.travel=0.;scan=false;equipped="Prázdne ruky"
     game.get_node("Sconce37").visible=true
     age=0;balance=0;bag=[];health=1.;game.door_requested=false;game.reset(64);game.night(false);waypoint=Vector2.INF
     change("street");notify("S1 Centrum   /   Hlavná")
    2:change("load")
    3:page=0;change("settings")
    4:change("credits")
    5:quit72()
    6:opt["Štýl UI"]=1-opt["Štýl UI"];apply()
  "settings":adjust(1)
  "map":layers[sel]=not layers[sel]
  "load","save":
   if confirm=="delete":
    for ext in ["",".png"]:
     if FileAccess.file_exists(slot(sel)+ext):DirAccess.remove_absolute(ProjectSettings.globalize_path(slot(sel)+ext))
    confirm="";notify("Pozícia zmazaná")
   elif mode=="load":restore(sel)
   elif confirm=="replace" or readslot(sel).is_empty():store_slot(sel)
   else:confirm="replace"
  "wheel":
   equipped=game.kit.option(sel-2) if sel in range(2,10) else rows()[sel]
   scan=sel==1
   change("street")
   notify(equipped)
  "phone":
   if sel==4:pause_tab(0)
   elif sel==2:change("shop")
   else:notify(T.DEV)
  "shop":
   var price=[250,120][sel]
   if price>balance:notify("Nedostatok prostriedkov")
   else:
    game_event.emit("money",-price)
    bag.append(["Káva","Voda"][sel])
  "out":
   reset_vehicle();health=1.;immunity=2.;game.reset(64);change("street")
  "credits":back()
 queue_redraw()
func cycle_kit(direction):
 var group=sel-2
 game.kit.variants[group]=wrapi(game.kit.variants[group]+direction,0,game.kit.choices[group].size())
 tone(390)
 queue_redraw()
func handle(e):
 if mode=="wheel" and sel in range(2,10) and e is InputEventMouseButton and e.pressed and e.button_index in [4,5]:
  cycle_kit(1 if e.button_index==5 else -1)
  return true
 if e is InputEventMouseButton and e.pressed and mode!="street":
  if confirm!="":return true
  var p=get_local_mouse_position()/factor()
  if mode=="map" and map_rect.has_point(p):
   if e.button_index==1:waypoint=map_center()+(p-map_rect.get_center())/map_scale()*Vector2(1,-1)
   else:zoom=clamp(zoom*(1.3 if e.button_index==4 else .77),1.,20.)
   queue_redraw();return true
  for r in areas:
   if r[0].has_point(p):
    if r[1]<0:pause_tab(-r[1]-1)
    else:sel=r[1];accept()
    return true
 if e is InputEventMouseMotion and mode!="street":
  var p=get_local_mouse_position()/factor()
  if mode=="wheel":sel=wrapi(roundi((p-v/2).angle()/TAU*rows().size()),0,rows().size())
  elif confirm=="":
   for r in areas:
    if r[1]>=0 and r[0].has_point(p):sel=r[1]
  queue_redraw()
 if e is InputEventJoypadMotion and game.active:
  if e.axis==JOY_AXIS_RIGHT_X and abs(e.axis_value)>opt.Deadzone*.01:game.yaw-=e.axis_value*.07
 if not (e is InputEventKey or e is InputEventJoypadButton):return mode!="street"
 pad=e is InputEventJoypadButton
 var k={0:KEY_ENTER,1:KEY_ESCAPE,2:keys[4],3:KEY_TAB,6:KEY_ESCAPE,9:KEY_LEFT,10:KEY_RIGHT,11:KEY_UP,12:KEY_DOWN,13:KEY_LEFT,14:KEY_RIGHT}.get(e.button_index,0) if pad else e.keycode
 if not e.pressed:
  if k==keys[5] and opt["Držať skener"]:scan=false;queue_redraw()
  return mode!="street"
 if not pad and e.echo:return true
 if rebind>=0:
  if k!=KEY_ESCAPE:
   if k in keys or k in [KEY_N,KEY_H,KEY_R,KEY_T,KEY_P,KEY_B,KEY_TAB,KEY_ENTER,KEY_F3,KEY_F]:notify("Konflikt klávesov")
   else:keys[rebind]=k;apply()
  rebind=-1;queue_redraw();return true
 if k==KEY_F3 and OS.is_debug_build():debug=not debug;queue_redraw();return true
 if mode=="street":
  if k==KEY_ESCAPE:
   if DisplayServer.get_name()!="headless":
    current_shot=get_viewport().get_texture().get_image()
    current_shot.resize(240,135)
   pause_tab(0)
  elif k==KEY_TAB:change("wheel")
  elif k==keys[4]:use()
  elif k==keys[6]:change("phone")
  elif k==keys[5]:scan=not scan;queue_redraw()
  elif k==KEY_F and (riding or game.pos.distance_to(game.patrol.position)<4):board()
  elif riding and k==KEY_L:headlamp.visible=not headlamp.visible
  elif riding and k==KEY_J:beacon.visible=not beacon.visible
  elif riding:return true
  else:return false
  return true
 if mode=="wheel" and sel in range(2,10) and k in [KEY_Q,KEY_E]:
  cycle_kit(1 if k==KEY_E else -1)
  return true
 if k==KEY_ESCAPE:back()
 elif k==KEY_ENTER:accept()
 elif confirm!="":return true
 elif k==KEY_DELETE and mode in ["save","load"] and not readslot(sel).is_empty():confirm="delete"
 elif k in [KEY_UP,KEY_DOWN] or (mode=="wheel" and k in [KEY_LEFT,KEY_RIGHT]):
  sel=wrapi(sel+(-1 if k in [KEY_UP,KEY_LEFT] else 1),0,rows().size())
  tone(330)
 elif k==KEY_TAB and mode=="settings":page=(page+1)%4;sel=0
 elif k==KEY_TAB and mode=="wheel":accept()
 elif k in [KEY_LEFT,KEY_RIGHT] and mode=="settings":adjust(-1 if k==KEY_LEFT else 1)
 elif mode in ["map","other","save","load"] and (origin!="home" or mode!="load"):
  if k in [KEY_LEFT,KEY_RIGHT,KEY_TAB]:pause_tab(tab+(-1 if k==KEY_LEFT else 1))
  elif k in [KEY_EQUAL,KEY_MINUS]:zoom=clamp(zoom*(1.3 if k==KEY_EQUAL else .77),1.,20.)
 queue_redraw()
 return true
func factor():return minf(opt["Mierka"]*.01,minf(size.x/1270.,size.y/720.))
func panel(x,y,w,h,c,cut=8,outline=false):
 var a=PackedVector2Array([Vector2(x,y+cut),Vector2(x+cut,y),Vector2(x+w,y),Vector2(x+w,y+h-cut),Vector2(x+w-cut,y+h),Vector2(x,y+h)])
 draw_colored_polygon(a,c)
 a.append(a[0])
 draw_polyline(a,accent if outline else Color(steel,.45),1,true)
func label(p,s,n=15,c=ink):
 draw_string(font,p,str(s),HORIZONTAL_ALIGNMENT_LEFT,-1,n,c)
func strip(x,y,s,right=false,n=15):
 var w=ceil(font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,n).x)+34
 if right:x-=w
 panel(x,y,w,32,Color("#090f19") if game.dark else bg)
 draw_line(Vector2(x+7,y+9),Vector2(x+7,y+23),accent,2)
 label(Vector2(x+16,y+22),s,n)
func map_scale():return map_rect.size.x/20000.*zoom
func map_center():return Vector2(10000,8000).lerp(city(),1.-1./zoom)
func chart(rect,mini):
 var mid=city() if mini else map_center()
 var unit=(1.5 if vehicle.is_empty() else .72) if mini else map_scale()
 var angle=game.yaw if mini and vehicle.size() else 0.
 var center=rect.get_center()
 draw_rect(rect,Color("#141c23",.93))
 var local=mini and abs(mid.x-11000)<200 and abs(mid.y-8322)<150
 var ratio=2. if local else .2
 var px=Vector2(mid.x-10600,8622-mid.y) if local else Vector2(mid.x,16000-mid.y)
 var crop=rect.size*ratio/unit
 var texture=street if local else atlas
 var corners=PackedVector2Array([rect.position,Vector2(rect.end.x,rect.position.y),rect.end,Vector2(rect.position.x,rect.end.y)])
 var uv=PackedVector2Array()
 for corner in corners:
  uv.append((px*ratio+(corner-center).rotated(-angle)*ratio/unit)/texture.get_size())
 draw_colored_polygon(corners,Color.WHITE,uv,texture)
 if not mini and layers[7]:draw_rect(rect,Color(steel,.13))
 for i in range(1,10):
  var x=rect.position.x+i*rect.size.x/10
  draw_line(Vector2(x,rect.position.y),Vector2(x,rect.end.y),Color(steel,.13))
 for i in range(1,8):
  var y=rect.position.y+i*rect.size.y/8
  draw_line(Vector2(rect.position.x,y),Vector2(rect.end.x,y),Color(steel,.13))
 var prev=null
 for point in game.route:
  var dst=center+((Vector2(12250+point.x,5200-point.y)-mid)*Vector2(1,-1)).rotated(angle)*unit
  if prev!=null:
   var line=clip(prev,dst,rect.grow(-3))
   if line.size():
    draw_line(line[0],line[1],steel,4. if mini else 2.,true)
  prev=dst
 for p in [city(),Vector2(11008,8322),Vector2(5910,5197),Vector2(game.patrol.position.x+12250,5200-game.patrol.position.z),waypoint]:
  if p==Vector2.INF:continue
  var q=center+((p-mid)*Vector2(1,-1)).rotated(angle)*unit
  if not rect.grow(-9).has_point(q):continue
  if p==city():
   var d=Vector2.UP.rotated(-game.yaw+angle)
   draw_colored_polygon(PackedVector2Array([q+d*10,q-d*7+d.orthogonal()*6,q-d*4,q-d*7-d.orthogonal()*6]),ink)
  elif p==waypoint and layers[6]:draw_texture(pin,q-Vector2(10,10),accent)
  elif p.x==11008 and layers[0]:draw_rect(Rect2(q-Vector2(4,4),Vector2(8,8)),accent)
  elif p.x==5910 and layers[4]:draw_circle(q,4,steel)
  elif p!=waypoint and p.x!=11008 and p.x!=5910 and layers[3]:draw_circle(q,4,steel,false,2)
 draw_rect(rect,Color(steel,.7),false)
func clip(a,b,r):
 var d=b-a
 var lo=0.
 var hi=1.
 for i in 2:
  if abs(d[i])<.0001:
   if a[i]<r.position[i] or a[i]>r.end[i]:return []
  else:
   var u=(r.position[i]-a[i])/d[i]
   var w=(r.end[i]-a[i])/d[i]
   lo=max(lo,min(u,w));hi=min(hi,max(u,w))
 return [a+d*lo,a+d*hi] if hi>lo else []
func hud_draw():
 var x=edge
 var y=v.y-edge
 var right=v.x-edge
 var inside=in_house()
 var h=38 if inside else 143
 chart(Rect2(x,y-h-10,268,h),true)
 for i in 3:
  var color=[steel if opt["Štýl UI"] else T.RED,steel,accent][i]
  draw_rect(Rect2(x+i*90,y-7,88,6),bg)
  draw_rect(Rect2(x+i*90,y-7,88*[health,stamina,status][i],6),color)
 if opt["Tvary"]:
  for i in 3:
   var p=Vector2(x+i*90+10,y-22)
   draw_circle(p,9,Color("#111316"))
   if i==0:draw_line(p+Vector2.UP*5,p+Vector2.DOWN*5,ink,1.5);draw_line(p+Vector2.LEFT*5,p+Vector2.RIGHT*5,ink,1.5)
   elif i==1:draw_polyline([p+Vector2(-4,3),p+Vector2(0,-3),p+Vector2(4,3)],ink,1.5)
   else:draw_circle(p,4,ink,false,1.5)
 if near_light() and (game.door_requested or not near_door()):strip(x,edge,"[X]   Svetlo" if pad else "["+OS.get_keycode_string(keys[4])+"]   Svetlo")
 elif near_door():strip(x,edge,("[X]" if pad else "["+OS.get_keycode_string(keys[4])+"]")+("   Zavrieť" if game.door_requested else "   Otvoriť")+" dvere domu č. 24")
 elif not riding and game.pos.distance_to(game.patrol.position)<4:strip(x,edge,"[F]   Nastúpiť" if parked else "[F]   Otvoriť SUV")
 elif scan:strip(x,edge,"OPTIKA   /   01")
 strip(right,edge,eur(balance),true,19)
 if not riding:
  strip(x,y-h-84,"Zdravie  %d %%"%roundi(100*health),false,17)
  strip(x,y-h-50,"Obchôdzka  %d / 50 m   +2,50 €"%int(paid_distance),false,16)
 if delta_text!="":strip(right,edge+36,delta_text,true)
 if heat>0:strip(right,edge+72,"★ ".repeat(heat),true)
 if layers[6] and (not opt.HUD or waypoint!=Vector2.INF):
  var dist=city().distance_to(waypoint if waypoint!=Vector2.INF else Vector2(11012,8324))
  strip(right,edge+110 if heat else edge+74,"Bod trasy" if waypoint!=Vector2.INF else "Dom č. 24   /   Preskúmaj izbu",true)
  strip(right,edge+144 if heat else edge+108,("%.2f km"%(dist/1000.) if dist>=1000 else "%d m"%dist),true)
 if vehicle.size():
  var line=vehicle.get("line",T.DEV)
  if vehicle.get("boat",false):
   line="%.1f kn   /   %03d°   /   %d m   /   1,507 m   •   "%[vehicle.speed,vehicle.course,vehicle.pier]+T.DEV
  elif vehicle.has("speed"):
   line="%d km/h   /   %s   /   %s   /   %s   /   %s"%[vehicle.speed,vehicle.gear,vehicle.lights,vehicle.siren,vehicle.door]
  strip(right,y-68,line,true)
  strip(right,y-34,vehicle.get("name","SUV"),true)
 elif mode!="phone":strip(right,y-34,zone(),true)
 if game.pending37.size():
  strip(x,y-h-118,zone()+"   /   T prepne trasu")
  draw_line(Vector2(x,y-h-17),Vector2(x+268.*game.loaded36.size()/max(1,game.loaded36.size()+game.pending37.size()),y-h-17),accent,2)
 if debug:
  strip(x,edge+46,"%d FPS   /   %.1f ms    ·    12 250   5 200   0    ·    %d / %d    ·    LOD %d%%"%[Engine.get_frames_per_second(),get_process_delta_time()*1000,game.loaded36.size(),game.terrain36.size(),opt.LOD])
 if scan:
  for item in [[game.door36.position+Vector3(-.44,1.,0),.9,2.1],[game.get_node("Sconce37").position,.3,.5],[Vector3(-1241.6,5.5,-3122),1.2,2.4],[Vector3(-1241.6,5.5,-3125),2.,2.3],[game.patrol.position+Vector3.UP,3.,2.],[Vector3(-1243,5.1,-3117),.7,1.8],[Vector3(-1243,5.1,-3127),.7,1.8],[game.walker40.position+Vector3.UP,.7,1.8]]:
   var p=item[0]
   if game.cam.is_position_behind(p) or p.distance_to(game.pos)>14:continue
   var center=game.cam.unproject_position(p)/factor()
   var unit=center.distance_to(game.cam.unproject_position(p+Vector3.UP)/factor())
   for i in [-1,1]:
    for j in [-1,1]:
     var c=center+Vector2(i*item[1],j*item[2])*unit*.5
     draw_polyline([c-Vector2(12*i,0),c-Vector2(4*i,0),c-Vector2(0,4*j),c-Vector2(0,12*j)],accent,1,true)
func setting_value(k,i):
 if page==2 and i in range(3,10):return "Stlač kláves" if rebind==i-3 else OS.get_keycode_string(keys[i-3])
 if k=="Reset":return "↵"
 if k not in opt:return T.DEV
 if k=="Štýl UI":return T.THEMES[opt[k]]
 if k=="HUD":return ["Vždy","Dynamický","Skrytý"][opt[k]]
 if k=="Rozlíšenie":return str(sizes[opt[k]])
 if k in ["Dážď","Hmla","Tiene","V-Sync","Celá obrazovka","Stíšiť na pozadí","Držať skener","Kontrast","Obmedziť pohyb","Tvary","Titulky"]:return "Zap." if opt[k] else "Vyp."
 return str(opt[k])
func _draw():
 if not game:return
 areas.clear()
 var f=factor()
 draw_set_transform(Vector2.ZERO,0,Vector2.ONE*f)
 v=size/f
 edge=opt.Okraj
 if mode in ["street","phone"]:
  if opt.HUD!=2:hud_draw()
 elif mode!="wheel":draw_rect(Rect2(Vector2.ZERO,v),Color("#080d13",.32 if mode=="home" else .69))
 var list=rows()
 if mode=="wheel":
  for i in list.size():
   var a=TAU*i/list.size()
   var poly=PackedVector2Array()
   for rad in [190,114]:
    for j in 9:
     var angle=a+((j if rad==190 else 8-j)-4)*(.95*PI/list.size())/4
     poly.append(v/2+Vector2.from_angle(angle)*rad)
   draw_colored_polygon(poly,bg)
   draw_polyline(poly,accent if i==sel else steel,2)
   game.kit.draw_icon(self,i,v/2+Vector2.from_angle(a)*150,accent if sel==i else ink)
  if sel in range(2,10):
   strip(v.x/2-89,v.y/2-37,list[sel].to_upper()+"   %02d / %02d"%[game.kit.variants[sel-2]+1,game.kit.choices[sel-2].size()])
   strip(v.x/2-89,v.y/2+3,game.kit.option(sel-2))
   strip(v.x/2-172,v.y/2+211,"Q / E   Model      ·      Enter   Vybaviť      ·      Esc   Späť")
  else:strip(v.x/2-83,v.y/2-16,list[sel])
 elif mode!="street":
  var x=edge+38
  var y=136
  var w=385
  if mode=="home":
   y=v.y*.36
   label(Vector2(x,y-78),"P R O J E K T    /    4 7",15,accent)
   label(Vector2(x,y-16),"Błiańsk",56)
   strip(v.x-edge,v.y-edge-36,"KORIDOR    /    0.2.44",true)
  elif mode=="phone":
   x=v.x-edge-290;y=v.y-edge-220;w=290
   panel(x-12,y-62,w+24,296,bg,12,true)
   label(Vector2(x,y-25),"S1   /   VYSIELAČKA",17)
  elif mode in ["settings","shop","credits","out"]:
   w=630
   label(Vector2(x,78),{"settings":"Nastavenia   /   "+groups[page],"shop":"Klub Bursztyn    /    skúšobný cenník    "+eur(balance),"credits":"Kredity","out":"Vyradenie"}[mode],26)
  else:
   var width=(v.x-2*x)/T.TABS.size()
   for i in T.TABS.size():
    var q=x+width*i
    panel(q,48,width-3,46,bg,8,i==tab)
    label(Vector2(q+10,77),T.TABS[i],14)
    areas.append([Rect2(q,48,width-3,46),-i-1])
   if mode=="map":
    w=260
    var mw=min((v.y-220)*1.25,v.x-2*x-w-60)
    map_rect=Rect2(x+w+60,y,mw,mw*.8)
    chart(map_rect,false)
    strip(map_rect.position.x,map_rect.end.y+8,"20 × 16 km    /    %d m    /    %d, %d"%[100/map_scale(),city().x,city().y])
    label(Vector2(x,y+385),"Projekt-47   /   "+T.DEV)
   if mode in ["save","load"]:w=555
  for i in list.size():
   var h=116 if mode in ["save","load"] else 40
   var py=y+i*h
   var focused=i==sel
   var txt=list[i]
   if mode=="map":txt=("[+]   " if layers[i] else "[–]   ")+txt+("   /   "+T.DEV if i in [1,2,5,7] else "")
   var disabled=mode=="home" and i==0 and age==0 and readslot(0).is_empty()
   panel(x,py,w,h-3,Color("#202932",.94) if focused else bg,10,focused)
   if focused:draw_line(Vector2(x+5,py+10),Vector2(x+5,py+h-12),accent,3)
   label(Vector2(x+18,py+25),txt,16,steel if disabled else ink)
   if mode=="settings":label(Vector2(x+350,py+25),setting_value(txt,i),15)
   if mode in ["save","load"]:
    var d=readslot(i)
    label(Vector2(x+66,py+27),"Prázdny slot" if d.is_empty() else d.get("zone","Staršia pozícia"))
    if d.size():
     label(Vector2(x+66,py+62),("Dážď" if d.get("rain",0) else ("Noc" if d.get("night",false) else "Deň"))+"   /   %d min"%(d.get("t",0.)/60))
     if FileAccess.file_exists(slot(i)+".png"):draw_texture_rect(thumb(slot(i)+".png"),Rect2(x+w-188,py+5,180,101),false)
   areas.append([Rect2(x,py,w,h-3),i])
  if mode!="phone":strip(x,v.y-54,"Enter  Potvrdiť     ·     Esc  Späť     ·     Tab  Prepínač"+("     ·     Del  Zmazať" if mode in ["save","load"] else ""))
  if confirm!="":strip(x,y+372,"Zmazať pozíciu?   Enter / Esc" if confirm=="delete" else "Prepísať pozíciu?   Enter / Esc")
 if timer>0:
  var width=ceil(font.get_string_size(hint,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x)+34
  strip((v.x-width)*.5,edge+42 if mode=="street" else 8,hint)

var drive=preload("drive.gd").new()
var riding=false
var parked=false
var side=1
var door
var beacon
var headlamp
var stop_time=0.
func board():
 if riding:
  if drive.manual and abs(drive.speed)>.15:
   notify("Pred vystúpením zabrzdi medzerníkom")
   return
  var safe=drive.exit_point(game,side)
  if safe==Vector3.INF:
   notify("Dvere sú blokované")
   return
  drive.speed=0.
  riding=false
  parked=true
  stop_time=0.
  vehicle={}
  game.avatar.visible=true
  game.pos=safe
  game.yaw=side*PI/2
  game.pose(false)
  notify("Hlavná   /   Pešo")
 elif not parked:
  side=1 if game.patrol.to_local(game.pos).x>0 else -1
  if drive.exit_point(game,side)==Vector3.INF:
   notify("Nedostatok miesta na otvorenie")
   return
  door=game.patrol.find_child("DoorL" if side==1 else "DoorR",true,false)
  parked=true
  stop_time=0.
  game.moving=false
 elif abs(door.rotation.y)>1.05:
  riding=true
  parked=false
  game.avatar.visible=false
  game.moving=false
  game.yaw=PI
  scan=false
  notify("WASD riadenie   ·   Medzera brzda   ·   F vystúpiť")
func car_step(dt):
 if not is_instance_valid(door):return false
 if not beacon:
  beacon=OmniLight3D.new()
  game.patrol.add_child(beacon)
  beacon.position=Vector3(0,2.1,0)
  beacon.light_color=Color("#3070ff")
  beacon.omni_range=7
  beacon.visible=false
  headlamp=SpotLight3D.new()
  game.patrol.add_child(headlamp)
  headlamp.position=Vector3(0,.82,2.45)
  headlamp.rotation.y=PI
  headlamp.spot_range=21
  headlamp.light_energy=6
  headlamp.visible=false
 if parked:
  stop_time+=dt
  if game.pos.distance_to(game.patrol.position)>4.4 or stop_time>14:parked=false
 door.rotation.y=move_toward(door.rotation.y,-side*1.14 if parked else 0.,dt*2.6)
 if riding:
  var input=Input.get_vector("left43","right43","up43","down43") if mode=="street" else Vector2.ZERO
  var brake=Input.is_key_pressed(KEY_SPACE) or mode!="street"
  if not drive.manual and mode=="street" and (input.length()>.05 or brake):
   drive.manual=true
   drive.speed=5.88*cos(game.elapsed*.14) if abs(door.rotation.y)<.01 else 0.
  if drive.manual and abs(door.rotation.y)<.01 and dt>0:
   drive.advance(game,minf(dt,.05),-input.y,input.x,brake)
  game.pos=game.patrol.position+Vector3(0,.54,0)
  game.root.position=game.pos
  game.yaw=PI+game.patrol.rotation.y
  game.arm.rotation=Vector3(-.26,game.yaw,0)
  game.arm.spring_length=6.2
  var speed=5.88*cos(game.elapsed*.14) if abs(door.rotation.y)<.01 else 0.
  if drive.manual:speed=drive.speed
  vehicle={"name":"Polícia   /   SUV   ·   "+("ručné riadenie" if drive.manual else "automatická trasa"),"speed":roundi(abs(speed)*3.6),"gear":"D" if speed>=0 else "R","lights":"Svetlá "+("ON" if headlamp.visible else "OFF"),"siren":"Maják "+("ON" if beacon.visible else "OFF"),"door":"Otvorené" if abs(door.rotation.y)>.01 else "Zavreté"}
  beacon.light_energy=4+3*sin(game.elapsed*12)
 else:game.arm.spring_length=sqrt(12.8)
 return drive.manual or parked or abs(door.rotation.y)>.01

func _input(event):
 if handle(event):get_viewport().set_input_as_handled()
