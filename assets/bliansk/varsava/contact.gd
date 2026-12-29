extends SceneTree
func _initialize():call_deferred("run")
func run():
 var g=load("res://main.tscn").instantiate()
 root.add_child(g);g.set_process(false)
 var failures=0
 for j in 3:
  var p=g.family[j]
  var sk=p[2]
  for stairs in [true,false]:
   var max_drift=0.
   var old_drift=0.
   var max_vertical=0.
   var cycle=g.TRAVEL[j]*4.
   var start=7.14+[.218,.218,.167][j]
   for k in range(2,8):
    var anchor=Vector3.ZERO
    var prev=Vector3.ZERO
    var bone=sk.find_bone("foot_l" if k%2==0 else "foot_r")
    for frame in 25:
     var phase=k*.5+frame*.01
     var z=start-phase*1.24 if stairs else 1.56-(phase+6.-(start-1.56)/1.24)*cycle
     p[0].rotation=Vector3.ZERO
     p[0].position=Vector3(0,g.height_at(z),z)
     g.stride_pose(j,true)
     var ankle=sk.global_transform*sk.get_bone_global_pose(bone).origin
     if frame==0:anchor=ankle
     max_drift=maxf(max_drift,absf(ankle.z-anchor.z))
     max_vertical=maxf(max_vertical,absf(ankle.y-anchor.y))
     p[3].position=Vector3.ZERO
     g.pose(p,phase,true)
     var raw=sk.global_transform*sk.get_bone_global_pose(bone).origin
     var old_stride=1.49 if stairs else [1.577,1.458,1.333][j]
     var baseline=raw-p[0].position-Vector3.FORWARD*(-phase*old_stride)
     if frame==0:prev=baseline
     old_drift=maxf(old_drift,absf(baseline.z-prev.z))
   print(["Otec","Mama","Brat"][j]," stairs=",stairs," original_mm=",old_drift*1000," drift_z_mm=",max_drift*1000," drift_y_mm=",max_vertical*1000)
   if max_drift>.001 or max_vertical>.006:failures+=1
 g.queue_free()
 await process_frame
 quit(failures)
