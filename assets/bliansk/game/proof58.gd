extends SceneTree
func _initialize():call_deferred("run")
func run():
 var g=load("res://main.tscn").instantiate()
 root.add_child(g)
 for tick in 8:await physics_frame
 g.set_physics_process(false)
 g.hud.sel=1;g.hud.accept()
 var bone=g.rig38.find_bone("calf_r")
 var poses=[]
 for f in [23,0,1]:
  g.travel=g.SIZE*f/24.
  g.step_blend=1.
  g.pose(true)
  poses.append(g.rig38.get_bone_pose_rotation(bone))
 var incoming=rad_to_deg(poses[0].angle_to(poses[1]))
 var outgoing=rad_to_deg(poses[1].angle_to(poses[2]))
 print("SEAM ",incoming," ",outgoing)
 var fail=abs(incoming-outgoing)>.015 or incoming<2.
 for rate in [30,60,120]:
  g.step_blend=1.
  g.travel=g.SIZE*.32
  g.pose(true)
  var start=g.rig38.get_bone_pose_rotation(bone)
  var prev=start
  var peak=0.
  var ticks=0
  while g.step_blend>0 and ticks<rate:
   g._physics_process(1./rate)
   var q=g.rig38.get_bone_pose_rotation(bone)
   peak=maxf(peak,rad_to_deg(q.angle_to(prev)))
   prev=q;ticks+=1
  var total=rad_to_deg(start.angle_to(prev))
  print("STOP ",rate," Hz frames ",ticks," peak ",peak," total ",total)
  if ticks<rate*.17 or ticks>rate*.22 or peak>total*.35 or total<.5:fail=true
 for row in g.pedestrians:
  var actor=row[0]
  var rig=actor.find_children("*","Skeleton3D",true,false)[0]
  var clip=row[1]
  var biggest=0.
  var previous=[]
  for t in [1.,25.]:
   clip.seek(t/30.,true)
   for i in rig.get_bone_count():
    if t==1.:previous.append(rig.get_bone_global_pose(i).origin)
    else:biggest=maxf(biggest,previous[i].distance_to(rig.get_bone_global_pose(i).origin))
  print(actor.name," endpoint gap ",biggest)
  if biggest>.0001:fail=true
 print("RESULT ", "FAIL" if fail else "PASS")
 g.queue_free()
 for i in 4:await process_frame
 await create_timer(.3,true,false,true).timeout
 quit(int(fail))
