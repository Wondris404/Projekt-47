extends SceneTree
func _initialize():call_deferred("run")
func run():
 var main=Node.new()
 var camera=Camera3D.new()
 root.add_child(camera)
 camera.projection=Camera3D.PROJECTION_ORTHOGONAL
 camera.size=2.65
 camera.position=Vector3(1.7,1.55,7)
 camera.look_at(Vector3(0,1,0))
 var sun=DirectionalLight3D.new()
 root.add_child(sun)
 sun.rotation_degrees=Vector3(-38,32,0)
 sun.light_energy=.78
 sun.shadow_enabled=true
 camera.environment=Environment.new()
 camera.environment.background_mode=Environment.BG_COLOR
 camera.environment.background_color=Color("65707c")
 camera.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 camera.environment.ambient_light_color=Color(.47,.47,.47)
 var floor_mesh=MeshInstance3D.new()
 floor_mesh.mesh=PlaneMesh.new()
 floor_mesh.mesh.size=Vector2(12,5)
 root.add_child(floor_mesh)
 var roster=JSON.parse_string(FileAccess.get_file_as_string("res://civilians.json"))
 for group in 3:
  var row=Node3D.new()
  root.add_child(row)
  for i in 4:
   var name=roster[group*4+i].id
   var doc=GLTFDocument.new()
   var state=GLTFState.new()
   assert(doc.append_from_file("res://"+name+".glb",state)==OK)
   var actor=doc.generate_scene(state)
   row.add_child(actor)
   actor.position.x=(i-1.5)*1.12
   actor.rotation.y=-1.57 if i%2==0 else -.54
   var a=actor.find_children("*","AnimationPlayer",true,false)[0]
   for clip in a.get_animation_list():
    if clip.begins_with(name) and not "Body" in clip:
     a.play(clip);a.pause();a.seek((1.+i*5.)/30.,true);break
   print(name," ",a.assigned_animation)
  for f in 24:
   for i in 4:
    var player=row.get_child(i).find_children("*","AnimationPlayer",true,false)[0]
    player.seek((1.+fmod(f+i*5.,24.))/30.,true)
   await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_jpg(ProjectSettings.globalize_path("res://../frames/%03d.jpg"%(group*24+f)),.96)
  row.queue_free()
  await process_frame
 main.free()
 quit()
