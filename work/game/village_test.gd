extends SceneTree
var failed=0
const DT=1./60.
var s=preload("res://match.gd").new()
var commands={}
func expect(ok,label):
 if !ok:failed+=1
 print("PASS " if ok else "FAIL ",label)
func reset():
 s.start()
 for i in 8:commands[i]=s.basecmd()
func _init():
 reset()
 var p=s.players[0]
 var z=s.base_z(2)
 p.pos=Vector3(s.lane(z),0,z+.06)
 commands[0].z=1.
 s.step(DT,commands)
 expect(p.depot==2 and p.request_car,"on-foot checkpoint saves with no free car nearby")
 expect(s.cars[0].pos==s.START[0] and s.cars[1].pos==s.START[1],"cars remain with nearby orcs")
 for i in [1,2,6,7]:s.players[i].pos.z-=68.
 s.step(DT,commands)
 expect(!p.request_car and s.cars[0].pos.z==z and s.cars[1].depot==0,"one free car arrives once available")
 s.out(p,-1)
 s.t=p.respawn
 s.step(DT,commands)
 expect(p.alive and p.depot==2 and p.pos.distance_to(s.cars[0].pos)<s.REACH,"walker respawns near delivered car")
 reset()
 s.board(s.players[0],0)
 s.board(s.players[1],0)
 p=s.players[6]
 p.pos=Vector3(s.lane(z),0,z-.1)
 s.step(DT,commands)
 expect(p.depot==2 and p.request_car and s.cars[0].seats[0]==0 and s.cars[1].seats[0]==1,"occupied cars protected")
 s.out(p,-1)
 s.t=p.respawn
 s.step(DT,commands)
 expect(p.pos.distance_to(Vector3(s.lane(z),0,z+3.4))<7,"walker alone still respawns forward")
 var peer=preload("res://match.gd").new()
 peer.apply(bytes_to_var(var_to_bytes(s.state())))
 expect(peer.players[6].depot==2 and peer.players[6].request_car,"pending pickup replicated")
 reset()
 s.enter_pipe()
 s.town()
 var pig=s.players[3]
 var count=0
 for i in 96:
  var item=s.props[i*3]
  pig.pos=item[0]+Vector3.RIGHT*1.5
  pig.copy=-1
  s.aim(pig,s.eye(pig),item[0]+Vector3.UP*.68)
  s.disguise(pig)
  if pig.copy==item[1]:
   var start=pig.pos
   for j in 10:s.city_step(pig,Vector3.LEFT*4.55,DT)
   if absf(start.distance_to(pig.pos)-4.55/6.)<.002:count+=1
   else:print("movement issue ",i," ",start," ",pig.pos)
  else:print("copy issue ",i," ",pig.pos)
 expect(count==96,"copy and move at all 96 frontages (%d)"%count)
 peer.apply(bytes_to_var(var_to_bytes(s.state())))
 expect(peer.players[3].copy==pig.copy and peer.players[3].pos.is_equal_approx(pig.pos),"prop position and skin replicated")
 pig.copy=-1
 for p1 in s.players:
  if p1!=pig:p1.pos=Vector3(0,0,29)
 var arch=0
 var stairs=0
 for b in s.city.sites:
  var clear=true
  for direction in [-1.,1.]:
   pig.pos=b.pos+Vector3.BACK*direction*(b.hd+1.)
   for j in 34:s.city_step(pig,Vector3.FORWARD*direction*6.,DT)
   if absf((pig.pos-b.pos).z)>b.hd-.5:clear=false
  if clear:arch+=1
  for skin in [-1,9]:
   pig.copy=skin
   pig.pos=b.pos+Vector3(-b.hw+1.6,0,4.5)
   var start=pig.pos
   for j in 90:s.city_step(pig,Vector3.FORWARD*6.,DT)
   var below=pig.pos
   for j in 90:s.city_step(pig,Vector3.BACK*6.,DT)
   if below.y< -3.1 and pig.pos.distance_to(start)<.02:stairs+=1
   elif b.index==0:print("stuck ",start,below,pig.pos)
 expect(arch==96,"both entrances of %d buildings"%arch)
 expect(stairs==192,"up and down 96 staircases, human and prop (%d)"%stairs)
 var links=0
 for path in s.city.routes:
  pig.pos=path[0]+Vector3(0,-3.2,-1.)
  var ok=true
  for target in path+[path[-1]-Vector3.BACK]:
   var dest=target-Vector3.UP*3.2
   for j in range(ceili(pig.pos.distance_to(dest)*10.)+1):
    var speed=(dest-pig.pos).limit_length(.1)/DT
    s.city_step(pig,speed,DT)
   if pig.pos.distance_to(dest)>.1:
    print("blocked ",pig.pos," to ",dest)
    ok=false
    break
  if ok:links+=1
 expect(links==8,"eight traversable underground routes (%d)"%links)
 pig.copy=-1
 var crosses=0
 for x in s.city.avenues:
  pig.pos=Vector3(x,0,-188.)
  for j in 460:s.city_step(pig,Vector3.FORWARD*6.,DT)
  if pig.pos.z< -233:crosses+=1
 expect(crosses==4,"four walkable bridges")
 print("TOTAL ERRORS ",failed)
 quit(failed)
