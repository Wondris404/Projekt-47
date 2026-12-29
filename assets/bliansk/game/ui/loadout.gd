extends RefCounted

var index=JSON.parse_string(FileAccess.get_file_as_string("res://kit.json"))
var models=[]
var names=[]
var groups=[]
var current=-1
var variants=[0,0,0,0,0,0,0,0]
var blend=0.
var stride=0.
var hand=-1
var choices=[]
var additions=JSON.parse_string(FileAccess.get_file_as_string("res://arsenal.json"))

func setup(game):
 var library=game.model("Kit")
 game.add_child(library)
 hand=game.rig38.find_bone("hand_r")
 assert(hand>=0)
 for entry in index:
  var item=library.find_child(entry[0],true,false)
  assert(item!=null)
  item.visible=false
  item.position=Vector3.ZERO
  models.append(item)
  names.append(entry[1])
  if not groups.has(entry[2]):groups.append(entry[2])
 for category in groups.size():
  choices.append(range(category*10,category*10+10))
 for entry in additions:
  choices[int(entry[0])].push_front(names.size())
  names.append(entry[1])
  models.append(null)

func option(category):
 return names[choices[category][variants[category]]]

func update(game,dt,walking):
 var hud=game.hud
 var target=names.find(hud.equipped) if not hud.riding else -1
 if target!=current:
  if current>=index.size():
   models[current].visible=false
   models[current].queue_free()
   models[current]=null
  elif current>=0:models[current].visible=false
  current=target
  blend=0.
  if current>=0:
   if current>=index.size():
    models[current]=game.model(additions[current-index.size()][2])
    game.add_child(models[current])
   models[current].visible=true
   for category in choices.size():
    if current in choices[category]:variants[category]=choices[category].find(current)
 stride=move_toward(stride,float(walking),dt*6)
 if current<0:return
 var obj=models[current]
 var rig=game.rig38
 var palm=rig.global_transform*rig.get_bone_global_pose(hand)
 var finger=rig.find_bone("middle_01_r")
 if finger>=0:palm.origin=palm.origin.lerp(rig.to_global(rig.get_bone_global_pose(finger).origin),.72)
 blend=move_toward(blend,1.,dt*3.4)
 var arc=1.-smoothstep(0.,1.,blend) if not hud.opt["Obmedziť pohyb"] else 0.
 var tilt=-.67-.46*arc+.045*stride*sin(TAU*game.travel/game.SIZE)
 var basis=Basis(Vector3.UP,game.facing+PI/2)*Basis(Vector3.BACK,tilt)
 obj.global_transform=Transform3D(basis,palm.origin)

var silhouettes=JSON.parse_string(FileAccess.get_file_as_string("res://icons.json"))
func draw_icon(canvas,slot,center,tint):
 var i=slot-2
 if i>=0 and i<8:
  var selected=choices[i][variants[i]]
  for path in silhouettes[selected if selected<index.size() else 10*i]:
   var points=PackedVector2Array()
   for xy in path:points.append(center+Vector2(xy[0],xy[1]))
   canvas.draw_colored_polygon(points,tint)
 elif slot==0:
  canvas.draw_arc(center,11,0,TAU,32,tint,2,true)
  canvas.draw_line(center-Vector2(8,8),center+Vector2(8,8),tint,2,true)
 elif slot==1:
  for a in [-1,1]:
   for b in [-1,1]:
    var p=center+Vector2(14*a,10*b)
    canvas.draw_polyline([p-Vector2(7*a,0),p,p-Vector2(0,7*b)],tint,2,true)
 else:canvas.label(center-Vector2(6,-6),str(slot-9),15,tint)
