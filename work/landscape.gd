extends SceneTree
var w
var s
func _initialize():call_deferred("shoot")
func shoot():
 s=preload("res://match.gd").new()
 s.start()
 w=preload("res://scene.gd").new()
 root.add_child(w)
 w.setup(s)
 w.quality(true)
 var z=s.BASE
 for q in s.players:q.alive=false
 await photo("headquarters",Vector3(30,25,z-64),Vector3(0,2.8,z),55.)
 z=s.BASE-150
 var x=s.lane(z)
 await photo("fork",Vector3(x+19,29,z+75),Vector3(x-12,1,z+5),61.)
 z=s.BASE-495.
 await photo("lanes",Vector3(-59,91,z+75),Vector3(-3,0,z-18),76.)
 z=s.BASE-535
 await photo("fields",Vector3(58,5,z+65),Vector3(-22,2,z-18),54.)
 z=s.BASE-418
 x=s.roads.centers(z).x
 await photo("woodlane",Vector3(x,2.1,z),Vector3(s.roads.centers(z-34).x,1.5,z-34),67.)
 var car=s.cars[0]
 var p=s.players[0]
 p.alive=true
 s.board(p,0)
 s.t=0.
 z=s.BASE-303.
 car.pos=Vector3(s.lane(z)-2.,0,z)
 car.speed=24.
 car.yaw=atan(.2*(s.lane(z+2.5)-s.lane(z-2.5)))
 var best=0
 var wet=0.
 var dt=1./60.
 for j in 330:
  s.t+=dt
  var control=s.bot(p,dt)
  control.z=1.
  control.brake=false
  s.drive(p,control,dt)
  p.pos=car.pos
  w.sync(s,0,0,0,false,dt)
  var emitted=w.wheel_fx.points.size()
  if emitted>best:best=emitted
  if j>47 and car.splash>wet and emitted>42:
   wet=car.splash
   var rot=Basis(Vector3.UP,car.yaw)
   await photo("splash",car.pos+rot*Vector3(-4.8,1.26,-7.61),car.pos+Vector3.UP*1.19,37.)
   if car.splash>.51:break
 print("Particles ",best," Splash ",wet," speed ",car.speed)
 quit()
func photo(id,pos,target,fov):
 if id!="splash":w.sync(s,2,0.,0.,false,.04,3)
 for c in w.sections:c[0].visible=absf(c[1]-pos.z)<594.
 w.cam.fov=fov
 w.reflect.fov=fov
 w.rain.visible=false
 w.cam.position=pos
 w.cam.look_at(target)
 w.reflect.position=pos*Vector3(1,-1,1)
 w.reflect.look_at(target*Vector3(1,-1,1))
 for j in 6:await process_frame
 var pic=root.get_texture().get_image()
 pic.save_png(ProjectSettings.globalize_path("res://../"+id+".png"))
 print("Rendered ",id)

