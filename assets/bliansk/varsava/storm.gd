extends Node3D
var g
var grain=NoiseTexture2D.new()
var flame=load("res://flame.gdshader")
var rig=[]
var cars=[]
var walls=[]
var flashes=[]
var ember
var delay=.6
var clocktime=0.
var wave=0
var quiet=false
var lamp
var window
var streaks=[]
func light(at,reach,color,energy):
 var l=OmniLight3D.new();add_child(l);l.position=at;l.omni_range=reach;l.light_color=Color(color);l.light_energy=energy
 return l
func sheet(parent,sz,power,halo=false):
 var quad=MeshInstance3D.new();parent.add_child(quad)
 var mesh=QuadMesh.new();mesh.size=sz;quad.mesh=mesh
 var mat=ShaderMaterial.new();mat.shader=flame
 mat.set_shader_parameter("grain",grain);mat.set_shader_parameter("phase",randf()*12.)
 mat.set_shader_parameter("power",power);mat.set_shader_parameter("halo",halo)
 quad.material_override=mat;quad.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 return quad
func rain(parent,burst):
 var p=CPUParticles3D.new();parent.add_child(p)
 p.amount=78 if burst else 160;p.lifetime=2.1 if burst else 4.2
 p.one_shot=burst;p.explosiveness=.98 if burst else .0;p.local_coords=false
 p.direction=Vector3(.32,1,0);p.spread=75 if burst else 28
 p.gravity=Vector3(.3,-9.6,0) if burst else Vector3(.74,.37,.09)
 p.initial_velocity_min=4. if burst else .52;p.initial_velocity_max=12. if burst else 2.2
 if not burst:
  p.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX;p.emission_box_extents=Vector3(7,1.7,10)
 p.scale_amount_min=.4;p.scale_amount_max=1.6
 var mesh=BoxMesh.new();mesh.size=Vector3(.021,.075,.015) if burst else Vector3(.009,.027,.009)
 var mat=StandardMaterial3D.new();mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;mat.albedo_color=Color("ff993a");mat.vertex_color_use_as_albedo=true
 mesh.material=mat;p.mesh=mesh;p.emitting=not burst
 return p
func setup(world,road):
 g=world
 var noise=FastNoiseLite.new();noise.frequency=.026;noise.fractal_octaves=5
 grain.width=512;grain.height=512;grain.seamless=true;grain.noise=noise
 var ground=ShaderMaterial.new();ground.shader=load("res://paving.gdshader");ground.set_shader_parameter("grain",grain);road.material_override=ground
 lamp=light(Vector3(-1.55,2.28,-3.16),6.,"f5ae69",1.52)
 lamp.shadow_enabled=true
 window=light(Vector3(0,1.5,2.4),9.,"ff7929",4.)
 sheet(window,Vector2(3,5),1.9).position=Vector3(-3,-1,5)
 sheet(window,Vector2(9,8),.8,true).position=Vector3(-3,-1,5)
 for j in 9:
  var l=light(Vector3.ZERO,10.,"ff681e",5.)
  var h=2.7+j%4
  sheet(l,Vector2(2.7,h),2.).position.y=h*.5-1.6
  sheet(l,Vector2(3.8,h*.74),1.35).position=Vector3(.39,h*.37-1.4,.51)
  sheet(l,Vector2(10,9),.69,true)
  rig.append(l)
 var car=g.asset("SM_Tram");var ruin=g.asset("SM_Ruin")
 for j in 3:
  var t=car.duplicate();add_child(t);cars.append(t)
 for j in 14:
  var wall=ruin.duplicate();add_child(wall);walls.append(wall)
 car.free();ruin.free()
 for j in 4:
  var l=light(Vector3.ZERO,23.,"ffaf59",0.)
  var fire=sheet(l,Vector2(7.7,9.2),2.)
  var glow=sheet(l,Vector2(28,24),1.7,true)
  var dust=Sprite3D.new();l.add_child(dust);dust.texture=g.smoke[j].texture;dust.billboard=BaseMaterial3D.BILLBOARD_ENABLED;dust.pixel_size=.125
  var roll=sheet(l,Vector2(9,5),.5)
  var bits=rain(l,true);bits.amount=62
  bits.mesh=BoxMesh.new();bits.mesh.size=Vector3(.108,.065,.077)
  bits.mesh.material=StandardMaterial3D.new();bits.mesh.material.albedo_color=Color("4a3128")
  bits.angular_velocity_min=-350.;bits.angular_velocity_max=350.
  flashes.append([l,fire,glow,dust,rain(l,true),50.,roll,bits])
 ember=rain(self,false)
 var fill=light(Vector3.ZERO,6.,"b1d1ff",1.14);fill.name="Blue"
 var back=light(Vector3.ZERO,9.,"ffaf64",3.1);back.name="Gold"
 for j in 6:
  var w=Node3D.new();add_child(w);streaks.append(w)
  for a in [-1,1]:
   g.box(w,Vector3(a*1.84,5.55,0),Vector3(.026,.029,24.05),"1c1820")
  g.box(w,Vector3(0,5.61,0),Vector3(17,.04,.04),"1c1820")
  for a in [-1,1]:g.box(w,Vector3(a*6.2,2.8,0),Vector3(.107,5.61,.107),"252427")
 inside()
func inside():
 for n in get_children():n.visible=n==lamp or n==window
func blast(pos):
 var row=flashes[wave%4];wave+=1;row[5]=0.
 row[0].position=pos;row[0].visible=true;row[4].restart();row[7].restart()
func update(dt,chapter):
 var d=g.dist
 var t=g.elapsed
 if g.room<6 and g.stairs<2.:
  lamp.light_energy=.34-.23*exp(-absf(t-1.74)*5.)
  window.light_energy=4.+1.4*sin(t*12)+maxf(0.,1.-absf(t-1.6)*6.)*(10. if quiet else 90.)
  return
 if lamp.visible:
  for n in get_children():n.visible=n!=lamp and n!=window
  g.play(363092,-16);g.play(491405,-18)
 get_node("Blue").position=Vector3(g.side,2.8,-d-.6)
 get_node("Gold").position=Vector3(sin(d*.18)*2,2.16,-d-7.)
 ember.position=Vector3(0,1,-d-8.)
 for j in 6:
  var span=streaks[j]
  span.position.z=-(floori(d/24.)+j)*24.
  for post in span.get_children():
   if absf(post.position.x)>6.:post.visible=g.road_path.lane(post.position.x,-span.position.z)<0
 for j in rig.size():
  var k=floori(d/16.)+j
  var l=rig[k%rig.size()]
  var f=g.road_path.fire(k)
  l.position=Vector3(f.x,1.22,-f.y)
  l.light_energy=3.3+1.4*sin(t*11+k)+.7*cos(t*23+k)
 g.sound[491405].position=Vector3(2.4*sin(d*.06),1.45,-d-12.)
 g.sound[363092].position=rig[floori(d/16.)%rig.size()].position
 for j in walls.size():
  var k=floori(d/16.)+j/2
  var wall=walls[j];var sign_x=1 if j%2 else -1
  wall.position=Vector3(sign_x*(7.1 if k%3!=1 else 8.6),.17,-k*16.-(4 if j%2 else 11))
  wall.visible=g.road_path.lane(sign_x,-wall.position.z,-3.55)<0
  wall.rotation.y=-sign_x*PI/2+sin(k*49.)*.21
 for j in 3:
  var k=floori(d/144.)+j
  var car=cars[j]
  car.position=Vector3((-1 if k%2==0 else 1)*5.75,.12,-k*144.-17)
  car.rotation=Vector3(.012,.07 if k%2 else -.07,-.04)
 delay-=dt
 if delay<=0 and g.ending<0 and d<378:
  var near=wave%3==0
  var x=(-1 if wave%2 else 1)*randf_range(3.35,5.75)
  var impact=Vector3(x,1.6,-d-randf_range(10.,15.) if near else -d-randf_range(22.,56.))
  blast(impact)
  if near:g.stunned=.48
  g.shake=.81 if near else .26
  var id=[165910,446625,209769][wave%3]
  g.sound[id].pitch_scale=randf_range(.72,1.08);g.play(id,-9 if near else -15,impact)
  if wave%4==1:g.play(173945,-18,impact)
  if wave%3==2:g.play(220814,-16,impact)
  delay=randf_range(.67,1.44) if wave%4 else randf_range(5.3,10.1)
 for row in flashes:
  row[5]+=dt
  var u=float(row[5]);var l=row[0]
  l.visible=u<5.5
  if not l.visible:continue
  var pulse=exp(-u*3.6)
  l.light_energy=(27.*pulse+4.*exp(-u))*(.32 if quiet else 1.)
  row[1].position.y=1.+u*2.;row[1].material_override.set_shader_parameter("power",(1.15 if quiet else 3.)*exp(-u*2.7))
  row[6].position=Vector3(1.7*sin(u*3.2)-1.2,.15+u*2.6,.89)
  row[6].material_override.set_shader_parameter("power",(1. if quiet else 2.)*exp(-u*2.6))
  row[2].material_override.set_shader_parameter("power",(1. if quiet else 3.)*pulse)
  row[3].position.y=2.+u*2.7;row[3].scale=Vector3.ONE*(.31+u*.36);row[3].modulate=Color(.13+.84*pulse,.105+.35*pulse,.1,.97*(1.-smoothstep(2.,5.5,u)))
