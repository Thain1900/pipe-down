extends SceneTree
func _init():go.call_deferred()
func go():
 var sim=preload("res://match.gd").new()
 sim.start()
 sim.enter_pipe()
 sim.town()
 var w=preload("res://scene.gd").new()
 root.add_child(w)
 w.setup(sim)
 var b=sim.city.sites[60]
 var p=sim.players[0]
 var shots=[
  ["Dripton",Vector3(-60,0,-99),.58,-.042],
  ["Arcade",Vector3(54,0,-123),.36,-.09],
  ["Cellar",b.pos+Vector3(-1,-3.2,3.),-.8,-.2],
  ["Interior",b.pos+Vector3(1,0,7.),-.55,-.17],
  ["Bridge",Vector3(-83,0,-182),-.06,-.085],
  ["Townscape",Vector3(-5,52,28),.27,-.42],
  ["Street",Vector3(-105,0,-53),0.,-.06],
  ["Works",Vector3(187,0,-389),.28,-.04],
 ]
 sim.players[3].copy=31
 for v in shots:
  p.pos=v[1]
  for j in 6:
   w.sync(sim,0,v[2],v[3],false,.016)
   await process_frame
  if DisplayServer.get_name()!="headless":
   root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../"+v[0]+"09.png"))
  print("PREVIEW ",v[0]," ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
 quit()
