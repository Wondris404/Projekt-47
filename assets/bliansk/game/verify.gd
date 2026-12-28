extends SceneTree
func _initialize():call_deferred("run")
func run():
 var g=load("res://main.tscn").instantiate()
 root.add_child(g)
 for tick in 8:await physics_frame
 var u=g.hud
 u.save_prefix="user://test45_%d_"%Time.get_ticks_usec()
 u.sel=1;u.accept()
 g.set_physics_process(false)
 g.pos=g.patrol.position+Vector3.RIGHT*2.5
 u.health=.43
 u.store_slot(0)
 u.board()
 for i in 35:g.traffic(1./60)
 u.board()
 for i in 90:g.traffic(1./60)
 assert(u.riding)
 u.headlamp.visible=true
 u.beacon.visible=true
 u.restore(2)
 assert(u.riding and not g.avatar.visible)
 var pos=g.patrol.position
 u.store_slot(1)
 u.health=.01
 u.restore(0)
 assert(not u.riding and g.avatar.visible and abs(u.health-.43)<.001)
 u.restore(1)
 assert(u.riding and u.headlamp.visible and u.beacon.visible and not g.avatar.visible and abs(u.health-.43)<.001 and g.patrol.position.distance_to(pos)<.01)
 g.traffic(.1)
 assert(g.patrol.position.distance_to(pos)>.1)
 print("PASS load on foot / empty / moving car / lights / health")
 var legacy=ConfigFile.new()
 var state=u.readslot(0)
 for key in ["health","meters","riding","parked","side","elapsed","car","stop","angle","lamp","beacon"]:state.erase(key)
 legacy.set_value("game","state",state)
 assert(legacy.save(u.slot(2))==OK)
 u.restore(2)
 assert(u.health==1. and not u.riding and g.avatar.visible)
 print("PASS legacy 43")
 u.restore(1)
 u.board()
 u.reset_vehicle()
 g.reset(0)
 g.moving=true
 for i in 2500:g._physics_process(1./60)
 print("meters ",u.paid_distance," balance ",u.balance)
 assert(u.balance==250)
 u.change("shop");u.accept()
 assert(u.balance==0 and u.bag.has("Káva"))
 u.change("street")
 g.moving=false
 u.health=1.
 for i in 2:
  u.immunity=0.
  g.elapsed=0.
  g.pos=Vector3(-1253,4.264,-3122)
  g._physics_process(.016)
  assert(u.health==.5-.5*i)
 assert(u.mode=="out")
 u.back();assert(u.mode=="out")
 u.accept();assert(u.health==1. and u.mode=="street")
 print("PASS earn / purchase / collision / down / recovery")
 g.clock40=0.;g.pos=Vector3(-1244,4.28,-3126)
 for i in 110:g.walk40(1./60)
 var stopped=g.walker40.position
 for i in 145:g.walk40(1./60)
 assert(stopped.distance_to(g.walker40.position)>.2)
 print("PASS pedestrian turnaround")
 for tick in 15:await process_frame
 quit()
