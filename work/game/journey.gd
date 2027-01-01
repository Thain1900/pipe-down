extends SceneTree
var errors=0
func check(ok,name):
 print("PASS " if ok else "FAIL ",name)
 if !ok:errors+=1
func _init():
 var s=preload("res://match.gd").new()
 var inputs={}
 for i in 8:inputs[i]=s.basecmd()
 s.start()
 check(s.START[0].z-s.DRAIN>=79.*100.,"at least 100x longitudinal distance")
 check((s.LENGTH-5.2)/s.SPEED>300.,"straight-line lower bound exceeds 5 minutes")
 for seat in 3:
  for speed in [s.SPEED,0.,-9.]:
   s.start()
   var p=s.players[0]
   s.board(p,seat)
   var car=s.cars[0]
   car.speed=speed
   car.yaw=.44
   car.pos.z=5912.
   car.pos.x=s.lane(car.pos.z)+(16.2 if seat>0 else -16.2)
   inputs[0].key=1
   s.step(1./60.,inputs)
   inputs[0].key=0
   check(p.car<0 and p.seat<0 and car.seats[seat]<0 and p.pos.y>0 and p.pos.distance_to(car.pos)>1.5 and absf(p.pos.x)<s.roads.WIDTH and p.alive,"seat %d exit at %.0f m/s"%[seat,speed])
   for j in 42:s.step(1./60.,inputs)
   check(p.pos.y==0 and p.hp==3,"safe landing in 0.7s")
   for j in 78:s.step(1./60.,inputs)
   check(car.speed==0,"driverless car stops within 2s")
 s.start()
 var driver=s.players[0]
 var gunner=s.players[1]
 gunner.pos=s.START[0]
 s.board(driver,0)
 s.board(gunner,1)
 s.cars[0].speed=s.SPEED
 inputs[1].key=1
 inputs[0].z=1.
 s.step(1./60.,inputs)
 inputs[1].key=0
 check(gunner.car==-1 and s.cars[0].speed==s.SPEED and driver.seat==0,"gunner exits without stopping driver")
 s.cars[0].pos=Vector3(s.lane(s.BASE-s.LEG),0,s.BASE-s.LEG-.5)
 s.step(1./60.,inputs)
 check(s.depot==1,"forward garage activated")
 s.wreck(0,3)
 check(s.cars[0].pos==s.garage(0) and s.cars[0].pos.z==s.BASE-s.LEG,"car returns to new depot")
 s.t=driver.respawn
 s.step(1./60.,inputs)
 check(driver.alive and driver.pos.distance_to(s.garage(0))<4.9,"driver respawns beside car")
 var remote=preload("res://match.gd").new()
 remote.apply(bytes_to_var(var_to_bytes(s.state())))
 check(remote.depot==1 and remote.players[0].pos==driver.pos,"checkpoint replicated")
 s.start(2)
 check(s.depot==0 and s.cars[0].pos==s.START[0],"round resets garages")
 s.start()
 driver=s.players[0]
 s.board(driver,0)
 var speed=0.
 var visited={}
 for frame in 60*700:
  var cmd=s.bot(driver,1./60.)
  cmd.z=1.
  inputs[0]=cmd
  s.step(1./60.,inputs)
  visited[s.depot]=true
  speed=maxf(speed,absf(s.cars[0].speed))
  if s.stage>0:break
 print("FULL THROTTLE   ",s.t," seconds, top speed ",speed," m/s")
 check(s.stage==1 and s.t>300 and s.t<620 and speed<=s.SPEED,"unopposed drive time")
 check(visited.size()==s.DISTRICTS.size(),"all districts visited")
 print("TOTAL ERRORS ",errors)
 quit(errors)
