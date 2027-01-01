extends SceneTree
# Fixed camera paths for comparing the same rendering workload across commits.
func _initialize():bench.call_deferred()

func bench():
 DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
 Engine.max_fps=0
 var start=Time.get_ticks_msec()
 var s=preload("res://match.gd").new()
 s.start()
 var w=preload("res://scene.gd").new()
 root.add_child(w)
 w.setup(s)
 w.quality(true)
 print("Setup ms ",Time.get_ticks_msec()-start," nodes ",get_node_count())
 for run in 2:
  s.start()
  var orc=s.players[0]
  var pig=s.players[3]
  for scene in ["base","drive","fpv","drain","town","square","cellar"]:
   var slot=0
   var yaw=0.
   var pitch=-.09
   match scene:
    "drive":s.board(orc,0)
    "fpv":
     slot=3
     s.launch(pig)
     pitch=-.26
    "drain":s.enter_pipe()
    "town":
     s.town()
     orc.pos=s.FLAGS[1]+Vector3.BACK*6.
    "square":
     orc.pos=Vector3(80,0,-99)
     yaw=.6
    "cellar":
     orc.pos=s.city.sites[40].pos+Vector3.DOWN*3.2
   var frames=[]
   var sync_us=0
   var calls=0
   var tris=0
   for i in 64:
    var z=s.BASE-1330.-.31*i
    if scene=="drive":
     s.cars[0].pos=Vector3(s.lane(z),0,z)
     orc.pos=s.cars[0].pos
    if scene=="fpv":pig.air=Vector3(s.lane(z),20.,z)
    if scene=="drain":orc.pos.z=35.-i*.015
    s.t+=1./60.
    s.tick+=1
    var t=Time.get_ticks_usec()
    w.sync(s,slot,yaw+.05*sin(.066*i),pitch,false,1./60.)
    var cpu=Time.get_ticks_usec()-t
    await process_frame
    if i>=16:
     frames.append(Time.get_ticks_usec()-t)
     sync_us+=cpu
     calls+=int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
     tris+=int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
   frames.sort()
   print("BENCH %d %s median %.2f ms p95 %.2f ms sync %d us draws %d triangles %d"%[run,scene,frames[24]/1000.,frames[45]/1000.,sync_us/48,calls/48,tris/48])
   if run==0 and "--pictures" in OS.get_cmdline_user_args():
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../bench_"+scene+".png"))
 quit()
