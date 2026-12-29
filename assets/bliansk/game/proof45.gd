extends SceneTree
var g
var u
func _initialize():call_deferred("run")
func shot(name):
 u.queue_redraw()
 for i in 1:await RenderingServer.frame_post_draw
 var image=root.get_texture().get_image()
 print(name," ",image.get_size())
 image.save_png(ProjectSettings.globalize_path("res://../shots/"+name+".png"))
func run():
 g=load("res://main.tscn").instantiate()
 root.add_child(g)
 for i in 6:await physics_frame
 u=g.hud
 u.save_prefix="user://test45_%d_"%Time.get_ticks_usec()
 g.set_physics_process(false)
 await shot("Menu")
 u.sel=1;u.accept()
 root.scaling_3d_scale=.7
 if "drive" in OS.get_cmdline_user_args():
  g.pos=g.patrol.position+Vector3(2.55,0,.4)
  g.yaw=1.32
  g.facing=g.yaw
  g.pose(false)
  u.timer=0
  u.board()
  for i in 35:g.traffic(1./60)
  assert(u.parked and abs(u.door.rotation.y)>1.1)
  for i in 5:await physics_frame
  await shot("SUV_otvorene")
  u.board()
  for i in 95:g.traffic(1./60)
  assert(u.riding and abs(u.door.rotation.y)<.01)
  u.headlamp.visible=true
  Input.action_press("up43")
  for i in 120:g.traffic(1./60)
  Input.action_release("up43")
  print("speed ",u.drive.speed," pos ",g.patrol.position)
  assert(u.drive.manual and u.drive.speed>8)
  u.board()
  assert(u.riding)
  Input.action_press("right43")
  for i in 12:g.traffic(1./60)
  Input.action_release("right43")
  assert(g.patrol.rotation.y>.04)
  u.stamina=.49;u.status=.76;u.heat=2
  u.store_slot(1)
  var saved=g.patrol.transform
  var speed=u.drive.speed
  u.stamina=1.;u.status=1.;u.heat=0;u.drive.speed=0.
  u.restore(1)
  assert(u.riding and u.drive.manual and abs(u.drive.speed-speed)<.01 and abs(u.stamina-.49)<.01 and u.heat==2 and abs(u.status-.76)<.01)
  assert(saved.origin.distance_to(g.patrol.position)<.01)
  for i in 90:u.drive.advance(g,1./60,0.,0.,true)
  assert(u.drive.speed==0.)
  for i in 36:u.drive.advance(g,1./60,-1.,0.,false)
  assert(u.drive.speed< -1.)
  for i in 20:u.drive.advance(g,1./60,0.,0.,true)
  print("PASS acceleration / turn / save / brake / reverse")
  u.beacon.visible=true
  g.traffic(.02)
  for i in 5:await physics_frame
  for i in 50:u.drive.advance(g,1./60,1.,0.,false)
  g.traffic(.016)
  for i in 4:await physics_frame
  await shot("SUV_jazda")
  for i in 45:u.drive.advance(g,1./60,0.,0.,true)
  u.board()
  for i in 35:g.traffic(1./60)
  assert(not u.riding and g.avatar.visible)
  print("PASS SUV open / ride / exit")
  quit()
  return
 g.reset(64)
 for kind in ["Den","Noc","Dazd","Izba","SUV","Vyklad","Okno","Hmla","Dvere"]:
  if not kind in OS.get_cmdline_user_args():continue
  u.opt["Dážď"]=int(kind=="Dazd")
  u.scan=kind=="Vyklad"
  u.timer=0
  g.night(kind in ["Noc","Dazd","Izba","Okno"])
  g.reset(64)
  g.pos=Vector3(-1243.7,4.28,-3121.5)
  g.yaw=-1.24
  match kind:
   "Dazd","Noc":g.pos.x=-1247;g.yaw=-.94
   "Izba":g.pos=Vector3(-1238,8.451,-3126);g.yaw=1.05;g.door_requested=true;g.open36(g.pos,1.)
   "SUV":g.pos=Vector3(-1251,4.26,-3121);g.yaw=1.23
   "Vyklad":g.pos.z=-3125;g.yaw=-1.4
   "Okno":g.pos=Vector3(-1244,4.28,-3122);g.yaw=-PI/2
   "Hmla":g.reset(62)
   "Dvere":g.pos=Vector3(-1238,8.451,-3122.45);g.yaw=0.;g.door_requested=false;g.open36(g.pos,1.)
  g.facing=g.yaw;g.pose(false)
  u.apply(false)
  if kind=="Hmla":g.sky_env.fog_density=.009
  for tick in 2:await physics_frame
  if kind in ["Den","Dazd","Noc","Izba"]:
   for sz in [0]:
    root.size=u.sizes[sz]
    for alt in [0,1]:
     u.opt["Štýl UI"]=alt;u.apply(false)
     await shot(kind+"_"+str(root.size.x)+"_"+str(alt))
   root.size=u.sizes[0]
   u.opt["Štýl UI"]=0;u.apply(false)
  else:await shot(kind)
 g.reset(64)
 if not "menus" in OS.get_cmdline_user_args():quit();return
 root.size=u.sizes[2]
 await shot("Test2560")
 root.size=u.sizes[0]
 u.debug=true
 await shot("F3")
 u.debug=false
 for m in ["map","wheel","phone","settings","shop","out","save","credits"]:
  u.change(m)
  await shot(m)
 u.change("street")
 quit()
