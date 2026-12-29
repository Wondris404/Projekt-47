extends Node3D
var cam=Camera3D.new()
var arm=SpringArm3D.new()
var root=Node3D.new()
var avatar
var animator
var shape=PhysicsShapeQueryParameters3D.new()
var pos=Vector3(-6340,6.62,3)
var route=[Vector2(-6340,3),Vector2(-2550,3)]

var travel=0.0
var testing="--test" in OS.get_cmdline_user_args()
var active=false
var idx=1
var yaw=-PI/2
var orbit=0.0
func model(file):
 var doc=GLTFDocument.new()
 var state=GLTFState.new()
 var err=doc.append_from_file("res://"+file+".glb",state)
 if err!=OK: get_tree().quit(2)
 return doc.generate_scene(state)
func _ready():
 for i in range(1,61):
  var a=i*PI/120
  route.append(Vector2(-2550+63*sin(a),-60+63*cos(a)))
 route.append_array([Vector2(-2487,-195),Vector2(-1250,-168.04),Vector2(-1250,-3122)])
 var inside=[Vector2(-1242,-3122),Vector2(-1238,-3122),Vector2(-1234,-3123.6),Vector2(-1232.694,-3123.6),Vector2(-1232.694,-3120.43),Vector2(-1231.594,-3120.43),Vector2(-1231.594,-3123.61),Vector2(-1237.987,-3123.61),Vector2(-1237.987,-3125.2),Vector2(-1242.66,-3125.2)]
 route.append_array(inside)
 inside.pop_back()
 inside.reverse()
 route.append_array(inside)
 route.append_array([Vector2(-1250,-3122),Vector2(-1250,-168.04),Vector2(6350,-5.60),Vector2(6350,3090)])
 park_fleet()
 var world=model("Route")
 add_child(world)
 var extra=model("Extra")
 world.add_child(extra)
 windows41=extra.find_children("*","AnimationPlayer",true,false)[0]
 windows41.get_animation("Window41").loop_mode=Animation.LOOP_LINEAR
 windows41.play("Window41")
 residents41=extra.find_children("*","Skeleton3D",true,false)
 for z in [-3127,-3117]:
  var body=StaticBody3D.new()
  var solid=CollisionShape3D.new()
  solid.shape=CapsuleShape3D.new()
  solid.shape.radius=.29
  solid.shape.height=1.77
  body.add_child(solid)
  body.position=Vector3(-1243,5.165,z)
  add_child(body)
 patrol=model("Patrol")
 add_child(patrol)
 patrol.position=Vector3(-1253,4.264,-3122)
 wheels=patrol.find_children("Wheel*","MeshInstance3D",true,false)
 print("Wheels ",wheels.size())
 assert(wheels.size()==4)
 for o in world.find_children("*","MeshInstance3D",true,false):
  if o.mesh:
   materials(o)
   for k in o.mesh.get_surface_count():
    var material=o.mesh.surface_get_material(k)
    if material and material.resource_name=="MAT_Map_Urban":urban36=material
   if o.name.begins_with("LOD_35"):
    distant.append(o)
    continue
   if o.skin or o.name.begins_with("SM_Gear_"):continue
   if o.name.begins_with("SM_33_House"):close_houses.append(o)
   o.create_trimesh_collision()
   for c in o.find_children("*","CollisionShape3D",true,false):c.shape.backface_collision=true
 for house in close_houses:
  var center=house.to_global(house.get_aabb().get_center())
  var match35=null
  for proxy in distant:
   if center.distance_to(proxy.global_position)<.15:match35=proxy
  if not match35 or match35.has_meta("paired"):
   push_error("Unpaired "+house.name+str(center))
   get_tree().quit(35)
   return
  match35.set_meta("paired",true)
  pairs.append([house,match35,center])
 print("Pairs ",pairs.size()," proxies ",distant.size())
 if pairs.size()!=17 or distant.size()!=17:
  get_tree().quit(36)
  return
 if not urban36:
  print("Missing shared terrain")
  get_tree().quit(38)
  return
 add_child(door36)
 door36.position=Vector3(-1237.543,8.451,-3124.14)
 var leaf=model("Door")
 door36.add_child(leaf)
 leaf.position=-door36.position
 var solid=CollisionShape3D.new()
 solid.shape=BoxShape3D.new()
 solid.shape.size=Vector3(.888,2.074,.066)
 solid.position=Vector3(-.444,1.046,0)
 door36.add_child(solid)
 stream36(pos)
 var capsule=CapsuleShape3D.new()
 capsule.radius=.21
 capsule.height=1.53
 shape.shape=capsule
 add_child(root)
 avatar=model("Stride")
 root.add_child(avatar)
 for obj in avatar.find_children("*","MeshInstance3D",true,false):
  if "hat" in obj.name.to_lower():obj.visible=false
  for i in obj.mesh.get_surface_count():
   var mat=obj.mesh.surface_get_material(i)
   if mat and "suit" in mat.resource_name:
    var jacket=mat.duplicate()
    jacket.albedo_texture=null
    jacket.albedo_color=Color("#b94c23")
    jacket.metallic=0.
    jacket.roughness=.85
    obj.set_surface_override_material(i,jacket)
 var fill=OmniLight3D.new()
 fill.name="PlayerFill"
 root.add_child(fill)
 fill.position=Vector3(0,2.1,0)
 fill.omni_range=2.8
 fill.light_energy=.78
 fill.visible=dark
 animator=avatar.find_children("*","AnimationPlayer",true,false)[0]
 print(animator.get_animation_list())
 animator.play("Stride29")
 animator.pause()
 root.add_child(arm)
 arm.position.y=1.22
 arm.spring_length=sqrt(12.8)
 arm.margin=.15
 arm.add_child(cam)
 cam.fov=60
 var sun=DirectionalLight3D.new()
 add_child(sun)
 sun.rotation_degrees=Vector3(-43,-32,0)
 sun.shadow_enabled=true
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
 var env=Environment.new()
 env.background_mode=Environment.BG_SKY
 env.sky=Sky.new()
 env.sky.sky_material=ProceduralSkyMaterial.new()
 env.tonemap_mode=Environment.TONE_MAPPER_AGX
 env.fog_enabled=true
 env.fog_density=.001
 cam.far=850
 var we=WorldEnvironment.new()
 we.environment=env
 add_child(we)
 cam.environment=env
 add_child(model("Nosing"))
 rig38=avatar.find_children("*","Skeleton3D",true,false)[0]
 add_child(model("Compass"))
 setup40()
 street46()
 change66(0)
 stroll46(0.)
 var fixture=model("Sconce")
 add_child(fixture)
 var lamp=OmniLight3D.new()
 lamp.name="Sconce37"
 lamp.position=Vector3(-1238.93,10.17,-3124.52)
 lamp.light_color=Color("#ffce88")
 lamp.light_energy=1.65
 lamp.omni_range=3.1
 lamp.shadow_enabled=true
 lamp.distance_fade_enabled=true
 lamp.distance_fade_begin=22
 add_child(lamp)
 lighting(env,sun)
 await get_tree().physics_frame
 await get_tree().physics_frame
 if "--forward35" in OS.get_cmdline_user_args():
  reset(64)
  for tick in range(3):await RenderingServer.frame_post_draw
  var start35=Time.get_ticks_usec()
  for tick in range(5):await RenderingServer.frame_post_draw
  print("Forward ms ",(Time.get_ticks_usec()-start35)/5000.0)
  get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../Forward.png"))
  get_tree().quit()
  return
 if "--shoot" in OS.get_cmdline_user_args():
  for state in [false,true]:
   night(state)
   reset(64)
   for tick in range(4):await RenderingServer.frame_post_draw
   var start=Time.get_ticks_usec()
   for direction in [1,-1]:
    start=Time.get_ticks_usec()
    for tick in range(5):
     pos.x+=direction*.08
     travel+=.08
     pose(true)
     await RenderingServer.frame_post_draw
    print("night=",state," dir=",direction," ms/frame=",(Time.get_ticks_usec()-start)/5000.0," triangles ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
   get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../"+("Noc" if dark else "Den")+".png"))
   pos.x=-1243.5
   pos.y=4.28
   pose(false)
   for tick in range(3):await RenderingServer.frame_post_draw
   get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../Chodnik"+str(state)+".png"))
   yaw=.5
   pos.x=-1244
   elapsed=-.9
   pose(false)
   for tick in range(4):await RenderingServer.frame_post_draw
   get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../Ulica"+str(state)+".png"))
  get_tree().quit()
  return
 if testing:
  for pair in pairs:
   for dist in [160,174,176,166,164]:
    switch35(pair[2]+Vector3.UP*dist)
    if pair[0].visible==pair[1].visible or pair[0].visible!=(dist in [160,174,164]):
     get_tree().quit(37)
     return
  print("PASS 85 LOD checks")
  for spot in [Vector3(-1243,4.28,-3127),Vector3(-1243,4.28,-3117),Vector3(-1253,4.26,-3122)]:
   var ground=get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(spot+Vector3.UP*.15,spot-Vector3.UP*.4))
   print("Ground ",spot," ",ground.get("position")," ",ground.collider.get_parent().name if ground else "gap")
  pose(false)
  for i in range(4):
   night(i>=2)
   if not check():
    get_tree().quit(1)
    return
   route.reverse()
  reset(0)
  for tick in range(5):await get_tree().physics_frame
  print("camera offset ",cam.global_position-pos," FOV ",cam.fov," arm ",arm.get_hit_length())
  if abs(arm.get_hit_length()-sqrt(12.8))>.04:
   get_tree().quit(4)
   return
  reset(64)
  moving=true
  active=true
  for tick in range(4200):
   _physics_process(1.0/60)
   if not moving or idx>=85:break
  samples37.sort()
  print("Queue samples ",samples37.size()," p95 us ",samples37[int(samples37.size()*.95)]," max us ",pump_max37)
  print("Hinge max ",largest36," final ",door36.rotation.y)
  if largest36<1.53 or abs(door36.rotation.y)>.001:get_tree().quit(39);return
  print("Door + apartment + return next target ",idx," ",pos)
  active=false
  if idx<85:
   get_tree().quit(5)
   return
  get_tree().quit(0)
 else:
  reset(0)
  active=true
  Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
  if not testing:launch()
func step(p):
 if last36.distance_squared_to(pos)>1024:stream36(pos)
 if checking36:
  pump37()
  open36(pos,1.0)

 var space=get_world_3d().direct_space_state
 var v=Vector3(p.x,pos.y,p.y)
 var hit=space.intersect_ray(PhysicsRayQueryParameters3D.create(v+Vector3.UP*.243,v-Vector3.UP*.265))
 if hit.is_empty():
  if testing:print("gap ",v)
  return false
 shape.transform=Transform3D(Basis.IDENTITY,hit.position+Vector3.UP*.985)
 var blocks=space.intersect_shape(shape,1)
 if blocks.size():
  if testing:print("collision ",hit.position," ",blocks[0].collider.get_parent().name)
  return false
 if walker40 and hit.position.distance_to(walker40.position)<.64 and hit.position.distance_to(walker40.position)<=pos.distance_to(walker40.position):return false
 travel+=pos.distance_to(hit.position)
 pos=hit.position
 return true
func check():
 checking36=true
 var count=0
 for target in route:
  var start=Vector2(pos.x,pos.z)
  var n=maxi(1,ceili(start.distance_to(target)/(.04 if target.y < -3100 and start.y < -3100 else .30)))
  for i in range(1,n+1):
   if not step(start.lerp(target,float(i)/n)):return false
   if i%10==0 or i==n:
    facing=atan2(start.x-target.x,start.y-target.y)
    yaw=facing
    pose(true)
    if root.position.length()+4>8192:return false
   count+=1
 checking36=false
 print("Tile stats ",loaded36.size()," peak ",peak36," loads ",loads36," frees ",frees36," max us ",max36)
 print("PASS ",count," ",pos," distance ",travel)
 return true

var moving=false
var facing=0.0
const SIZE=1.75/1.9001
var rest58=[]
func pose(walking):
 root.position=pos
 if rest58.is_empty():
  animator.seek(0.,true)
  for i in rig38.get_bone_count():rest58.append(rig38.get_bone_pose(i))
 var phase=fposmod(travel/SIZE,1.)
 animator.seek((1.+phase*24.)/30.,true)
 var weight=smoothstep(0.,1.,step_blend)
 if weight<1.:
  for i in rest58.size():
   rig38.set_bone_pose(i,rest58[i].interpolate_with(rig38.get_bone_pose(i),weight))
 var rot=Basis(Vector3.UP,facing+PI/2).scaled(Vector3.ONE*SIZE)
 avatar.transform=Transform3D(rot,-(rot*Vector3(0,.002,.14)))
 stair38()
 relaxed_arms44(walking)
 if abs(pos.x+1232.144)<1.07 and pos.z> -3120.96 and pos.z< -3120.09 and abs(pos.y-6.371)<.01:
  correct39()
 arm.rotation=Vector3(-atan(.5),yaw+orbit,0)

func _input(e):
 if hud and hud.riding:return
 if not active:return
 if e is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
  yaw-=e.relative.x*.003*sensitivity
 if e is InputEventMouseButton:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
 if e is InputEventKey and e.pressed and not e.echo:
  match e.keycode:
   KEY_F8:
    change66(shift66+1)
    if hud:hud.notify("Skupina %d / 30"%[shift66+1])
   KEY_N:night(not dark)
   KEY_ESCAPE:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
   KEY_T:
    if not moving and Vector2(pos.x,pos.z).distance_to(route[-1])<.01:reset(0)
    moving=not moving
   KEY_R:reset(0)
   KEY_H:reset(64)
   KEY_B:reset(62)
   KEY_P:reset(route.size()-2)

func reset(i):
 var a=route[i]
 pos=Vector3(a.x,6.62 if i==0 else 4.26,a.y)
 stream36(pos)
 idx=i+1
 moving=false
 var d=route[idx]-a
 yaw=atan2(-d.x,-d.y)
 facing=yaw
 pose(false)

func _physics_process(dt):
 if patrol:traffic(dt)
 if active:walk40(dt)
 if active:stroll46(dt)
 if hud and hud.riding:
  kit.update(self,dt,false)
  return
 if not active:return
 open36(pos,dt)
 var axis=Input.get_vector("left43","right43","up43","down43") if hud else Vector2.ZERO
 if axis.length()>0:moving=false
 var prev=pos
 var here=Vector2(pos.x,pos.z)
 if moving:
  var dir=route[idx]-here
  if dir.length()<.001:
   idx+=1
   if idx>=route.size():
    idx=route.size()-1
    moving=false
   return
  var fast=Input.is_key_pressed(KEY_SHIFT) and here.y > -3100
  var n=60 if fast else 1
  for i in n:
   var target=here.move_toward(route[idx],minf(dt*(12 if fast else 1.25),.22))
   if not step(target):
    moving=false
    break
   here=target
   if here==route[idx]:break
  yaw=lerp_angle(yaw,atan2(-dir.x,-dir.y),.16)
 elif axis.length()>0:
  var offset=axis.normalized().rotated(-yaw)*minf(.06,dt*1.25)
  if not step(here+offset):
   if not step(here+Vector2(offset.x,0)):step(here+Vector2(0,offset.y))
 if hud:hud.on_foot(dt,Vector2(pos.x-prev.x,pos.z-prev.z).length())
 if pos!=prev:facing=lerp_angle(facing,atan2(prev.x-pos.x,prev.z-pos.z),.22)
 step_blend=move_toward(step_blend,float(pos!=prev),dt*5.5)
 breath+=dt*2.7
 pose(pos!=prev)
 if hud:kit.update(self,dt,pos!=prev)

var sky_env:Environment
var solar:DirectionalLight3D
var fixtures=[]
var dark=false
func light(p,energy,reach):
 var l=OmniLight3D.new()
 add_child(l)
 l.position=p
 l.light_color=Color("#ffce88")
 l.light_energy=energy
 l.omni_range=reach
 l.distance_fade_enabled=true
 l.distance_fade_begin=65
 l.distance_fade_length=35
 fixtures.append(l)
func lighting(env,sun):
 sky_env=env
 solar=sun
 sun.directional_shadow_split_1=.035
 sun.directional_shadow_split_2=.14
 sun.directional_shadow_split_3=.4
 sun.directional_shadow_max_distance=135
 sun.light_angular_distance=.5
 env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
 env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
 env.ssao_enabled=true
 env.ssao_intensity=.45
 env.ssao_radius=.75
 env.fog_density=.0018
 for p in [Vector3(-1250,6,-3122),Vector3(-1239,10,-3127)]:
  var probe=ReflectionProbe.new()
  probe.size=Vector3(24,7,30) if p.y==6 else Vector3(6,3,7)
  probe.position=p
  probe.box_projection=true
  probe.interior=p.y>7
  add_child(probe)
 for i in range(125):light(Vector3(-6335+i*30,12,9 if i%2==0 else -9),7,13)
 for i in range(238):
  var x=-835+i*29.993
  light(Vector3(x,10,-150.1+(x+835)*2/93+(20 if i%2 else 0)),7,14)
 for i in [-1,1]:
  light(Vector3(-1242.6,6.5,-3122+i*.9),2.1,5)
  light(Vector3(-1244,8,-3122+i*9),8,12)
 for y in [6.8,10.8]:
  for x in [-1239,-1235,-1231]:light(Vector3(x,y,-3122),1.3,5)
 light(Vector3(-1239,10.7,-3127),2.7,6)
 night(false)
func night(value):
 dark=value
 sky_env.ambient_light_sky_contribution=.55
 sky_env.ambient_light_color=Color("#344260") if dark else Color("#cbd7e3")
 if root.has_node("PlayerFill"):root.get_node("PlayerFill").visible=dark
 solar.light_energy=.018 if dark else .83
 var sk=sky_env.sky.sky_material
 sk.sky_energy_multiplier=.035 if dark else .65
 sk.ground_energy_multiplier=.022 if dark else .48
 sky_env.fog_light_color=Color("#111932") if dark else Color("#b4cfe4")
 for l in fixtures:l.visible=dark or (l.position.x>-1241 and l.position.z<-3118)

var patrol
var wheels=[]
var elapsed=0.0
func traffic(dt):
 if hud and hud.car_step(dt):return
 elapsed+=dt
 var z=-3122+42*sin(elapsed*.14)
 var distance=z-patrol.position.z
 patrol.position.z=z
 for w in wheels:w.rotate_x(distance/.348)
func materials(o):
 for i in o.mesh.get_surface_count():
  var m=o.mesh.surface_get_material(i)
  if not m is StandardMaterial3D:continue
  var label=m.resource_name.to_lower()
  for color in ["6b443c","4e332e","d9c6a6","c3c9ad","3f3834","8a3a32"]:
   if color in label:m.albedo_color=Color("#"+color)
  if "glass" in label:
   m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
   m.albedo_color.a=.29
  if "leaf" in label or "leaves" in label:m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR

var close_houses=[]
var distant=[]
var pairs=[]
func switch35(eye):
 for pair in pairs:
  var near35=eye.distance_squared_to(pair[2]) < (30625 if pair[0].visible else 27225)*detail*detail
  pair[0].visible=near35
  pair[1].visible=not near35

func _process(_dt):
 pump37()
 switch35(cam.global_position)

var terrain36=JSON.parse_string(FileAccess.get_file_as_string("res://tiles.json"))
var urban36
var loaded36={}
var last36=Vector3.INF
var loads36=0
var frees36=0
var peak36=0
var max36=0
var checking36=false
var door36=StaticBody3D.new()
var largest36=0.0
func open36(point,dt):
 var delta36=point-door36.position
 var opening=(door_requested or moving or testing) and abs(delta36.y)<.8 and Vector2(delta36.x+.444,delta36.z).length()<2.1
 door36.rotation.y=move_toward(door36.rotation.y,-PI/2 if opening else 0.0,dt*3.1)
 PhysicsServer3D.body_set_state(door36.get_rid(),PhysicsServer3D.BODY_STATE_TRANSFORM,door36.global_transform)
 largest36=maxf(largest36,abs(door36.rotation.y))
var pending37=[]
var retired37=[]
var pump_max37=0
var samples37=[]
func stream36(point):
 pending37.clear()
 retired37.clear()
 last36=point
 var t=Time.get_ticks_usec()
 for tile in terrain36:
  var id=tile[0]
  var dx=point.x-clampf(point.x,tile[1],tile[3])
  var dz=point.z-clampf(point.z,tile[2],tile[4])
  var d=dx*dx+dz*dz
  if loaded36.has(id):
   if d>pow(1100*detail,2):retired37.append(id)
  elif d<pow(950*detail,2):
   if d<4096:load37(id)
   else:pending37.append([d,id])
 while loaded36.size()>16 and not retired37.is_empty():
  var stale=retired37.pop_front()
  loaded36[stale].free()
  loaded36.erase(stale)
  frees36+=1
 pending37.sort_custom(func(a,b):return a[0]<b[0])
 max36=maxi(max36,Time.get_ticks_usec()-t)

func pump37():
 if pending37.is_empty() and retired37.is_empty():return
 var start=Time.get_ticks_usec()
 if not pending37.is_empty():
  load37(pending37.pop_front()[1])
 else:
  var id=retired37.pop_front()
  loaded36[id].free()
  loaded36.erase(id)
  frees36+=1
 var elapsed37=Time.get_ticks_usec()-start
 pump_max37=maxi(pump_max37,elapsed37)
 if testing:samples37.append(elapsed37)

func load37(id):
 var piece=model(id)
 add_child(piece)
 for obj in piece.find_children("*","MeshInstance3D",true,false):
  for k in obj.mesh.get_surface_count():
   if obj.mesh.surface_get_material(k).resource_name=="MAT_Map_Urban":obj.mesh.surface_set_material(k,urban36)
  obj.create_trimesh_collision()
  for c in obj.find_children("*","CollisionShape3D",true,false):c.shape.backface_collision=true
 loaded36[id]=piece
 loads36+=1
 peak36=maxi(peak36,loaded36.size())

var rig38:Skeleton3D
var contact38=[]
func aim38(bone,child,goal):
 var p=rig38.get_bone_global_pose(bone)
 var v=rig38.get_bone_global_pose(child).origin-p.origin
 p.basis=Basis(Quaternion(v.normalized(),(goal-p.origin).normalized()))*p.basis
 rig38.set_bone_global_pose(bone,p)

func stair38():
 contact38.clear()
 if abs(pos.x+1232.14)>1.1 or pos.z< -3123.65 or pos.z> -3120.40:return
 var first=pos.x< -1232.14
 var sign38=1.0 if first else -1.0
 var base=4.291 if first else 6.371
 var edge=-3123.289 if first else -3120.881
 var t=(pos.z-edge)*sign38/.219
 if t< -2.03 or t>12.2 or abs(pos.y-base-clampf(t+.5,0,11)*.18909)>.17:return
 var blend=smoothstep(-2.03,-.74,t)*(1.0-smoothstep(11.25,12.2,t))
 var n=floori(t+.5)
 var u=t+.5-n
 var up=Vector3(0,0,sign38)
 var forward=Vector3(-sin(facing),0,-cos(facing))
 var ascent=forward.dot(up)>0
 var track=clampf(t,0,11)
 root.position.y=lerpf(pos.y,base+track*.18909-.155,blend)
 var local_inv=rig38.global_transform.affine_inverse()
 var knee_dir=(local_inv.basis*forward).normalized()
 for k in 2:
  var suffix="_l" if k==0 else "_r"
  var a=rig38.find_bone("thigh"+suffix)
  var b=rig38.find_bone("calf"+suffix)
  var c=rig38.find_bone("foot"+suffix)
  var planted=posmod(n,2)==k
  var stride=n if planted else n-1+2*smoothstep(.22,.78,u)
  var lift=0.0 if planted else .055*sin(PI*u)
  var level=clampi(n,0,11) if planted else lerpf(clampf(n-1,0,11),clampf(n+1,0,11),smoothstep(.0,.32,u))
  var target=Vector3(pos.x+sign38*(1 if ascent else -1)*(.115 if k==0 else -.115),base+level*.18909+.105+lift,edge+sign38*((stride-.5)*.219+(-.148 if ascent else -.011)))
  var hip=rig38.get_bone_global_pose(a).origin
  var knee=rig38.get_bone_global_pose(b).origin
  var foot=rig38.get_bone_global_pose(c)
  var goal=foot.origin.lerp(local_inv*target,blend)
  var dir=(goal-hip).normalized()
  var l=hip.distance_to(knee)
  var r=knee.distance_to(foot.origin)
  var length=minf(l+r-.0001,goal.distance_to(hip))
  var along=(length*length+l*l-r*r)/(2*length)
  var pole=(knee_dir-dir*dir.dot(knee_dir)).normalized()
  var mid=hip+dir*along+pole*sqrt(maxf(0,l*l-along*along))
  aim38(a,b,mid)
  aim38(b,c,goal)
  var out=rig38.get_bone_global_pose(c)
  out.basis=foot.basis
  rig38.set_bone_global_pose(c,out)
  if planted and blend>.999:
   contact38.append([target,rig38.global_transform*rig38.get_bone_global_pose(c).origin])

var mesh
var arr
func correct39():
 var rig=rig38
 if mesh==null:
  for obj in avatar.find_children("*","MeshInstance3D",true,false):
   if "shoes" in obj.name:mesh=obj
  arr=mesh.mesh.surface_get_arrays(0)
 var transforms={}
 var lowest=100.0
 for i in range(0,arr[Mesh.ARRAY_VERTEX].size(),12):
  var w=Vector3.ZERO
  for j in 4:
   var idx=i*4+j
   var weight=arr[Mesh.ARRAY_WEIGHTS][idx]
   if weight<.00001:continue
   var bone=arr[Mesh.ARRAY_BONES][idx]
   if not transforms.has(bone):
    var id=mesh.skin.get_bind_bone(bone)
    if id<0:id=rig.find_bone(mesh.skin.get_bind_name(bone))
    transforms[bone]=rig.get_bone_global_pose(id)*mesh.skin.get_bind_pose(bone)
   w+=(transforms[bone]*arr[Mesh.ARRAY_VERTEX][i])*weight
  w=rig.global_transform*w
  lowest=minf(lowest,w.y)
 root.position.y+=clampf(6.375-lowest,-.024,.065)*smoothstep(-3120.96,-3120.86,pos.z)

var walker40=Node3D.new()
var officer40
var clip40
var waiting44=0.
var clock40=0.
func setup40():
 var posts=model("Posts")
 add_child(posts)
 for obj in posts.find_children("*","MeshInstance3D",true,false):obj.create_trimesh_collision()
 add_child(walker40)
 officer40=model("Stride")
 walker40.add_child(officer40)
 clip40=officer40.find_children("*","AnimationPlayer",true,false)[0]
 clip40.play("Stride29")
 clip40.pause()
 walk40(0.)
func walk40(dt):
 walker40.visible=pos.distance_squared_to(Vector3(-1244,4.28,-3127))<6400
 if not walker40.visible and dt>0:return
 var t=fposmod(clock40+dt,16.)
 var leg=fmod(t,8.)
 var u=minf(leg/7.2,1.)
 var next=Vector3(-1244,4.28,-3123.55-9*SIZE*(u if t<8 else 1-u))
 if next.distance_to(pos)<.71 and next.distance_to(pos)<walker40.position.distance_to(pos):
  waiting44+=dt
  if waiting44>=2.:
   clock40=fposmod(15.2-clock40,16.)
   waiting44=0.
  return
 waiting44=0.
 clock40=t
 walker40.position=next
 var origin=Vector3(0,.002,.14)
 clip40.seek((1.+fmod(u*9,1.)*24.)/30.,true)
 var angle=PI*.5+PI*(smoothstep(7.2,8.,leg)+(0 if t<8 else 1))
 var rot=Basis(Vector3.UP,angle).scaled(Vector3.ONE*SIZE)
 officer40.transform=Transform3D(rot,-(rot*origin))

 if leg>7.2:
  var phase42=(leg-7.2)/.8
  var sink=.065*sin(PI*phase42)
  officer40.position.y-=sink
  turn41(phase42,sink)

var windows41
var residents41
func turn41(u,sink):
 var rig=officer40.find_children("*","Skeleton3D",true,false)[0]
 for k in 2:
  var phase=clampf(4*u-2*floor(2*u)-k,0.,1.)
  var lift=.069*pow(sin(PI*phase),2)
  # Each ankle changes its heading only while lifted.
  var step1=smoothstep(.03,.97,4*u-k)
  var step2=smoothstep(.03,.97,4*u-2-k)
  var target_angle=PI*((step1+2*step2) if k==0 else (2*step1+step2))/3
  var pivot=Basis(Vector3.UP,target_angle-PI*smoothstep(0.,1.,u))
  var suffix="_l" if k==0 else "_r"
  var a=rig.find_bone("thigh"+suffix)
  var b=rig.find_bone("calf"+suffix)
  var c=rig.find_bone("foot"+suffix)
  var knee_dir=rig.global_transform.basis.inverse()*(officer40.global_basis.x.normalized())
  var hip=rig.get_bone_global_pose(a).origin
  var knee=rig.get_bone_global_pose(b).origin
  var foot=rig.get_bone_global_pose(c)
  var rel=rig.global_transform*foot.origin-walker40.position
  var goal=rig.global_transform.affine_inverse()*(walker40.position+pivot*rel+Vector3.UP*(lift+sink))
  var dir=(goal-hip).normalized()
  var l=hip.distance_to(knee)
  var r=knee.distance_to(foot.origin)
  var length=minf(l+r-.0001,goal.distance_to(hip))
  var along=(length*length+l*l-r*r)/(2*length)
  var pole=(knee_dir-dir*dir.dot(knee_dir)).normalized()
  var mid=hip+dir*along+pole*sqrt(maxf(0,l*l-along*along))
  aim41(rig,a,b,mid)
  aim41(rig,b,c,goal)
  var out=rig.get_bone_global_pose(c)
  out.basis=rig.global_transform.basis.inverse()*pivot*rig.global_transform.basis*foot.basis
  rig.set_bone_global_pose(c,out)
func aim41(rig,bone,child,goal):
 var p=rig.get_bone_global_pose(bone)
 var v=rig.get_bone_global_pose(child).origin-p.origin
 p.basis=Basis(Quaternion(v.normalized(),(goal-p.origin).normalized()))*p.basis
 rig.set_bone_global_pose(bone,p)


var hud
var kit=preload("res://ui/loadout.gd").new()
var step_blend=0.
var breath=0.
var sensitivity=1.
var door_requested=false
var detail=1.
func park_fleet():
 var fleet=model("Flotila")
 add_child(fleet)
 var i=0
 for car in fleet.find_children("*","MeshInstance3D",true,false):
  var bounds=car.get_aabb()
  var side=1 if i%2==0 else -1
  car.rotation=Vector3(0,0 if side==1 else PI,0)
  car.position=Vector3(-1250+side*4.85,4.26-bounds.position.y,-3122+[-16,-18,32,-28,48,-46][i])
  car.visibility_range_end=240.
  var solid=StaticBody3D.new()
  var shape46=CollisionShape3D.new()
  shape46.shape=BoxShape3D.new()
  shape46.shape.size=bounds.size
  shape46.position=bounds.get_center()
  solid.add_child(shape46)
  car.add_child(solid)
  i+=1
 print("Parked ",i)
func launch():
 reset(64)
 var layer=CanvasLayer.new()
 add_child(layer)
 hud=preload("res://ui/interface.gd").new()
 kit.setup(self)
 hud.game=self
 layer.add_child(hud)
 hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func relaxed_arms44(walking):
 var local=rig38.global_basis.inverse()*avatar.global_basis
 for side in ["_l","_r"]:
  var shoulder=rig38.find_bone("upperarm"+side)
  var elbow=rig38.find_bone("lowerarm"+side)
  var wrist=rig38.find_bone("hand"+side)
  var swing=sin(TAU*travel/SIZE)*.32*step_blend+.018*sin(breath)*(1.-step_blend)
  if hud and kit.current>=0 and side=="_r":swing*=.23
  var sign_side=1. if side=="_l" else -1.
  direct44(shoulder,elbow,rig38.get_bone_global_pose(shoulder).origin+local*Vector3(-.14+sign_side*swing,-1.,-.16*sign_side))
  direct44(elbow,wrist,rig38.get_bone_global_pose(elbow).origin+local*Vector3(.23+sign_side*swing,-1.,-.04*sign_side))
  var knuckle=rig38.find_bone("middle_01"+side)
  if knuckle>=0:
   direct44(wrist,knuckle,rig38.get_bone_global_pose(wrist).origin+local*Vector3(.17+sign_side*swing,-1.,.04*sign_side))

func direct44(bone,child,goal):
 var here=rig38.get_bone_global_pose(bone).origin
 var current=rig38.get_bone_global_pose(child).origin-here
 var parent=rig38.get_bone_global_pose(rig38.get_bone_parent(bone)).basis.orthonormalized().get_rotation_quaternion()
 var turn=Quaternion(current.normalized(),(goal-here).normalized())
 rig38.set_bone_pose_rotation(bone,(parent.inverse()*turn*parent*rig38.get_bone_pose_rotation(bone)).normalized())

var pedestrians=[]
var strides66=JSON.parse_string(FileAccess.get_file_as_string("res://step66.json"))
func stride66(row,delta_m,angle):
 var spec=strides66[row[0].name]
 var state=row[5]
 var pivot=absf(angle_difference(state.get("heading",angle),angle))
 state.heading=angle
 state.distance=fposmod(state.get("distance",0.)+delta_m+pivot*.18,spec.cycle)
 var i=clampi(spec.curve.bsearch(state.distance)-1,0,23)
 var sub=inverse_lerp(spec.curve[i],spec.curve[i+1],state.distance)
 row[1].seek((1.+i+sub)/30.,true)

func street46():
 var front=model("Shopfronts")
 add_child(front)
 for obj in front.find_children("*","MeshInstance3D",true,false):
  obj.visibility_range_end=160.
 var people=JSON.parse_string(FileAccess.get_file_as_string("res://civilians.json"))
 for i in people.size():
  var person=people[i]
  var actor=model(person.id)
  var pivot=Node3D.new()
  pivot.name=person.id
  pivot.set_meta("catalog",person)
  add_child(pivot)
  pivot.add_child(actor)
  var anim=actor.find_children("*","AnimationPlayer",true,false)[0]
  for clip in anim.get_animation_list():
   if clip.begins_with(person.id) and not "Body" in clip:
    anim.play(clip)
    break
  anim.pause()
  var scale46=SIZE*(.94+.017*(i%6))
  var anchor=Vector3(-1244.46 if i%2==0 else -1256.42,4.28,-3122+[-38,-34,18,8,43,33,-19,-14,0,53,-57,-54][i])
  pedestrians.append([pivot,anim,anchor,scale46,float(i)*3.1,{"blocked":0.,"visual":actor}])
func stroll46(dt):
 visit66()
 for row in pedestrians:
  var actor=row[0]
  var anchor=row[2]
  var scale46=row[3]
  actor.visible=pos.distance_squared_to(anchor)<4900
  if not actor.visible:continue
  var state=row[5]
  var current=float(row[4])
  var t=fposmod(current+dt,24.)
  var p=street_point(row,t)
  var here=street_point(row,current)
  var pivot_angle=0.
  var approaching=p.distance_squared_to(pos)<here.distance_squared_to(pos)
  if state.blocked>=.65 or (approaching and p.distance_squared_to(pos)<.86*.86):
   # Complete a committed turn even if the player leaves during the pivot.
   state.blocked+=dt
   p=here
   t=current
   pivot_angle=PI*smoothstep(.65,1.45,state.blocked)
   if state.blocked>=1.45:
    # Mirror the walking phase to keep the feet at the same route coordinate.
    t=fposmod(23.-current,24.)
    state.blocked=0.
    pivot_angle=0.
  else:
   state.blocked=0.
  row[4]=t
  var leg=fmod(t,12.)
  var turn=PI*(-.5+smoothstep(11.,12.,leg)+(1 if t>=12. else 0))
  var basis=Basis(Vector3.UP,turn)*Basis.from_scale(state.body*scale46)
  actor.position=p
  stride66(row,p.distance_to(here)/(scale46*state.body.x),turn+pivot_angle)
  actor.rotation.y=pivot_angle
  state.visual.transform=Transform3D(basis,Vector3.ZERO)

func street_point(row,phase:float)->Vector3:
 var offset=minf(fmod(phase,12.)/11.,1.)*14.-7.
 return row[2]+Vector3.BACK*offset*row[3]*(1. if phase<12. else -1.)

var roster66=JSON.parse_string(FileAccess.get_file_as_string("res://roster.json"))
var shift66=-1
var visited66=false
func wardrobe66(pivot,model_root,person):
 pivot.set_meta("catalog",person)
 var tint=Color("#"+person.farba)
 var count=0
 for obj in model_root.find_children("*","MeshInstance3D",true,false):
  for i in obj.mesh.get_surface_count():
   var original=obj.mesh.surface_get_material(i)
   if not original or not "suit" in original.resource_name.to_lower():continue
   var cloth=original.duplicate()
   cloth.albedo_color=Color.WHITE.lerp(tint,.66)
   cloth.roughness=.91
   cloth.metallic=0.
   obj.set_surface_override_material(i,cloth)
   count+=1
 pivot.set_meta("tinted",count)
func change66(number):
 shift66=posmod(number,30)
 for i in pedestrians.size():
  var row=pedestrians[i]
  var base=int(row[0].name.right(3))-1
  var original=roster66[base]
  var person=roster66[(base+7*shift66)%210]
  var body=Vector3(float(person.sirka)/float(original.sirka),float(person.vyska_faktor)/float(original.vyska_faktor),float(person.sirka)/float(original.sirka))
  row[5].body=body
  wardrobe66(row[0],row[5].visual,person)
 wardrobe66(walker40,officer40,roster66[shift66*7+3])
func visit66():
 var d=pos.distance_to(Vector3(-1250,4.28,-3122))
 if d<60.:visited66=true
 if d>155. and visited66:
  visited66=false
  change66(shift66+1)
