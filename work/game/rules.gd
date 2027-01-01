extends SceneTree
var errors=0
func check(ok,name):
 print("PASS " if ok else "FAIL ",name)
 if !ok:errors+=1
func _init():
 var s=preload("res://match.gd").new()
 s.start()
 var input={}
 for i in 8:input[i]=s.basecmd()
 var a=s.players[0]
 var g=s.players[1]
 var rider=s.players[2]
 var pig=s.players[3]
 check(s.players.filter(func(q):return q.pig).size()==3,"five against three")
 a.pos=s.START[0]
 g.pos=a.pos
 rider.pos=a.pos
 s.board(a,0)
 s.board(g,1)
 s.board(rider,2)
 s.fire(rider)
 check(s.bolts.size()==0 and rider.ammo==20,"passenger cannot fire")
 pig.air=s.eye(g)+Vector3.FORWARD*10
 pig.drone=true
 s.fire(g)
 check(s.bolts.size()==1 and g.ammo==20,"mounted projectile")
 for j in 10:s.projectiles(1./60.)
 check(!pig.drone and s.bolts.is_empty(),"projectile intercept")
 pig.drone=true
 pig.air=s.eye(g)+Vector3(0,6,-38)
 pig.velocity=Vector3(14,1,4)
 var lead=s.intercept_hint(s.eye(g),pig)
 check(lead.x>pig.air.x,"moving drone has an offset sight cue")
 s.aim(g,s.eye(g),lead)
 s.t+=.1
 s.fire(g)
 for frame in 30:
  pig.last_air=pig.air
  pig.air+=pig.velocity/60.
  s.projectiles(1./60.)
 check(!pig.drone and g.ammo==20,"belt tracer reaches moving drone at the predicted point")
 pig.air=s.eye(g)+Vector3.FORWARD*191
 pig.velocity=Vector3.ZERO
 check(s.intercept_hint(s.eye(g),pig)==null,"no cue outside game projectile lifetime")
 s.cars[0].pos.z=70
 pig.air=s.cars[0].pos+Vector3.UP
 pig.drone=true
 s.flight(pig,input[3],1./60.)
 check(s.cars[0].pos==s.START[0] and s.cars[1].pos==s.START[1] and !g.alive and !rider.alive,"single hit car reset")
 check(is_equal_approx(a.respawn-s.t,15.),"respawn scheduled 15 seconds after death")
 s.t=a.respawn-.06
 s.step(.02,input)
 check(!a.alive,"no early respawn")
 s.step(.04,input)
 check(a.alive and g.alive,"crew returns after 15 seconds")
 for j in 21:
  s.fire(g)
  s.t+=.25
 check(g.ammo==0 and g.shots==20,"20 shot limit")
 s.out(g,3)
 s.t=g.respawn
 s.step(.01,input)
 check(g.alive and g.ammo==0 and g.reserve==0,"no refill on death")
 s.t=59.98
 s.step(.03,input)
 check(g.reserve==20 and g.ammo==0 and g.reload>s.t,"minute supply starts empty reload")
 s.fire(g)
 check(g.shots==20,"no firing during reload")
 s.t+=s.RELOAD_TIME
 s.step(.01,input)
 check(g.ammo==20 and g.reserve==0 and g.reload==0.,"automatic reload")
 s.fire(a)
 s.step(.05,input)
 check(a.ammo==19 and a.kick.y>0.,"shot kicks camera and aim")
 input[a.id].key=6
 s.step(.02,input)
 input[a.id].key=0
 check(a.reload>s.t and a.reserve==20,"manual reload starts")
 for j in 132:s.step(1./60.,input)
 check(a.ammo==20 and a.reserve==19 and a.kick==Vector2.ZERO,"partial magazine retained and kick settles")
 s.fire(a)
 s.start_reload(a)
 s.out(a,3)
 check(a.reload==0. and a.ammo==19 and a.reserve==19,"elimination cancels reload without losing reserve")
 s.t=a.respawn
 s.step(.01,input)
 s.enter_pipe()
 s.town()
 pig.pos=s.props[0][0]+Vector3.RIGHT*1.55
 s.disguise(pig)
 s.launch(pig)
 check(pig.copy>=0 and pig.drone,"hidden drone launch")
 s.land(pig)
 check(pig.fly==s.t+10.,"town drone cooldown is 10 seconds")
 s.t+=9.99
 s.launch(pig)
 check(!pig.drone,"no early relaunch")
 s.t=pig.fly
 s.launch(pig)
 check(pig.drone,"town drone ready after 10 seconds")
 s.land(pig)
 s.fire(pig)
 check(pig.copy<0 and pig.lock==s.t+30,"firing reveals")
 s.t+=29.98
 s.disguise(pig)
 check(pig.copy==-1,"cooldown active")
 s.t+=.03
 s.disguise(pig)
 check(pig.copy>=0,"cooldown complete")
 pig.pos=Vector3(0,0,0)
 for q in [a,g]:
  q.pos=Vector3(0,0,2)
  q.pitch=-.35
  q.ammo=s.MAG
  for j in 5:
   s.fire(q)
   s.t+=.2
  if q==a:check(pig.alive and pig.hp==5,"five hits on prop")
 check(!pig.alive,"ten combined hits")
 check(s.remaining()==2 and !s.done,"one pig eliminated")
 s.t+=3600
 s.step(.01,input)
 check(!s.done and s.remaining()==2,"unlimited hiding time")
 s.out(s.players[4],0)
 check(s.remaining()==1 and !s.done,"one pig can still defend")
 s.out(s.players[5],0)
 check(!s.done and s.times.is_empty(),"eliminations alone cannot finish")
 for player in s.players:
  if !player.pig:
   player.pos=s.FLAGS[0]+Vector3.BACK
   input[player.id].use=true
 for j in 150:s.step(1./60.,input)
 check(absf(s.progress[0]-2.5)<.001,"only one player contributes per flag")
 for cmd in input.values():cmd.use=false
 s.step(1./60.,input)
 check(s.progress[0]==2.,"interrupted flag keeps two seconds")
 for i in 5:
  check(s.flag_active(i) and s.near_flag(s.FLAGS[i])==i,"next site is open")
  if i==1 or i==3:check(s.near_flag(s.FLAGS[i+1])==-1,"one flag cannot unlock next group")
  a.pos=s.FLAGS[i]+Vector3.RIGHT*1.5
  input[a.id].use=true
  for j in 900:s.step(1./60.,input)
  check(s.times.size()==i+1 and s.done==(i==4),"flag "+"ABCDE"[i])
 var elapsed=s.t
 s.step(.05,input)
 check(s.first==elapsed and s.done and elapsed==s.t,"timer stops on fifth flag")
 s.start(2)
 check(s.players[0].pig and !s.players[3].pig and !s.players[6].pig and s.first==elapsed and s.times.is_empty() and s.progress.max()==0.,"side swap and reset")
 s.enter_pipe()
 s.town()
 for i in 5:
  var j=[3,4,5,6,7][i]
  s.players[j].pos=s.FLAGS[i]+Vector3.RIGHT
  input[j].use=true
 for group in 3:
  for frame in 899:s.step(1./60.,input)
  check(s.times.size()==2*group and !s.done,"no early capture in group %d"%group)
  for i in 5:
   if s.FLAG_GROUP[i]>group:check(s.progress[i]==0.,"no pre-charge on "+"ABCDE"[i])
  s.step(1./60.,input)
  check(s.times.size()==mini(5,2*group+2),"simultaneous flags in group %d"%group)
 check(absf(s.t-45.)<.001,"fastest staged capture takes 45 seconds")
 check(s.done and s.first==elapsed and s.t<elapsed and s.remaining()==3,"capture all five with three pigs alive")
 s.start(1)
 s.t=310.
 s.step(1./60.,input)
 check(s.players[0].reserve==s.MAX_RESERVE and s.players[0].supply==360.,"reserve cap and minute boundary")
 s.enter_pipe()
 s.town()
 pig=s.players[3]
 pig.ammo=1
 s.fire(pig)
 s.step(.02,input)
 check(pig.ammo==0 and pig.reload>s.t,"pig reloads empty rifle in town")
 s.t+=s.RELOAD_TIME
 s.step(.01,input)
 check(pig.ammo==s.MAG,"pig retains unlimited supply")
 print("TOTAL ERRORS ",errors)
 quit(errors)
