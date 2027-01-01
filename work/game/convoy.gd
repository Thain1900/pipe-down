extends SceneTree

var sim=preload("res://match.gd").new()
var errors=0
var inputs={}
const DT=1./60.

func check(ok,label):
 print("PASS " if ok else "FAIL ",label)
 if !ok:errors+=1

func reset():
 sim.start()
 sim.t=8.
 for i in 8:inputs[i]=sim.basecmd()

func _init():
 reset()
 inputs.erase(0)
 var car=sim.cars[0]
 var pilot=sim.players[0]
 var player=sim.players[2]
 sim.board(pilot,0)
 sim.board(player,1)
 car.speed=25.
 inputs[2].sel=0
 inputs[2].z=1.
 var snapshot=sim.state()
 sim.step(DT,inputs)
 check(car.seats==[2,0,-1] and pilot.seat==1 and player.seat==0,"swap with bot")
 check(absf(sim.START[0].z-car.pos.z-25.*DT)<.001,"one integration per tick")
 var peer=preload("res://match.gd").new()
 peer.apply(bytes_to_var(var_to_bytes(snapshot)))
 check(peer.cars[0].seats==[0,2,-1] and peer.players[0].seat==0,"earlier snapshot stays consistent")
 inputs[0]=sim.basecmd()
 inputs[0].sel=0
 inputs[2].sel=-1
 sim.step(DT,inputs)
 check(car.seats==[2,0,-1],"human seats protected")
 inputs.erase(0)
 inputs[2].key=1
 sim.step(DT,inputs)
 inputs[2]=sim.basecmd()
 for i in 90:sim.step(DT,inputs)
 check(player.car<0 and pilot.seat==0 and car.speed==0. and player.pos.distance_to(car.pos)<10.,"bot brakes for pickup")
 for i in 160:sim.step(DT,inputs)
 check(car.speed>0.,"pickup has timeout")
 reset()
 inputs.erase(6)
 sim.board(sim.players[1],2)
 for i in 140:sim.step(DT,inputs)
 check(sim.cars[1].seats[0]==6,"bot crosses depot to drive passenger")
 reset()
 inputs.erase(6)
 sim.players[6].pos=sim.START[0]+Vector3.FORWARD*42.
 for i in 420:sim.step(DT,inputs)
 check(sim.players[6].car>=0,"runner doubles back for car beyond 16 metres")
 reset()
 car=sim.cars[0]
 sim.board(sim.players[0],0)
 inputs[0].z=1.
 inputs[0].x=1.
 sim.step(DT,inputs)
 check(car.steer>0. and car.steer<.3,"steering ramps up")
 for i in 15:sim.step(DT,inputs)
 inputs[0].x=0.
 for i in 6:sim.step(DT,inputs)
 check(car.steer==0.,"steering centres")
 var models=preload("res://models.gd").new()
 var a=models.carmodel(models)
 var b=models.carmodel(models)
 check(a[0].get_child(0).mesh!=b[0].get_child(0).mesh,"distinct hulls")
 check(a[2].size()==4 and a[2][0].get_child(0).mesh==b[2][0].get_child(0).mesh,"shared wheel geometry")
 check(a[1].position==Vector3(0,2.65,0),"turret matches projectile origin")
 var surfaces=0
 for node in a[0].find_children("*","MeshInstance3D",true,false):
  surfaces+=node.mesh.get_surface_count()
  for i in node.mesh.get_surface_count():
   var mat=node.mesh.surface_get_material(i)
   if mat.normal_enabled and (!mat.albedo_texture or !mat.normal_texture or !mat.roughness_texture):errors+=1
 check(surfaces==15,"15 mesh surfaces per truck")
 models.free()
 print("TOTAL ERRORS ",errors)
 quit(errors)
