extends SceneTree
var errors=0
var s=preload("res://match.gd").new()
var inputs={}
const DT=1./60.
func check(ok,title):
 print("PASS " if ok else "FAIL ",title)
 if !ok:errors+=1
func fresh():
 s.start()
 for i in 8:inputs[i]=s.basecmd()
func location(at):
 var z=s.BASE-at
 return Vector3(s.lane(z),0,z)
func _init():
 fresh()
 var a=s.players[0]
 var b=s.players[1]
 var p=s.players[3]
 s.board(a,0)
 s.board(b,0)
 s.cars[0].pos=location(3430)
 s.cars[1].pos=location(880)
 s.step(DT,inputs)
 check(a.depot==4 and b.depot==1 and s.players[2].depot==0,"independent orc checkpoints")
 check(s.cars[0].depot==4 and s.cars[1].depot==1,"independent garages")
 check(s.first_pad()==2 and s.pad(p)==5,"auto follows lead, rear sets cutoff")
 p.pad=1
 s.launch(p)
 check(p.sortie==2 and p.air.z==s.base_z(2),"host rejects stale pad behind rear truck")
 s.land(p)
 check(p.fly==s.t+4.,"road drone cooldown is 4 seconds")
 s.t=9.
 inputs[3].key=5
 s.step(DT,inputs)
 check(s.pad(p)==3,"manual pad advances")
 inputs[3].key=6
 s.step(DT,inputs)
 inputs[3].key=0
 check(s.pad(p)==5 and p.pad==0,"automatic pad restored")
 s.wreck(0,3)
 s.wreck(1,3)
 check(s.cars[0].pos.z==s.base_z(4) and s.cars[1].pos.z==s.base_z(1),"wrecks return to separate garages")
 s.t=a.respawn
 s.step(DT,inputs)
 check(a.alive and b.alive and a.pos.distance_to(s.garage(0))<4.9 and b.pos.distance_to(s.garage(1))<4.9,"personal respawn positions")
 for i in range(1,13):
  p.pad=i
  s.launch(p)
  s.flight(p,inputs[3],DT)
  check(p.drone and p.sortie==i and absf(p.air.z-s.base_z(i))<.1,"clear launch at end of section "+str(i))
  s.land(p)
  s.t+=9
 fresh()
 p=s.players[3]
 s.launch(p)
 var cmd=inputs[3]
 cmd.z=1.
 cmd.fast=true
 s.flight(p,cmd,DT)
 check(p.velocity.length()>0. and p.velocity.length()<1.2,"finite acceleration")
 for j in 90:s.flight(p,cmd,DT)
 check(p.drone and p.velocity.length()>49. and p.velocity.length()<53.,"boost reaches cruise")
 cmd.z=0.
 cmd.x=1.
 s.flight(p,cmd,DT)
 check(p.velocity.length()>45. and absf(p.bank)>.025,"lateral inertia and bank")
 var peer=preload("res://match.gd").new()
 peer.apply(bytes_to_var(var_to_bytes(s.state())))
 check(peer.players[3].velocity.is_equal_approx(p.velocity) and peer.players[3].sortie==p.sortie and absf(peer.players[3].bank-p.bank)<.001,"flight state replicated")
 cmd.x=0.
 for j in 95:s.flight(p,cmd,DT)
 check(p.drone and p.velocity.length()<.9 and absf(p.bank)<.02,"release brakes into stable hover")
 s.launch(p)
 s.launch(p)
 check(!p.drone and p.fly>s.t,"recall cooldown")
 fresh()
 p=s.players[3]
 var wire=load("res://map_volumes.res").wires
 var middle=wire[0].lerp(wire[1],.5)
 check(s.wall(middle+Vector3.UP,middle-Vector3.UP)<1.1,"cable swept contact")
 var gate=Vector3(0,6.2,s.BASE-32.)
 check(s.wall(gate+Vector3.BACK,gate+Vector3.FORWARD)<1.,"overhead gate")
 check(!s.blocked(Vector3(0,0,s.BASE-32),1.3),"gate clearance")
 p.drone=true
 p.air=gate+Vector3.BACK*.56
 p.velocity=Vector3.FORWARD*52
 s.flight(p,inputs[3],DT)
 check(!p.drone,"quad cannot pass through gate beam")
 var f=s.roads.fields[0]
 check(s.blocked(f+Vector3(19,0,0),.3),"minefield posts")
 for spec in s.roads.structures:
  if spec[2]=="barn":
   var fence=spec[0]+Vector3(10.6,0,14.5)
   if s.roads.clearance(fence)>5.:
    check(s.blocked(fence,.32),"farm rail collision")
    break
 check(s.wall(Vector3(-59.2,1,-115.3),Vector3(-58.2,1,-115.3))<1.,"village clothesline post")
 var sample=s.roads.trees[2][0][0]
 check(s.wall(sample+Vector3(-1,1,0),sample+Vector3(1,1,0))<2.,"tree blocks fire")
 var car=s.cars[0]
 car.pos=location(135)
 s.cars[1].pos=car.pos+Vector3.FORWARD*4.65
 car.speed=23.
 s.roll(car,DT,1.)
 check(car.speed==0 and car.pos.distance_to(s.cars[1].pos)>4.54,"truck to truck")
 a=s.players[0]
 a.pos=car.pos+Vector3.BACK*2.61
 inputs[0].z=1.
 s.walk(a,inputs[0],DT)
 check(a.pos.distance_to(car.pos)>2.58,"walker to vehicle")
 car.speed=-7.
 s.roll(car,DT,-1.)
 check(car.speed==0.,"vehicle to walker")
 b=s.players[1]
 b.pos=a.pos+Vector3.BACK*.63
 inputs[1].z=1.
 s.walk(b,inputs[1],DT)
 check(a.pos.distance_to(b.pos)>.61,"walker to walker")
 s.start(2)
 check(s.players[0].pad==0 and s.players[4].depot==0 and s.cars[1].depot==0,"round reset")
 print("TOTAL ERRORS ",errors)
 quit(errors)

