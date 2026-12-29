extends SceneTree
var failures=0
func check(ok,label):
 if not ok:failures+=1
 print("PASS " if ok else "FAIL ",label)
func _initialize():call_deferred("run")
func run():
 var g=load("res://main.tscn").instantiate()
 root.add_child(g)
 for tick in 8:await physics_frame
 var hud=g.hud
 hud.sel=1;hud.accept()
 g.set_physics_process(false)
 hud.save_prefix="user://test56_"
 var f=ConfigFile.new()
 f.set_value("game","state",{"health":.45})
 f.save(hud.slot(7))
 hud.restore(7)
 check(is_equal_approx(hud.health,.45) and hud.bag.is_empty(),"partial legacy save")
 hud.riding=true;hud.restore(8)
 check(hud.riding,"empty slot retains vehicle")
 hud.riding=false
 hud.opt["Dážď"]=1
 var original=g.pos
 g.pos=Vector3(-1235,4,-3122);hud._process(.01)
 check(not hud.rain.visible,"inside dry")
 g.pos=Vector3(-1250,4,-3122);hud._process(.01)
 check(hud.rain.visible,"outside rain")
 g.pos=original
 var point=Vector3(10,100,10)
 var drive=hud.drive
 check(drive.clear(g,point,Basis.IDENTITY,drive.box),"empty space")
 check(g.pedestrians.size()==12,"12 civilians")
 for row in g.pedestrians:
  var npc=row[0]
  var before=npc.global_transform
  npc.show();npc.global_position=point+Vector3(2,-.9,0)
  check(not drive.clear(g,point,Basis(Vector3.UP,PI/2),drive.box) and drive.clear(g,point,Basis.IDENTITY,drive.box),npc.name)
  npc.global_transform=before
 hud.notify("Pozícia uložená")
 if DisplayServer.get_name()!="headless":
  for frame in 3:await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../shots/HUD.png"))
 print("FAILURES ",failures)
 g.queue_free()
 for tick in 4:await process_frame
 await create_timer(.3,true,false,true).timeout
 quit(failures)
