extends SceneTree
var errors=0
func check(ok,message):
 print("PASS " if ok else "FAIL ",message)
 if !ok:errors+=1
func _init():
 var s=preload("res://match.gd").new()
 s.start()
 var r=s.roads
 var woods=0
 for items in r.trees:woods+=items.size()
 print(woods," trees, ",r.mines.size()," field hazards, ",r.structures.size()," buildings")
 var blocked=0
 var bad=0
 var outside=0
 var jump=0.
 var lengths=Vector3.ZERO
 var old=r.centers(s.BASE)
 for d in int(s.LENGTH)+1:
  var z=s.BASE-d
  var current=r.centers(z)
  for k in 3:
   var p=Vector3(current[k],0,z)
   if absf(p.x)>r.bound(z)-1.4:outside+=1
   if r.surface(p)==0:bad+=1
   if s.blocked(p,1.45):blocked+=1
   if d>0:
    var dx=absf(old[k]-current[k])
    jump=maxf(dx,jump)
    if k==1 or absf(current[k]-current.y)>4.85:lengths[k]+=sqrt(dx*dx+1)
  old=current
 print("Road lengths excluding shared alignments ",lengths,"  Max lateral step ",jump," blocked ",blocked," outside ",outside)
 check(outside==0 and blocked==0 and bad==0 and jump<1.35,"continuous, unobstructed main and side alignments")
 var count=0
 for link in r.CROSSINGS:
  var a=link[0]
  var b=link[1]
  var good=true
  for i in range(mini(a,b),maxi(a,b)+1):
   var p=Vector3(r.connections[i].x,0,s.BASE-i)
   if s.blocked(p,1.45) or r.surface(p)==0:good=false
  if good:count+=1
 check(count==r.CROSSINGS.size(),"all nine cross lanes connected")
 var unsafe=0
 for m in r.mines:
  if r.clearance(m)<8:unsafe+=1
 check(unsafe==0 and r.mines.size()>0,"hazards clear of every road")
 var driver=s.players[0]
 s.board(driver,0)
 s.cars[0].pos=r.mines[0]
 s.check_mines()
 check(!driver.alive and s.cars[0].pos==s.garage(0) and s.spent.has(0),"vehicle loss and depot reset")
 var walker=s.players[1]
 walker.pos=r.mines[0]
 s.check_mines()
 check(walker.alive,"spent hazard cannot trigger twice")
 walker.pos=r.mines[1]
 s.check_mines()
 check(!walker.alive and s.spent.size()==2,"foot hazard")
 var other=preload("res://match.gd").new()
 other.apply(bytes_to_var(var_to_bytes(s.state())))
 check(other.spent==s.spent and other.roads.mines==r.mines and other.roads.trees==r.trees,"replicated events and identical map")
 s.start(2)
 check(s.spent.is_empty(),"side swap resets hazard state")
 check(s.blocked(r.trees[1][0][0],.3),"solid trunks")
 check(s.blocked(Vector3(26,0,s.BASE+9),.3),"solid motor pool building")
 print("TOTAL ERRORS ",errors)
 quit(errors)
