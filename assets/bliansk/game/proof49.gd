extends SceneTree
func _initialize():call_deferred("run")
func run():
 var g=load("res://main.tscn").instantiate()
 root.add_child(g)
 for tick in 8:await physics_frame
 g.hud.sel=1
 g.hud.accept()
 g.set_physics_process(false)
 var cam=Camera3D.new()
 root.add_child(cam)
 cam.current=true
 cam.environment=g.sky_env
 cam.fov=52
 var failures=0
 assert(g.pedestrians.size()==12)
 if DisplayServer.get_name()!="headless":
  g.hud.equipped=g.kit.option(3)
  g.pose(false)
  g.kit.update(g,1.,false)
  var palm=g.kit.models[g.kit.current].global_position
  var side_view=g.kit.models[g.kit.current].global_basis.z
  if side_view.dot(palm-g.pos)<0:side_view=-side_view
  cam.position=palm+side_view*1.52+Vector3.UP*.14
  cam.look_at(palm)
  for frame in 3:await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../shots/Vybava.png"))
 for row in g.pedestrians:
  var rig=row[0].find_children("*","Skeleton3D",true,false)[0]
  print(row[0].name," ",row[1].assigned_animation," ",rig.get_bone_count())
  assert(rig.get_bone_count()>=53 and row[1].assigned_animation.begins_with(row[0].name))
 for rate in [30,60,120]:
  for side in [0,1]:
   for i in g.pedestrians.size():
    var row=g.pedestrians[i]
    var anchor=row[2]
    g.pos=anchor
    g.facing=0. if side==0 else PI
    g.pose(false)
    row[4]=3.+side*12.
    g.stroll46(0.)
    var closest=100.
    var last=row[4]
    var jump=0.
    var old=row[0].global_position
    for step in 5*rate:
     g.stroll46(1./rate)
     var phase=fmod(row[4],12.)
     closest=minf(closest,absf(14.*minf(phase/11.,1.)-7.)*row[3])
     jump=maxf(jump,old.distance_to(row[0].global_position))
     old=row[0].global_position
     if rate==30 and i==7 and side==0 and step in [48,70,132] and DisplayServer.get_name()!="headless":
      cam.position=anchor+Vector3(-3.9,1.38,-1.7)
      cam.look_at(anchor+Vector3(0,.95,-1.))
      for frame in 2:await RenderingServer.frame_post_draw
      root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../shots/Chodec%d.png"%step))
    if jump>1.3/rate or closest<.859 or absf(row[4]-last)<2 or (row[4]<12)==(side==0):
     failures+=1
     if failures<3:print("FAIL ",rate," ",i," ",closest," ",row[4])
 var first=g.pedestrians[0]
 for hold in [12,54]:
  first[4]=4.6
  first[5].blocked=0.
  g.pos=first[2]
  for tick in hold:g.stroll46(1./60)
  g.pos.x+=3.
  for tick in 120:g.stroll46(1./60)
  if (first[4]<12.)!=(hold==12) or first[5].blocked!=0.:failures+=1
 print("Release at 0.2 and 0.9 s included")
 print("74 cases failures=",failures)
 g.queue_free()
 await create_timer(.3,true,false,true).timeout
 quit(int(failures>0))
