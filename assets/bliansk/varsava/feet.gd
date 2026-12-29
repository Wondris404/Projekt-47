extends SceneTree
func _initialize():call_deferred("run")
func run():
 var g=load("res://main.tscn").instantiate()
 root.add_child(g);g.set_process(false)
 for p in g.family:
  var sk=p[2]
  p[0].transform=Transform3D.IDENTITY
  for i in 21:
   g.pose(p,i/20.,true)
   var msg=[]
   for name in ["foot_l","foot_r"]:
    var v=sk.global_transform*sk.get_bone_global_pose(sk.find_bone(name)).origin
    msg.append("%d %d"%[v.y*1000,v.z*1000])
   print(i," ",msg)
 g.queue_free()
 await process_frame
 quit()
