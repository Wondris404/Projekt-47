extends SceneTree
var g
var u
func _initialize():call_deferred("run")
func shot(name):
 pass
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
  var wall=StaticBody3D.new()
  var body=CollisionShape3D.new()
  body.shape=BoxShape3D.new()
  body.shape.size=Vector3(5,2,.25)
  wall.add_child(body)
  g.add_child(wall)
  var start=g.patrol.position
  wall.transform=g.patrol.transform.translated_local(Vector3(0,1,6))
  for i in 3:await physics_frame
  for i in 160:u.drive.advance(g,1./60,1.,0.,false)
  var distance=start.distance_to(g.patrol.position)
  print("travel to obstacle ",distance)
  assert(distance>2. and distance<3.6 and u.drive.speed==0.)
  wall.transform=g.patrol.transform.translated_local(Vector3(u.side*1.6,1,0))
  body.shape.size=Vector3(.25,2,4)
  for i in 3:await physics_frame
  u.board()
  assert(u.riding)
  wall.queue_free()
  for i in 3:await physics_frame
  print("PASS barrier / exit blocked")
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
