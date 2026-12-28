extends SceneTree
var u
func _initialize():call_deferred("run")
func press(k):
 var ev=InputEventKey.new()
 ev.keycode=k
 ev.pressed=true
 root.push_input(ev,true)
 ev.pressed=false
 root.push_input(ev,true)
func run():
 var g=load("res://main.tscn").instantiate()
 root.add_child(g)
 for tick in 8:await physics_frame
 u=g.hud
 u.save_prefix="user://test45_%d_"%Time.get_ticks_usec()
 assert(u.mode=="home" and u.mouse_filter==Control.MOUSE_FILTER_IGNORE and u.focus_anchor.has_focus())
 press(KEY_DOWN);press(KEY_ENTER)
 assert(u.mode=="street")
 g.pos=Vector3(-1238,8.451,-3122.6)
 press(KEY_E)
 for i in 36:g.open36(g.pos,1./60)
 assert(g.door36.rotation.y< -1.53)
 g.pos.z=-3125
 press(KEY_E)
 assert(not g.get_node("Sconce37").visible)
 press(KEY_TAB)
 assert(u.mode=="wheel" and Engine.time_scale<1)
 press(KEY_ESCAPE);press(KEY_ESCAPE)
 assert(u.mode=="map" and paused)
 for i in 8:press(KEY_RIGHT)
 assert(u.mode=="settings")
 press(KEY_ENTER)
 var c=ConfigFile.new()
 assert(c.load("user://bliansk_settings.cfg")==OK and c.get_value("ui","Štýl UI")==u.opt["Štýl UI"])
 press(KEY_ESCAPE)
 press(KEY_ESCAPE)
 assert(u.mode=="street" and not paused)
 print("PASS focus / door / light / Tab / map / settings / cfg / street")
 u.pause_tab(6);press(KEY_ENTER);press(KEY_ENTER)
 assert(u.confirm=="replace")
 press(KEY_ESCAPE);g.pos.x=0;u.pause_tab(7);press(KEY_ENTER)
 assert(g.pos.x== -1238)
 u.pause_tab(7);press(KEY_DELETE);press(KEY_ENTER)
 assert(u.readslot(0).is_empty())
 u.change("shop");u.accept()
 assert(u.balance==0)
 u.game_event.emit("money",500)
 u.accept()
 assert(u.balance==250)
 print("PASS save / confirm / load / delete / shop")
 for m in ["home","wheel","map","phone","save","load","settings","shop","out","credits","street"]:
  u.change(m)
  await process_frame
 u.change("street")
 quit()
