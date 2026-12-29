extends SceneTree
var failures=0
var checks=0
var game
func _initialize():
 call_deferred("verify")
func check(ok,label):
 checks+=1
 if not ok:failures+=1
 print("PASS " if ok else "FAIL ",label)
func press(key,down):
 var ev=InputEventKey.new()
 ev.keycode=key
 ev.pressed=down
 Input.parse_input_event(ev)
 Input.flush_buffered_events()
func hit(key):
 press(key,true)
 press(key,false)
func verify():
 game=load("res://main.tscn").instantiate()
 root.add_child(game)
 game.set_process(false)
 check(not game.started and not game.sound[87962].playing,"quiet menu")
 check(game.family.size()==3 and game.hands.size()==2,"family and two POV arms")
 for a in game.family:
  check(a[1].has_animation("Run") and a[1].has_animation("Wait"),"pose clips "+str(a[2].name))
  var sk=a[2]
  var l=sk.find_bone("hand_l")
  var r=sk.find_bone("hand_r")
  var track=[]
  for t in 20:
   game.pose(a,t*.05,true)
   var h=sk.get_bone_global_pose(l).origin.z-sk.get_bone_global_pose(r).origin.z
   track.append(h)
  check(track.min()<-.16 and track.max()>.16,"arm exchange %.3f to %.3f m"%[track.min(),track.max()])
  game.pose(a,0.,false)
 hit(KEY_F)
 check(game.storm.quiet,"flash attenuation")
 hit(KEY_ENTER)
 check(game.started and game.sound[87962].playing,"Enter starts siren")
 for i in 82:game.render_state(.05)
 check(not game.street.visible and game.house.visible,"wait for W at door")
 press(KEY_W,true)
 for i in 165:game.render_state(.05)
 check(game.street.visible and not game.house.visible and game.dist>1.,"door opens route")
 check(game.sound[689180].playing and game.sound[363092].playing and game.sound[491405].playing,"street mix")
 check(game.storm.wave>0 and game.sound[173945].playing,"first blast and panic")
 game.stunned=0.;game.storm.delay=100.
 var rises=[]
 for t in 14:
  game.render_state(.05)
  rises.append(game.hands[0].position.y-game.hands[1].position.y)
 check(rises.min()<-.15 and rises.max()>.15,"alternating POV sleeves")
 press(KEY_W,false)
 var d=game.dist
 game.render_state(.05)
 check(game.hands[1].visible and game.arm_drive>0. and game.arm_drive<1. and not game.sound[689180].playing,"footsteps stop before sleeves settle")
 for i in 6:game.render_state(.05)
 check(is_equal_approx(d,game.dist) and not game.hands[1].visible and not game.sound[689180].playing,"stationary hands and steps")
 check(game.family[2][1].assigned_animation=="Wait","brother waits")
 var before_idle=game.elapsed
 for j in 3:
  var person=game.family[j]
  var sk=person[2]
  var ankle=sk.find_bone("foot_l")
  var neck=sk.find_bone("neck_01")
  var origin=sk.get_bone_global_pose(ankle).origin
  var start_q=sk.get_bone_pose_rotation(neck)
  var travel=0.
  var slip=0.
  var jump=0.
  var last=start_q
  for sample in 151:
   game.elapsed=before_idle+sample*.025
   game.pose(person,0.,false)
   var q=sk.get_bone_pose_rotation(neck)
   travel=maxf(travel,q.angle_to(start_q))
   jump=maxf(jump,q.angle_to(last))
   slip=maxf(slip,origin.distance_to(sk.get_bone_global_pose(ankle).origin))
   last=q
  print("IDLE ",j," travel ",travel," slip ",slip," jump ",jump)
  check(travel>.1 and jump<.05 and slip<.001,"idle motion and footing "+str(j))
  game.elapsed=before_idle
 game.dist=29.70
 press(KEY_W,true)
 game.render_state(.05)
 check(game.dist<=29.71,"rubble blocks lane")
 press(KEY_A,true)
 for i in 19:game.render_state(.05)
 press(KEY_A,false)
 check(game.dist>30.5 and game.side<-.9 and game.family[2][1].assigned_animation=="Run","A and W resume")
 game.dist=63.95
 game.render_state(.1)
 check(game.dist>64 and not game.waiting,"no checkpoint stop")
 for sample in [[-4.5,17,"Električka"],[4.5,25,"Oheň"],[5.1,4,"Múr"],[5.4,35,"Obrubník"]]:
  check(game.road_path.hit(sample[0],sample[1])==sample[2],sample[2])
 for k in game.road_path.forks:
  var dir=game.road_path.forks[k]
  for sign_x in [-1,1]:
   game.road_path.forks[k]=sign_x
   var clear=true
   for q in range(-150,151):
    var z=k+q*.1
    for j in 3:
     if game.road_path.hit(game.road_path.family_x(z,j),z,.23)!="":clear=false
   check(clear,"branch "+str(k)+" "+str(sign_x))
  game.road_path.forks[k]=dir
 press(KEY_W,false)
 press(KEY_A,true)
 var prev=game.side
 game.render_state(.1)
 check(game.side==prev,"stationary A locked")
 game.waiting=true;press(KEY_W,true)
 game.render_state(.1)
 check(game.side==prev,"waiting A locked")
 game.waiting=false;press(KEY_W,false);press(KEY_A,false)
 d=game.dist
 press(KEY_S,true);game.render_state(.1);press(KEY_S,false)
 check(game.dist<d,"reverse")
 game.storm.update(0.,0)
 for tick in 3:await physics_frame
 hit(KEY_ESCAPE)
 var frozen=game.elapsed
 game.render_state(.2)
 check(game.menu.visible and game.elapsed==frozen and game.sound[363092].stream_paused,"pause freezes scene and sound")
 hit(KEY_ESCAPE)
 check(not game.menu.visible and not game.sound[363092].stream_paused,"resume")
 check(game.sound[363092] is AudioStreamPlayer3D and game.sound[363092].position.is_equal_approx(game.storm.rig[floori(game.dist/16.)%game.storm.rig.size()].position) and game.sound[363092].position!=game.sound[491405].position,"distinct fire and crowd sources")
 check(game.sound[491405] is AudioStreamPlayer3D and game.sound[165910] is AudioStreamPlayer3D and game.sound[173945] is AudioStreamPlayer3D,"spatial fire blast crowd")
 game.dist=15.99;game.render_state(.01)
 var houses={}
 for home in game.route:houses[home.position]=home
 press(KEY_W,true);game.render_state(.01);press(KEY_W,false)
 var stable=0
 for home in game.route:
  if houses.get(home.position)==home and home.visible:stable+=1
 check(game.block==1 and stable==18,"same 18 facades across 16 m")
 for center in game.road_path.LANES:
  var dir=game.road_path.LANES[center]
  var outward=KEY_D if dir>0 else KEY_A
  var inward=KEY_A if dir>0 else KEY_D
  game.storm.delay=30.;game.stunned=0.
  game.dist=center-5.;game.side=0.
  game.render_state(0.)
  var slot=posmod(2*(center/16)+int(dir>0),20)
  var home=game.route[slot]
  var origin=home.position
  press(KEY_W,true);press(outward,true)
  for tick in 72:game.render_state(.05)
  press(outward,false)
  check(game.side*dir>11. and game.side*dir<11.22 and game.contact(dir*11.3,center)=="Sutiny","entry and rubble "+str(center))
  check(home.position==origin and origin.x==40.*dir and game.lanes[center].visible,"stable junction "+str(center))
  check(game.contact(dir*7.,center+6.)=="Obrubník" and game.contact(-dir*7.,center)=="Obrubník","sidewalk edges "+str(center))
  press(inward,true)
  for tick in 100:
   game.render_state(.05)
   if game.side*dir<3.:break
  press(inward,false);press(KEY_W,false)
  check(game.side*dir<3. and game.dist>center+6.,"return to route "+str(center))
 game.dist=384.;game.saved=0;game.render_state(.01)
 check(game.ending==0. and game.fade.color.a>.99,"end at 384")
 game.render_state(4.)
 check(game.blood.visible and "Braček" in game.caption.text and game.sound[476898].playing,"ending family and audio")
 game.render_state(12.)
 check(game.cam.cull_mask==0 and not game.blood.visible,"ending credits")
 check(game.sound[209769] is AudioStreamPlayer3D and game.sound[209769].stream.get_length()>2.,"distant blast 3D")
 check(game.sound[87962].stream.loop and game.sound[87962].stream.get_length()>60.,"mechanical siren loop")
 check(not game.sound[476898].stream.loop and game.sound[476898].stream.get_length()>4.,"child voice one shot")
 print("RESULT ",checks-failures,"/",checks)
 game.queue_free()
 for i in 4:await process_frame
 await create_timer(.5).timeout
 quit(1 if failures else 0)
