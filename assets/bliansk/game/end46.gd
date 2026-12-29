extends SceneTree
func _initialize():call_deferred("record")
func record():
 var g=load("res://main.tscn").instantiate()
 root.add_child(g)
 for tick in 8:await physics_frame
 g.hud.sel=1
 g.hud.accept()
 g.hud.timer=0.
 g.set_physics_process(false)
 g.pos=Vector3(-1247.4,4.26,-3121.6)
 g.yaw=0.
 g.facing=0.
 var camera=Camera3D.new()
 root.add_child(camera)
 camera.current=true
 camera.environment=g.sky_env
 camera.fov=52
 for i in 60:
  if i==6:g.hud.equipped=g.kit.names[32]
  if i==49:g.hud.equipped="Prázdne ruky"
  g.moving=false
  var moving=i>=10 and i<48
  var speed=1.15*smoothstep(9.,14.,i)*(1.-smoothstep(42.,48.,i))
  g.travel+=speed/15.
  g.pos.z-=speed/15.
  g.step_blend=speed/1.15
  g.breath+=.18
  g.pose(moving)
  g.kit.update(g,1./15,moving)
  g.stroll46(1./15)
  g.traffic(1./15)
  camera.position=g.pos+Vector3(2.2,1.3,1.4-i*.043)
  camera.look_at(g.pos+Vector3.UP*.94)
  if i<52:continue
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../right/%03d.png"%i))
 quit()
