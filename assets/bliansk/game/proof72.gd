extends SceneTree
var failures=0
func check(ok,label):
 if not ok:failures+=1
 print("PASS " if ok else "FAIL ",label)
func _initialize():call_deferred("run")
func run():
 var g=load("res://main.tscn").instantiate()
 root.add_child(g)
 for tick in 8:await physics_frame
 g.hud.tone(760)
 print("QUIT_AUDIO")
 g.hud.quit72()
