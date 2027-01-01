extends SceneTree
func _initialize():call_deferred("bench")
func bench():
 var s=preload("res://match.gd").new()
 s.start()
 var w=preload("res://scene.gd").new()
 root.add_child(w)
 w.setup(s)
 var p=s.players[3]
 s.launch(p)
 for high in [true,false]:
  w.quality(high)
  for d in [528.,128.,2242.]:
   var start=Time.get_ticks_usec()
   for j in 80:
    var z=s.BASE-d+j*.56
    p.air=Vector3(s.lane(z),11.,z)
    p.velocity=Vector3(0,0,34)
    s.t+=1./60.
    s.tick+=1
    w.sync(s,3,PI,-.13,false,1./60.)
    await process_frame
    if j==19:start=Time.get_ticks_usec()
   print("high ",high," section ",d," fps ",60000000./(Time.get_ticks_usec()-start)," primitives ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
 quit()
