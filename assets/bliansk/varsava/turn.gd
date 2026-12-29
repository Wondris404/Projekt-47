extends SceneTree
func _initialize():call_deferred("run")
func point(sk,weights):
 var v=Vector3.ZERO
 for w in weights:v+=(sk.get_bone_global_pose(w[0])*w[1])*w[2]
 return sk.global_transform*v
func sole(p,foot):
 var sk=p[2]
 var low=INF
 var best=[]
 for m in p[3].find_children("*","MeshInstance3D",true,false):
  if not ("shoes" in m.name or "boots" in m.name):continue
  var a=m.mesh.surface_get_arrays(0)
  var count=a[Mesh.ARRAY_BONES].size()/a[0].size()
  for i in a[0].size():
   var weights=[]
   for k in count:
    var w=a[Mesh.ARRAY_WEIGHTS][i*count+k]
    if w<.00001:continue
    var b=a[Mesh.ARRAY_BONES][i*count+k]
    var bone=sk.find_bone(m.skin.get_bind_name(b))
    if bone<0:bone=m.skin.get_bind_bone(b)
    weights.append([bone,m.skin.get_bind_pose(b)*a[0][i],w])
   var v=point(sk,weights)
   if v.y<low and v.distance_to(foot)<.28:
    low=v.y;best=weights
 print("sole ",low," weights ",best)
 return best
func run():
 var g=load("res://main.tscn").instantiate()
 root.add_child(g);g.set_process(false)
 var failed=false
 for j in 3:
  var p=g.family[j]
  var sk=p[2]
  var stride=g.TRAVEL[j]*4.
  var start=(7.14+[.218,.218,.167][j]-1.56)/1.24
  var probes={}
  var drift=0.
  var slide=0.
  var low=INF
  var high=-INF
  var steps=0
  for s in [-1.,1.]:
   g.road_path.forks[102.]=s
   for k in range(15,600):
    var begin=(k*.5-start)*stride-1.56
    if begin<6. or begin>381. or (s<0 and absf(begin-102.)>15.):continue
    steps+=1
    var anchor=Vector3.ZERO
    var origin=Vector3.ZERO
    var bone=sk.find_bone("foot_l" if k%2==0 else "foot_r")
    for frame in 25:
     var z=begin+(.0001+frame*.00997)*stride
     p[0].position=Vector3(g.road_path.family_x(z,j),0,-z)
     p[0].rotation.y=-atan((g.path_x(z+.25)-g.path_x(z-.25))*2.+.046*cos(.48*z+j))
     g.stride_pose(j,true,true)
     var foot=sk.global_transform*sk.get_bone_global_pose(bone).origin
     if not probes.has(bone):probes[bone]=sole(p,foot)
     var v=point(sk,probes[bone])
     if frame==0:anchor=foot;origin=v
     drift=maxf(drift,foot.distance_to(anchor))
     slide=maxf(slide,v.distance_to(origin))
     low=minf(low,v.y);high=maxf(high,v.y)
  print("TURN ",j," steps ",steps," ankle_mm ",drift*1000," sole_mm ",slide*1000," y_mm ",low*1000," to ",high*1000)
  if steps<540 or probes.size()!=2 or drift>.020 or slide>.003 or low<-.001 or high>.006:failed=true
 g.free()
 quit(int(failed))
