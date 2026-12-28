extends SceneTree
var g
var u
func _initialize():call_deferred("run")
func shot(name):
 if DisplayServer.get_name()=="headless":return
 for i in 4:await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../shots/"+name+".png"))
func run():
 g=load("res://main.tscn").instantiate()
 root.add_child(g)
 for tick in 8:await physics_frame
 u=g.hud
 u.save_prefix="user://test46_"
 u.sel=1;u.accept()
 g.set_physics_process(false)
 g.stroll46(.01)
 g.pos=Vector3(-1243.95,4.28,-3121.5)
 g.yaw=-1.24
 g.facing=g.yaw
 g.pose(false)
 var kit=g.kit
 assert(kit.models.size()==80 and kit.groups.size()==8)
 for i in 80:
  u.change("wheel")
  u.sel=i/10+2
  kit.variants[i/10]=0
  for j in i%10:u.cycle_kit(1)
  u.accept()
  kit.update(g,.016,true)
  assert(kit.current==i and kit.models[i].visible)
  assert(kit.models[i].global_position.distance_to(g.pos)<1.9)
  assert(kit.models.filter(func(o):return o.visible).size()==1)
 u.store_slot(0)
 u.equipped="Prázdne ruky"
 kit.update(g,.02,false)
 assert(kit.current==-1)
 u.restore(0)
 kit.update(g,.02,false)
 assert(kit.current==79)
 print("PASS 8 x 10, one visible, empty and restore")
 u.change("wheel");u.sel=5
 await shot("Koleso")
 u.accept()
 u.timer=0.
 var span=0.
 var first=Vector3.ZERO
 for t in 61:
  g.travel+=.016
  g.step_blend=1.
  g.pose(true)
  kit.update(g,.016,true)
  var p=kit.models[kit.current].global_position
  if t==0:first=p
  span=max(span,first.distance_to(p))
 print("Hand travel ",span)
 assert(span>.01 and span<.8)
 g.yaw=.75
 g.pose(false)
 kit.update(g,.1,false)
 await shot("Postava")
 for i in 90:g.stroll46(.016)
 g.yaw=.04
 g.pos=Vector3(-1245,4.28,-3127)
 g.facing=g.yaw
 g.pose(false)
 kit.update(g,.1,false)
 await shot("Ulica")
 g.night(true)
 u.opt["Dážď"]=1
 u.apply(false)
 await shot("Dazd")
 quit()
