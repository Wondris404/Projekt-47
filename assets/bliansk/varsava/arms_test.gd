extends SceneTree
var failed=false
func _initialize():call_deferred("run")
func press(key,down):
 var ev=InputEventKey.new()
 ev.keycode=key;ev.pressed=down
 Input.parse_input_event(ev);Input.flush_buffered_events()
func expect(ok,label):
 if not ok:failed=true
 print("PASS " if ok else "FAIL ",label)
func run():
 var g=load("res://main.tscn").instantiate()
 root.add_child(g);g.set_process(false)
 g.started=true;g.room=6.;g.street.show();g.house.hide();g.storm.delay=100.
 for fps in [20,30,60,120]:
  var dt=1./fps
  g.dist=4.;g.side=0.
  press(KEY_W,true)
  for i in ceili(.24*fps):g.render_state(dt)
  expect(g.arm_drive>.999,"full swing "+str(fps))
  press(KEY_W,false)
  var last=g.arm_drive
  var monotone=true
  for i in ceili(.1*fps):
   g.render_state(dt)
   monotone=monotone and g.hands[0].visible and g.arm_drive<last
   last=g.arm_drive
  press(KEY_W,true);g.render_state(dt)
  expect(monotone and last<g.arm_drive and g.arm_drive<1.,"reverse while settling "+str(fps))
  g.stunned=.48
  for i in ceili(.32*fps):g.render_state(dt)
  expect(not g.hands[0].visible and not g.sound[689180].playing,"stun "+str(fps))
  g.stunned=0.;g.dist=28.8
  for i in fps:g.render_state(dt)
  expect(g.dist<29.72 and g.dist>29.5 and not g.hands[1].visible and not g.sound[689180].playing,"rubble "+str(fps))
  press(KEY_W,false)
 for hand in g.hands:
  var clearance=INF
  for m in hand.find_children("*","MeshInstance3D",true,false):
   var tr=g.cam.global_transform.affine_inverse()*m.global_transform
   for k in m.mesh.get_surface_count():
    for v in m.mesh.surface_get_arrays(k)[Mesh.ARRAY_VERTEX]:
     var p=tr*v
     clearance=minf(clearance,p.z*tan(deg_to_rad(g.cam.fov*.5))-p.y)
  expect(clearance>0. and clearance<1.,"below frame at rest, margin "+str(clearance))
 g.queue_free()
 await create_timer(.55).timeout
 for i in 4:await process_frame
 quit(int(failed))
