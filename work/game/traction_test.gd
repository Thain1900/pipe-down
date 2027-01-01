extends SceneTree

const Handling=preload("res://handling.gd")
const DT=1./60.
var errors=0
var surface=2
var depth=0.
var right_only=false

func sample(pos:Vector3)->Vector2:
 return Vector2(surface,depth if !right_only or pos.x>0. else 0.)

func fresh(speed=0.):
 var v={"pos":Vector3.ZERO,"yaw":0.}
 Handling.reset(v)
 v.speed=speed
 return v

func run(v,frames,gas=1.,steer=0.,brake=false,empty=false):
 for i in frames:
  v.pos=Handling.advance(v,self,gas,steer,brake,DT,empty)
 return v

func check(ok,label):
 print("PASS " if ok else "FAIL ",label)
 if !ok:errors+=1

# Follow a 100 m radius bend at full throttle. Use the same look-ahead
# principle as the convoy so oscillations show up even on a uniform surface.
func corner(kind):
 surface=kind
 var car= fresh(25.)
 var peak=0.
 var centre=Vector3(100.,0.,0.)
 for frame in 360:
  var radial=centre.direction_to(car.pos)
  var goal=centre+radial.rotated(Vector3.UP,-.20)*100.
  var dir=car.pos.direction_to(goal)
  var steering=angle_difference(atan2(-dir.x,-dir.z),car.yaw)*6.
  run(car,1,1.,steering)
  peak=maxf(peak,absf(car.pos.distance_to(centre)-100.))
 print("SURFACE ",kind,"   maximum bend error ",peak," m")
 check(peak<4. and car.pos.x>60.,"maintains line through a bend")

func _init():
 var launch=[]
 var tops=[]
 var stops=[]
 var slip=[]
 var bounce=[]
 for i in 3:
  surface=i
  launch.append(run(fresh(),90).speed)
  tops.append(run(fresh(),540).speed)
  stops.append(-run(fresh(20.),240,0.,0.,true).pos.z)
  var bend=run(fresh(20.),36,1.,1.)
  slip.append(absf(bend.side))
  bounce.append(absf(bend.heave))
  check(bend.yaw<0. and bend.pos.x>0. and bend.roll>0.,"turn and lean on surface %d"%i)
  check(run(fresh(25.),120,0.,0.,false,true).speed==0.,"automatic stop on surface %d"%i)
 print("FIELD / DIRT / ASPHALT   speeds at 1.5s ",launch,"   top ",tops,"   brake distance ",stops,"   lateral slip ",slip)
 check(launch[0]<launch[1] and launch[1]<launch[2],"loose ground slows acceleration")
 check(tops[0]<tops[1] and tops[1]<tops[2] and tops[2]==25.,"90 km/h maximum")
 check(stops[0]>stops[1] and stops[1]>stops[2],"longer stop on loose surfaces")
 check(slip[1]>slip[2] and bounce[1]>bounce[2],"dirt slides and jostles more")
 corner(1)
 corner(2)
 var pickup=run(fresh(25.),90,0.,0.,true,true)
 check(pickup.speed==0. and pickup.pos.z> -14.,"emergency pickup brake")
 var crossing=fresh(25.)
 surface=0
 run(crossing,1)
 check(crossing.speed>24. and crossing.speed<25.,"surface change preserves momentum")
 surface=2
 var dry=run(fresh(25.),12)
 depth=1.
 var wet=run(fresh(25.),4)
 check(wet.heave<-.01 and wet.pitch<0.,"suspension compression")
 run(wet,8)
 print("WATER  speed ",wet.speed,"  pitch ",wet.pitch,"  heave ",wet.heave)
 check(dry.speed-wet.speed>2. and wet.splash>.1 and wet.heave>0.,"puddle drag, bow wave and rebound")
 right_only=true
 var edge=run(fresh(23.),12)
 check(edge.yaw<0. and edge.pos.x>0.,"uneven drag pulls into water")
 depth=0.
 run(wet,120)
 check(wet.speed==25. and wet.splash<.001 and absf(wet.heave)<.001,"puddle recovery")
 var coast=run(fresh(20.),60,0.)
 check(coast.speed>16. and coast.speed<20.,"rolling resistance")
 var reverse=run(fresh(16.),240,-1.)
 check(reverse.speed==-9. and reverse.pos.z>0.,"brake then reverse")
 run(reverse,15,-1.,1.)
 check(reverse.yaw>0.,"opposite yaw in reverse")
 var bend=run(fresh(23.),24,1.,1.)
 var old_yaw=bend.yaw
 run(bend,6,1.,0.)
 check(bend.steer==0. and bend.yaw<old_yaw,"steering centres before body momentum settles")
 run(bend,120,1.,0.)
 check(absf(bend.side)<.01 and absf(bend.roll)<.001,"regains grip")
 Handling.reset(bend)
 check(bend.side==0. and bend.turn==0. and bend.slip==0. and bend.pitch==0. and bend.roll==0. and bend.spring==0.,"wreck clears momentum")
 print("TOTAL ERRORS ",errors)
 quit(errors)
