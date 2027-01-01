extends SceneTree
func _initialize():call_deferred("shoot")
func shoot():
 var sim=preload("res://match.gd").new()
 sim.start()
 var w=preload("res://scene.gd").new()
 root.add_child(w)
 w.setup(sim)
 w.quality(true)
 for i in 8:
  sim.players[i].alive=i in [0,3]
 sim.players[0].pos=Vector3(-.75,0,3.86)
 sim.players[3].pos=Vector3(.75,0,3.86)
 sim.players[0].yaw=PI+.57
 sim.players[3].yaw=PI-.13
 w.sync(sim,2,0.,0.,false,.04,3)
 w.layers(w.actors[0][0],1)
 w.cam.fov=34
 w.reflect.fov=34
 w.rain.visible=false
 for o in [0,1,2]:
  var target=Vector3(0,1.56 if o==0 else 1.08,3.86)
  w.cam.position=[Vector3(0,1.49,7.08),Vector3(0,1.42,8.61),Vector3(3.,1.64,.66)][o]
  w.cam.look_at(target)
  w.reflect.position=w.cam.position*Vector3(1,-1,1)
  w.reflect.look_at(target*Vector3(1,-1,1))
  for j in 8:await process_frame
  var pic=root.get_texture().get_image()
  pic.save_png(ProjectSettings.globalize_path("res://../duo%d.png"%o))
 quit()


