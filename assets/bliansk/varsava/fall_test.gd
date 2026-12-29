extends SceneTree
func _initialize():call_deferred("run")
func run():
 var g=load("res://main.tscn").instantiate()
 root.add_child(g);g.set_process(false)
 g.started=true;g.room=6.;g.street.show();g.house.hide()
 g.dist=383.999;g.stunned=0.;g.storm.delay=20.
 var ev=InputEventKey.new();ev.keycode=KEY_W;ev.pressed=true
 Input.parse_input_event(ev);Input.flush_buffered_events()
 g.render_state(0.)
 var last=[]
 var failures=0
 var max_step=0.
 var rails=0
 for n in g.street.get_children():
  if n is MeshInstance3D and n.mesh is BoxMesh and is_equal_approx(n.mesh.size.x,.062) and n.mesh.size.z>380.:
   rails+=1
   var top=n.global_position.y+.5*n.mesh.size.y
   print("RAIL ",n.global_position.x," top ",top)
   if top<0 or top>.0011:failures+=1
 if rails!=4:failures+=1
 var grip={}
 var drift=0.
 var gap=INF
 for f in range(-1,37):
  if f==0:g.render_state(.001)
  if f>0:g.finish(1./30.)
  var bones=[]
  for j in 3:
   var p=g.family[j]
   var sk=p[2]
   if f==0:print("OBJECT ",j," ",p[3].global_position," ",p[0].rotation.y)
   if f>=0 and (not p[0].visible or p[1].assigned_animation!="Fall"):failures+=1
   for bone in ["head","pelvis","hand_l","hand_r","foot_l","foot_r"]:
    var v=sk.global_transform*sk.get_bone_global_pose(sk.find_bone(bone)).origin
    for i in j*6:gap=minf(gap,bones[i].distance_to(v))
    if last.size():max_step=maxf(max_step,v.distance_to(last[bones.size()]))
    bones.append(v)
    if f>=28 and bone.begins_with("hand"):
     var key=str(j)+bone
     var tip=sk.global_transform*sk.get_bone_global_pose(sk.find_bone("middle_03_"+bone.right(1))).origin
     if f==28:grip[key]=v
     drift=maxf(drift,grip[key].distance_to(v))
     if f==36:print("BRACE ",key," wrist ",v," finger ",tip)
     if v.y>.09 or tip.z>v.z-.045 or tip.y<0.:failures+=1
   if f in [-1,0,15,24,36]:print(f," ",j," head ",bones[j*6]," pelvis ",bones[j*6+1])
   if f==36 and (bones[j*6].y>.5 or bones[j*6+1].y>.5):failures+=1
  if f==0:print("transition ",max_step)
  last=bones
 print("WRIST_DRIFT ",drift)
 if drift>.012:failures+=1
 print("min_gap ",gap," max_step ",max_step," failures ",failures)
 g.queue_free()
 await create_timer(.6).timeout
 for i in 4:await process_frame
 quit(1 if failures or max_step>.3 or gap<.15 else 0)
