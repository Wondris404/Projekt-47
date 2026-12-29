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
 assert(kit.models.size()==80+kit.additions.size() and kit.groups.size()==8)
 for i in kit.models.size():
  var group=int(kit.additions[i-80][0]) if i>=80 else i/10
  u.change("wheel")
  u.sel=group+2
  kit.variants[group]=0
  for j in kit.choices[group].find(i):u.cycle_kit(1)
  u.accept()
  kit.update(g,.016,true)
  assert(kit.current==i and kit.models[i].visible)
  assert(kit.models[i].global_position.distance_to(g.pos)<1.9)
  assert(kit.models.filter(func(o):return o!=null and o.visible).size()==1)
  if i>=80:
   assert(kit.models[i].find_children("*","MeshInstance3D",true,false).size()>0)
   await process_frame
 u.store_slot(0)
 u.equipped="Prázdne ruky"
 kit.update(g,.02,false)
 assert(kit.current==-1)
 u.restore(0)
 kit.update(g,.02,false)
 assert(kit.current==kit.models.size()-1)
 print("PASS ",kit.models.size()," items, one visible, empty and restore")
 u.change("wheel");u.sel=5
 await shot("Koleso")
 quit()
