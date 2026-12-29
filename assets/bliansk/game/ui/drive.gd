extends RefCounted

var manual=false
var speed=0.
var steering=0.
var box=BoxShape3D.new()
var passenger=CapsuleShape3D.new()
func _init():
 box.size=Vector3(2.06,1.66,4.85)
 passenger.height=1.75
 passenger.radius=.32

func floor_at(game,p):
 var query=PhysicsRayQueryParameters3D.create(p+Vector3.UP*.28,p-Vector3.UP*.38)
 var hit=game.get_world_3d().direct_space_state.intersect_ray(query)
 if not hit or hit.normal.y<.85:return Vector3.INF
 return hit.position

func clear(game,p,basis,shape):
 var check=PhysicsShapeQueryParameters3D.new()
 check.shape=shape
 check.transform=Transform3D(basis,p)
 for row in game.pedestrians:
  var person=row[0]
  if not person.is_visible_in_tree():continue
  var local=basis.inverse()*(person.global_position+Vector3.UP*.9-p)
  if absf(local.y)>1.75:continue
  var extent=box.size*.5 if shape==box else Vector3.ZERO
  var delta=Vector2(maxf(0.,absf(local.x)-extent.x),maxf(0.,absf(local.z)-extent.z))
  if delta.length()<(.35 if shape==box else .67):return false
 if game.walker40.visible and p.distance_to(game.walker40.position+Vector3.UP)<(2.8 if shape==box else .7):return false
 return game.get_world_3d().direct_space_state.intersect_shape(check,1).is_empty()

func exit_point(game,side):
 for d in [1.45,1.85,2.35]:
  var p=floor_at(game,game.patrol.to_global(Vector3(side*d,0.,0.)))
  if p==Vector3.INF or not clear(game,p+Vector3.UP*.92,Basis.IDENTITY,passenger):return Vector3.INF
  if d>2.:return p
 return Vector3.INF

func advance(game,dt,throttle,turn,brake):
 var car=game.patrol
 var prev=car.position
 var target=throttle*(17. if throttle>0 else 6.)
 speed=move_toward(speed,0. if brake else target,dt*(12. if brake or target*speed<0 else (3. if throttle==0 else 5.)))
 steering=move_toward(steering,turn*.49,dt*1.8)
 if abs(speed)<.001:return
 var distance=dt*speed
 var heading=car.rotation.y+distance*tan(steering)/2.72
 var basis=Basis(Vector3.UP,heading)
 var point=floor_at(game,prev+basis.z*distance)
 if point==Vector3.INF or not clear(game,point+Vector3.UP*1.02,basis,box):
  speed=0.
  return
 for x in [-.91,.91]:
  for z in [-1.36,1.36]:
   var wheel=floor_at(game,point+basis*Vector3(x,0,z))
   if wheel==Vector3.INF or abs(wheel.y-point.y)>.18:
    speed=0.
    return
 car.transform=Transform3D(basis,point+Vector3.UP*.004)
 for wheel in game.wheels:
  wheel.rotation.x+=distance/.348
  if wheel.position.z>0:wheel.rotation.y=steering
 if game.last36.distance_squared_to(point)>1024:game.stream36(point)
