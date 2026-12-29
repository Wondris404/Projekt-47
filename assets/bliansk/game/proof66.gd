extends SceneTree
func _initialize():call_deferred("run")
func run():
 var g=load("res://main.tscn").instantiate()
 root.add_child(g)
 for tick in 8:await physics_frame
 g.hud.sel=1;g.hud.accept();g.set_physics_process(false)
 g.pos=Vector3(-1250,4.28,-3122)
 var seen={}
 var errors=0
 for n in 30:
  g.change66(n)
  g.stroll46(.04);g.walk40(.04)
  var actors=[g.walker40]
  for row in g.pedestrians:
   actors.append(row[0])
   if not row[5].visual.transform.is_finite():errors+=1
  var ids={}
  for a in actors:
   var entry=a.get_meta("catalog")
   if a.get_meta("tinted")==0 or ids.has(entry.id):errors+=1
   ids[entry.id]=true;seen[entry.id]=true
  print("SHIFT ",n+1," active ",ids.size()," unique ",seen.size()," errors ",errors)
 g.pos=Vector3.ZERO;g.stroll46(.01)
 if g.shift66!=0:errors+=1
 g.stroll46(.01)
 if g.shift66!=0:errors+=1
 if seen.size()!=210:errors+=1
 print("RESULT ",seen.size()," errors ",errors)
 g.queue_free()
 for tick in 4:await process_frame
 await create_timer(.3,true,false,true).timeout
 quit(int(errors>0))
