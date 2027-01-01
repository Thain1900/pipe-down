extends SceneTree
func _initialize():
 test.call_deferred()
func test():
 var sim=preload("res://match.gd").new()
 sim.start()
 var w=preload("res://scene.gd").new()
 root.add_child(w)
 w.setup(sim)
 sim.players[3].pos=Vector3(-1.55,0,.66)
 sim.players[3].yaw=2.57
 sim.players[0].pos=Vector3(-2.84,0,1.54)
 sim.players[0].yaw=3.51
 sim.enter_pipe()
 sim.town()
 for i in range(1,6):
  for j in 8:
   w.sync(sim,2,0,0,false,.02,i)
   await process_frame
  var img=root.get_texture().get_image()
  img.save_png(ProjectSettings.globalize_path("res://../preview%d.png"%i))
  print("shot ",i," tris ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
 quit()

