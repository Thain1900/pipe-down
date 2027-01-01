extends RefCounted
# Only the host advances this simulation. All peers use the same immutable map.
const Motion=preload("res://drip_motion.gd")
const FLAGS=[Vector3(-240,0,-123), Vector3(-80,0,-53), Vector3(80,0,-123), Vector3(-80,0,-323), Vector3(240,0,-323)]
const NAMES=["Millbank","Washhouse Row","Market Cross","Bell Hill","East Works"]
const CAPTURE=15.
const RESPAWN=15.
const PIG_SPEED=2.
const CROUCH_SPEED=2.3
const FLAG_GROUP=[0,0,1,1,2]
const GROUP_NAMES=["A + B","C + D","E"]
const MAG=20
const MAX_RESERVE=60
const RELOAD_TIME=2.15
const SUPPLY_INTERVAL=60.
const BELT_SPEED=116.
const BELT_LIFETIME=1.45
var progress=[0.,0.,0.,0.,0.]
var oink_pulse=0
var city=preload("res://drip_city.gd").new()
var TYPES=city.copies.names
const DRAIN=42.
const LEG=790.
const LENGTH=12.*LEG
const BASE=DRAIN+LENGTH
const START=[Vector3(-4,0,BASE),Vector3(4,0,BASE)]
const Handling=preload("res://handling.gd")
const SPEED=Handling.TOP
const REACH=4.9
const PICKUP_RADIUS=32.
const DISTRICTS=["Coldwater","Sawyer Woods","East Quarry","The Narrows","Relay Hill","Ironworks","West Marsh","North Pines","Old Silo","Stonebridge","Mill End","Dripton"]
var contact
const Flight=preload("res://flight.gd")
var practice_guard=-1
var practice_idle=false
var practice_refill=-1
var depot=0
var next_sortie=12.


var roads=preload("res://valley.gd").new()
var spent={}
func lane(z):return roads.centers(z).y
func constrain_car(v,r:Vector3,dt:float)->Vector3:
 var edge=roads.bound(r.z)-1.4
 if absf(r.x)>edge:
  r.x=clampf(r.x,-edge,edge)
  v.speed=move_toward(v.speed,0.,dt*16.)
 if r.z>BASE+49. or r.z<43 or contact.truck(v,r,cars,players):
  if absf(v.speed)>4.:sound("crunch",v.pos)
  v.speed=0.
  return v.pos
 return r
func check_mines():
 for k in 2:
  var hit=roads.mine_at(cars[k].pos,2.14,spent)
  if hit<0:continue
  spent[hit]=true
  sound("boom",roads.mines[hit])
  if practice_guard>=0 and practice_guard in cars[k].seats:continue
  wreck(k,-1)
  announce("Car "+"AB"[k]+(" lost in a minefield" if hit<roads.hidden_count else " hit an off-road mine"))
 for q in players:
  if q.pig or !q.alive or q.car>=0:continue
  var hit=roads.mine_at(q.pos,1.1,spent)
  if hit>=0:
   spent[hit]=true
   sound("boom",roads.mines[hit])
   out(q,-1)
func road_goal(pos,z):
 var here=roads.centers(pos.z)
 var there=roads.centers(z)
 var idx=1
 for j in [0,2]:
  if absf(here[j]-here.y)>4. and absf(here[j]-pos.x)<absf(here[idx]-pos.x):idx=j
 return there[idx]
func base_z(index=-1):return BASE-LEG*(depot if index<0 else index)
func garage(k):
 var z=base_z(cars[k].depot)
 return Vector3(lane(z)+START[k].x,0,z)
func lead():
 var z=BASE
 for q in players:
  if !q.pig and q.alive:z=minf(z,q.pos.z)
 return z
func district(z):return clampi(floori((BASE-z)/LEG),0,DISTRICTS.size()-1)
func advance():
 for car in cars:
  if car.seats.count(-1)<3:car.depot=maxi(car.depot,district(car.pos.z))
 var last=depot
 for p in players:
  if !p.pig and p.alive:
   save_progress(p)
   if p.request_car and p.car<0:offer_car(p)
   depot=maxi(p.depot,depot)
 if depot>last:announce("Lead   /   %02d   "%(depot+1)+DISTRICTS[depot])
func save_progress(p):
 var n=district(p.pos.z)
 if p.pig or stage!=0 or n<=p.depot:return
 p.depot=n
 p.checkpoint_time=t
 p.request_car=p.car<0

# A walker may bring forward one unused car. Protect existing crews and
# anyone returning to their vehicle. Never pull a garage backwards.
func offer_car(p):
 var z=base_z(p.depot)
 var center=Vector3(lane(z),0,z)
 var candidate=-1
 for i in 2:
  var v=cars[i]
  if v.pos.distance_to(center)<PICKUP_RADIUS and v.seats.has(-1):
   p.request_car=false
   return
  if v.depot>=p.depot or v.seats.count(-1)!=3 or absf(v.speed)>.2 or near_runner(v):continue
  var bay=center+Vector3.RIGHT*START[i].x
  var clear=true
  for other in cars:
   if bay.distance_to(other.pos)<5.:clear=false
  for other in players:
   if other.alive and other.car<0 and bay.distance_to(other.pos)<2.85:clear=false
  if clear and (candidate<0 or cars[candidate].depot<v.depot):candidate=i
 if candidate>=0:
  cars[candidate].depot=p.depot
  wreck(candidate,-1)
  cars[candidate].depart=t+2.
  p.request_car=false
  announce("Car "+"AB"[candidate]+" ready at "+DISTRICTS[p.depot])

# Pads are numbered by the END of the district, 1 through 12.
func first_pad():
 var rear=-INF
 for car in cars:
  if car.seats.count(-1)<3:rear=maxf(rear,minf(car.pos.z,base_z(car.depot)))
 if rear==-INF:
  for q in players:
   if q.active and !q.pig:rear=maxf(rear,q.pos.z if q.alive else base_z(q.depot))
 return district(rear)+1
func pad(p):
 var n=p.pad if p.pad>0 else district(lead())+1
 return clampi(n,first_pad(),DISTRICTS.size())
func spawn_foot(p):
 var z=base_z(p.depot)
 var row=[0,1,2,0,1,2,3,4][p.id]
 var origin=Vector3(lane(z)+[-2.,2.,-5.8,5.8,0.][row],0,z+3.4)
 for delta in [Vector3.ZERO,Vector3.BACK,Vector3.BACK*2,Vector3.RIGHT,Vector3.LEFT]:
  var loc=origin+delta
  if contact.volume(loc,.32,1.8):continue
  var free=true
  for v in cars:
   if loc.distance_to(v.pos)<2.9:free=false
  for q in players:
   if q!=p and q.alive and q.car<0 and loc.distance_to(q.pos)<.7:free=false
  if free:return loc
 return origin
func near_runner(car):
 for p in players:
  if !p.pig and p.alive and p.car<0 and p.pos.distance_squared_to(car.pos)<PICKUP_RADIUS*PICKUP_RADIUS:return true
 return false
func protected_spawn(z,unit=null):
 var origin=base_z(unit.depot if unit!=null else depot)
 return absf(z-origin)<=12.

var cover=[]
var props=[]
var solids=[]
var nav=AStarGrid2D.new()
var players=[]
var cars=[]
var bolts=[]
var fx=[]
var events=[]

var t=0.
var stage=0
var round_no=1
var first=0.
var done=false
var phase=0.
var tick=0
var times=[]
var spawns=[]
var rng=RandomNumberGenerator.new()

func _init():
 rng.seed=83
 for x in [-1,1]:
  for z in [65,83,103]:
   var p=Vector3(12*x,0,z)
   cover.append([p,Vector3(2,1.2,5)])
   solids.append(AABB(p-Vector3(1,0,2.5),Vector3(2,1.2,5)))
 for i in 5:city.copies.flag(FLAGS[i],i)
 props=city.props
 solids.append_array(city.solids)
 for site_index in [4*12+5,5*12+2,7*12+1]:
  var b=city.sites[site_index]
  spawns.append(b.pos+Vector3(1.7,0,b.hd+1.14))
 contact=preload("res://contact.gd").new(roads,solids)
 nav.region=Rect2i(-319,-449,639,479)
 nav.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
 nav.jumping_enabled=true
 nav.update()
 for b in city.solids:
  if b.end.y<=.02 or b.position.y>1.76:continue
  var low=Vector2i(ceili(b.position.x-.38),ceili(b.position.z-.38))
  var high=Vector2i(floori(b.end.x+.38),floori(b.end.z+.38))
  var rect=Rect2i(low,high-low+Vector2i.ONE).intersection(nav.region)
  if rect.has_area():nav.fill_solid_region(rect)
 for x in range(-319,320):
  if city.crossing(Vector3(x,0,-210)):nav.fill_solid_region(Rect2i(x,-224,1,29))
 for b in city.sites:
  nav.fill_solid_region(Rect2i(int(b.pos.x-b.hw),int(b.pos.z-3),4,7))

func remaining():
 var n=0
 for p in players:
  if p.pig and p.alive:n+=1
 return n

func return_point(p):
 var origin=city.exits[p.exit]
 if p.bridge>=0:origin=Vector3(city.avenues[p.bridge],0,-231)
 for target in [origin,city.exits[p.exit]]:
  for shift in [0.,1.4,-1.4,2.8,-2.8]:
   var candidate=target+Vector3.RIGHT*shift
   if contact.volume(candidate,.4,1.8):continue
   var ok=true
   for q in players:
    if !q.alive or q.id==p.id:continue
    if q.pos.distance_to(candidate)<(10. if q.pig else .86):ok=false
   if ok:return candidate
 return city.exits[p.exit]+Vector3.BACK*3.

func blocked(p,r):
 return contact.volume(p,r,1.7)
func wall(a,b):
 return contact.trace(a,b)
func is_pig(i,run):
 return i<6 and (i>=3 if run==1 else i<3)
func start(n=1,empty_seats=[]):
 practice_guard=-1
 practice_idle=false
 practice_refill=-1
 round_no=n
 depot=0
 spent.clear()
 next_sortie=12.
 if n==1:first=0.
 rng.seed=451
 t=0.
 tick=0
 done=false
 stage=0
 phase=0.

 progress=[0.,0.,0.,0.,0.]
 oink_pulse=0
 times.clear()
 cars.clear()
 players.clear()
 fx.clear()
 events.clear()
 bolts.clear()
 for j in 2:
  var car={"depot":0,"pos":START[j],"yaw":0.,"seats":[-1,-1,-1],"idle":0.,"depart":7.}
  Handling.reset(car)
  cars.append(car)
 var count=0
 var orcs=0
 for i in 8:
  var pig=is_pig(i,n)
  var p={"id":i,"pig":pig,"alive":true,"hp":10 if pig else 3,"pos":spawns[count] if pig else Vector3([-1.8,2.,-5.8,5.8,0.][orcs],0,BASE+(4.2 if orcs!=4 else 6.)),"yaw":PI if pig else 0.,"pitch":0.,"crouch":false,"seat":-1,"car":-1,"life":0.,"vy":0.,"leap":Vector3.ZERO,"ammo":MAG,"reload":0.,"delay":0.,"copy":-1,"lock":0.,"drone":false,"air":Vector3.ZERO,"fly":0.,"respawn":0.,"hit":-10.,"ouch":-10.,"pulse":-10.,"move":false,"exit":1,"capture":-1,"planted":0,"bridge":-1,"plan":-1,"ai":0.,"path":[],"deaths":0,"kills":0,"search":0,"action":0,"target":-1,"born":0.}
  # Preserve IDs for vehicles and snapshots, but never spawn an empty seat.
  p.active=i not in empty_seats
  p.reserve=0
  p.supply=SUPPLY_INTERVAL
  p.kick=Vector2.ZERO
  p.recovery=Vector2.ZERO
  p.aimed=false
  p.shots=0
  p.alive=p.active
  if pig:count+=1
  else:orcs+=1
  p.request_car=false
  p.checkpoint_time=-10.
  p.depot=0
  p.pad=0
  p.sortie=0
  Flight.reset(p)
  players.append(p)

func view(p):
 return Basis.from_euler(Vector3(p.pitch+p.kick.y,p.yaw+p.kick.x,0),EULER_ORDER_YXZ)
func eye(p):
 if stage==1 and !p.pig:return p.pos+Vector3(0,.39,-.506)
 if p.drone:return p.air
 if p.car>=0:return cars[p.car].pos+Vector3.UP*[1.63,2.65,1.55][p.seat]
 return p.pos+Vector3.UP*(.94 if p.crouch else (1.56 if p.copy<0 else .85))
func sound(id,x):
 fx.append([id,x])
func announce(s):
 events.push_front(s)
 if events.size()>4:events.pop_back()
func side(p):return "Pig" if p.pig else "Orc"
func out(p,by):
 if p.id==practice_guard:return
 if !p.alive:return
 if !p.pig and stage==0 and p.car<0:save_progress(p)
 p.alive=false
 holster(p)
 p.deaths+=1
 p.hp=0
 p.drone=false
 if p.car>=0:cars[p.car].seats[p.seat]=-1
 p.car=-1
 p.seat=-1
 p.copy=-1
 p.respawn=t+RESPAWN
 p.path.clear()
 if by>=0:players[by].kills+=1
 sound("pop",p.pos)
 announce("#%d  %s out" % [p.id+1,side(p)])
 p.capture=-1
func hurt(p,by):
 if p.id==practice_guard:return
 p.hp-=1
 p.ouch=t
 players[by].hit=t
 sound("hit",p.pos)
 if p.hp<=0:out(p,by)
func wreck(k,by):
 var car=cars[k]
 if practice_guard>=0 and practice_guard in car.seats:return
 if by>=0:sound("boom",car.pos)
 for i in car.seats:
  if i>=0:out(players[i],by)
 car.seats=[-1,-1,-1]
 Handling.reset(car)
 car.pos=garage(k)
 car.yaw=0.
 car.idle=0.
 car.depart=t
func land(p):
 p.drone=false
 p.fly=t+(4. if stage==0 else 10.)
 sound("pop",p.air)
func launch(p):
 if p.drone:
  land(p)
  return
 if t<p.fly or stage==1:return
 holster(p)
 p.drone=true
 p.sortie=pad(p) if stage==0 else 0
 if stage==0:
  var z=base_z(p.sortie)
  p.air=Vector3(lane(z)+(p.id%3-1)*2.4,18.,z)
  var follow=Vector3(lane(lead()),1.,lead())
  var nearest_z=INF
  for q in players:
   if q.pig or !q.alive or q.pos.z<z:continue
   if q.pos.z<nearest_z:
    nearest_z=q.pos.z
    follow=q.pos+Vector3.UP
  aim(p,p.air,follow)
 else:
  p.air=p.pos+Vector3.UP*1.96
  if contact.volume(p.air-Vector3.UP*.12,.15,.24):
   p.drone=false
   return
  p.pitch=-.12
 Flight.reset(p)
 sound("launch",p.air)
func nearest(p):
 var best=-1
 var d=city.PROP_RADIUS
 for i in city.loose_props.get(city.copies.bucket(p.pos),[]):
  var r=props[i][0].distance_to(p.pos)
  if r>=d or absf(props[i][0].y-p.pos.y)>.55:continue
  var a=p.pos+Vector3.UP*.79
  var b=props[i][0]+Vector3.UP*.79
  if wall(a,b)<a.distance_to(b)-.68:continue
  if r<d:
   best=i
   d=r
 return best
func copy_target(p):
 if p.drone or stage==0 or !p.alive:return -1
 var a=eye(p)
 var ray=-view(p).z
 var id=city.copies.pick(a,ray,contact,progress,CAPTURE)
 if id>=0:return id
 var j=nearest(p)
 return props[j][1] if j>=0 else -1
func disguise(p):
 if p.copy>=0:
  p.copy=-1
 elif p.pig and p.lock<=t and stage>0 and Motion.grounded(self,p):
  var id=copy_target(p)
  if id>=0:
   holster(p)
   p.copy=id
   p.vy=0.
func jump_out(p):
 var car=cars[p.car]
 sound("latch",car.pos)
 # Bot crews brake for a brief pickup. A human driver always has control.
 car.depart=maxf(car.depart,t+3.5)
 var side=-1. if p.seat==0 else 1.
 if p.seat==0:
  p.yaw=car.yaw
  p.pitch=0.
 car.seats[p.seat]=-1
 p.car=-1
 p.seat=-1
 # Try the nearest door first, then the other side, then the ends.
 var safest=INF
 var exit_dir=Vector3.ZERO
 for offset in [Vector3(side*2,0,0),Vector3(-side*2,0,0),Vector3(0,0,3.1),Vector3(0,0,-3.1),Vector3(3.6,0,0),Vector3(-3.6,0,0)]:
  var delta=offset.rotated(Vector3.UP,car.yaw)
  var pos=car.pos+delta
  if blocked(pos,.34) or pos.z<DRAIN or pos.z>BASE+49 or absf(pos.x)>roads.bound(pos.z)-.35:continue
  var score=0.
  for v in cars:
   var d=(pos-v.pos).rotated(Vector3.UP,-v.yaw)
   if absf(d.x)<1.55 and absf(d.z)<2.6:score+=1.
  for rider in players:
   if rider.id!=p.id and rider.alive and rider.car<0 and rider.pos.distance_to(pos)<.72:score+=1.
  if score<safest:
   safest=score
   exit_dir=delta
   if score==0.:break
 p.pos=car.pos+exit_dir+Vector3.UP*.38
 p.vy=3.6
 p.leap=exit_dir.normalized()*1.7+Vector3.FORWARD.rotated(Vector3.UP,car.yaw)*car.speed*.33
 p.crouch=false
func seat_available(car,seat,humans):
 if seat<0 or car.seats[seat]<0:return true
 return humans!=null and !humans.has(car.seats[seat])

func board(p,seat=-1,humans=null):
 if !p.alive or p.pig or stage!=0 or seat not in [-1,0,1,2]:return
 var idx=p.car
 if idx>=0:
  if seat<0:
   jump_out(p)
   return
  if seat==p.seat or !seat_available(cars[idx],seat,humans):return
 else:
  var best=REACH
  for j in 2:
   var d=p.pos.distance_to(cars[j].pos)
   if d<best and -1 in cars[j].seats and seat_available(cars[j],seat,humans):
    best=d
    idx=j
  if idx<0:return
 var c=cars[idx]
 var free=p.seat if p.car>=0 else c.seats.find(-1)
 if seat<0:seat=free
 # Numbered requests can trade places with a bot, never another human.
 var other=c.seats[seat]
 c.seats[free]=other
 if other>=0:
  players[other].seat=free
  players[other].yaw=c.yaw
  players[other].pitch=0.
 if seat==0 and absf(c.speed)<1. and near_runner(c):
  c.depart=maxf(c.depart,t+2.)
 c.seats[seat]=p.id
 holster(p)
 if p.car<0:sound("door",c.pos)
 p.car=idx
 p.request_car=false
 p.leap=Vector3.ZERO
 p.vy=0.
 p.crouch=false
 p.seat=seat
 p.pos=c.pos
 p.yaw=c.yaw
 p.pitch=0.
func holster(p):
 p.reload=0.
 p.kick=Vector2.ZERO
 p.recovery=Vector2.ZERO
 p.aimed=false
func start_reload(p):
 if p.reload>0. or p.ammo>=MAG or !p.alive or p.car>=0 or p.drone or p.copy>=0:return
 if stage==1 or (p.pig and stage!=2) or (!p.pig and p.reserve==0):return
 p.reload=t+RELOAD_TIME
 sound("mag_out",p.pos)
func update_rifle(p,dt):
 # Both the camera and host shots use this damped spring. Input stays independent.
 if p.kick!=Vector2.ZERO or p.recovery!=Vector2.ZERO:
  var k=19. if p.aimed else 15.
  var impulse=p.recovery+k*p.kick
  p.kick=(p.kick+dt*impulse)*exp(-k*dt)
  p.recovery=(p.recovery-k*dt*impulse)*exp(-k*dt)
  if p.recovery.length_squared()+p.kick.length_squared()<.0000001:
   p.recovery=Vector2.ZERO
   p.kick=Vector2.ZERO
 if !p.pig and t>=p.supply:
  var batches=1+floori((t-p.supply)/SUPPLY_INTERVAL)
  p.reserve=mini(MAX_RESERVE,p.reserve+batches*MAG)
  p.supply+=SUPPLY_INTERVAL*batches
 if p.id==practice_refill:
  p.ammo=MAG
  p.reload=0.
  p.fly=0.
 if p.reload>0.:
  if p.reload-t<=.57 and p.reload-t+dt>.57:sound("mag_in",p.pos)
  if t>=p.reload:
   var amount=MAG-p.ammo if p.pig else mini(MAG-p.ammo,p.reserve)
   p.ammo+=amount
   if !p.pig:p.reserve-=amount
   p.reload=0.
 elif p.ammo==0:start_reload(p)
func fire(p):
 if !p.alive or p.drone or p.delay>t or stage==1 or p.reload>0.:return
 var mounted=p.seat==1
 if p.car>=0 and !mounted:return
 if !mounted and p.ammo<=0:return
 if p.pig:
  if stage!=2:return
  p.copy=-1
  p.lock=t+30.
 p.delay=t+(.075 if mounted else (.32 if p.pig else .16))
 p.pulse=t
 var a=eye(p)
 var dir=-view(p).z
 sound("heavy" if mounted else "rifle",a)
 if mounted:
  bolts.append([a,dir*BELT_SPEED,p.id,BELT_LIFETIME,p.car])
  return
 p.ammo-=1
 p.shots+=1
 var force=(.68 if p.aimed else 1.)*(.83 if p.crouch else (1.2 if p.move else 1.))
 p.recovery+=Vector2(.32*sin(2.43*p.shots+p.id),1.23)*force
 var b=a+dir*110.
 var d=wall(a,b)
 if stage==0:d=minf(d,contact.vehicle_line(a,b,cars,p.car))
 var h=-1
 var air=false
 for q in players:
  if !q.alive or p.pig==q.pig:continue
  if q.drone:
   var near=Geometry3D.get_closest_point_to_segment(q.air,a,b)
   if q.air.distance_to(near)<.19 and near.distance_to(a)<d:
    h=q.id
    air=true
    d=near.distance_to(a)
  if stage==0:continue
  var shape=city.copies.hitbox(q.copy) if q.copy>=0 else Vector3(.9,1.28 if q.crouch else 2.07,.79)
  var hit=AABB(q.pos-Vector3(shape.x,0,shape.z)*.5,shape).intersects_segment(a,b)
  if hit!=null and a.distance_to(hit)<d:
   h=q.id
   air=false
   d=a.distance_to(hit)
 if h>=0:
  if air:
   land(players[h])
   p.hit=t
  else:hurt(players[h],p.id)
 fx.append(["shot",a+dir*.7-Vector3.UP*.19,a+dir*d])
func intercept_hint(origin,target):
 # Visual estimate for this game's constant-speed tracers. Steering breaks the prediction.
 var predicted=target.air
 for i in 6:
  predicted=target.air+target.velocity*(origin.distance_to(predicted)/BELT_SPEED)
 if predicted.y<0. or origin.distance_to(predicted)>BELT_SPEED*BELT_LIFETIME:return null
 return predicted
func projectiles(dt):
 for j in range(bolts.size()-1,-1,-1):
  var m=bolts[j]
  var a=m[0]
  var b=a+m[1]*dt
  m[3]-=dt
  var dist=minf(wall(a,b),contact.vehicle_line(a,b,cars,m[4]))
  if b.y<0:dist=minf(dist,a.distance_to(b)*a.y/(a.y-b.y))
  if dist<a.distance_to(b)-.0001:
   m[3]=0.
   b=a.move_toward(b,dist)
  for q in players:
   if !q.drone:continue
   var prev=q.last_air if q.last_air.distance_to(q.air)<3. else q.air
   var closest=Geometry3D.get_closest_point_to_segment(Vector3.ZERO,a-prev,b-q.air)
   if closest.length()<.23:
    land(q)
    players[m[2]].hit=t
    m[3]=0.
    break
  m[0]=b
  if m[3]<=0:bolts.remove_at(j)
func flight(p,c,dt):
 Flight.step(self,p,c,dt)
func drive(p,c,dt):
 roll(cars[p.car],dt,c.z,c.x,c.brake)
func roll(v,dt,throttle=0.,steering=0.,brake=false):
 var automatic=v.seats[0]<0 or (brake and v.depart>t and near_runner(v))
 var old_yaw=v.yaw
 var r=Handling.advance(v,roads,throttle,steering,brake,dt,automatic)
 var speed=v.speed
 v.pos=constrain_car(v,r,dt)
 if v.speed!=speed and absf(v.speed)<.1:
  v.yaw=old_yaw
  v.side=0.
  v.turn=0.
func city_step(p,velocity,dt):
 Motion.step(self,p,velocity,dt)

func pipe_lane(p):
 # The first two groups of three swap teams. Slots 6 and 7 stay orcs.
 return ((p.id%3 if p.id<6 else p.id-3)-2)*1.52
func crawl(p,c,dt):
 var before=p.pos.z
 var push=clampf(c.z,-1.,1.)
 var z=clampf(before-push*(.875 if push>0. else .47)*dt,14.,39.)
 p.pos=Vector3(pipe_lane(p),0,z)
 p.move=absf(before-z)>.0001
 p.crouch=true
 p.vy=0.
 p.leap=Vector3.ZERO
 p.yaw=clampf(p.yaw,-.72,.72)
 p.pitch=clampf(p.pitch,-.64,.44)
func walk(p,c,dt):
 if stage==1 and !p.pig:
  crawl(p,c,dt)
  return
 p.crouch=c.down
 var forward=Vector3(c.x,0,-c.z).rotated(Vector3.UP,p.yaw).limit_length()
 var vel=forward*(CROUCH_SPEED if p.crouch else (7. if c.fast else 4.55))
 if p.pig:vel*=PIG_SPEED
 if p.pig or stage==2:
  Motion.walk(self,p,c,dt,vel)
  return
 if c.y>0 and p.pos.y<.001 and !p.crouch:p.vy=5.
 p.vy-=dt*15.
 p.pos.y=maxf(0.,p.pos.y+p.vy*dt)
 if p.pos.y==0:
  p.vy=0.
  p.leap=Vector3.ZERO
 elif stage==0:vel+=p.leap
 p.move=vel.length()>.1
 for off in [Vector3.RIGHT*vel.x*dt,Vector3.BACK*vel.z*dt]:
  if off.length_squared()>0 and !contact.walker(p,p.pos+off,cars,players,stage):p.pos+=off
 if stage==0:
  p.pos.z=clampf(p.pos.z,DRAIN,BASE+49)
  var span=roads.bound(p.pos.z)-.35
  p.pos.x=clampf(p.pos.x,-span,span)
func enter_pipe():
 stage=1
 phase=t
 bolts.clear()
 announce("Drain open   /   Pigs can disguise")
 for p in players:
  if !p.active:continue
  holster(p)
  if p.drone:land(p)
  p.path.clear()
  if p.pig:continue
  p.car=-1
  p.seat=-1
  p.leap=Vector3.ZERO
  p.vy=0.
  p.pos=Vector3(pipe_lane(p),0,39.)
  p.move=false
  p.yaw=0.
  p.pitch=0.
  p.exit=p.id%3
  p.crouch=true
 for v in cars:v.seats=[-1,-1,-1]
func town():
 stage=2
 phase=t
 for p in players:
  if !p.active or p.pig:continue
  p.pos=return_point(p)
  p.move=false
  p.pitch=0.
  p.yaw=0.
  p.crouch=false
  p.path.clear()
 oink_pulse=0
 announce("Dripton   /   A + B open")
func basecmd():
 return {"x":0.,"z":0.,"y":0.,"fast":false,"brake":false,"down":false,"fire":false,"aim":false,"use":false,"key":0,"sel":-1,"yaw":0.,"pitch":0.}
func step(dt,inputs):
 if done:return
 tick+=1
 t+=dt
 var planting={}
 for p in players:
  if !p.active:continue
  p.capture=-1
  update_rifle(p,dt)
  p.move=false
  if !p.alive:
   if p.pig or t+.000001<p.respawn:continue
   p.alive=true
   p.hp=3
   p.born=t
   p.leap=Vector3.ZERO
   p.pos=spawn_foot(p) if stage==0 else (Vector3(pipe_lane(p),0,39) if stage==1 else return_point(p))
   p.pitch=0.
   p.yaw=0.
   p.vy=0.
   p.plan=-1
 # Resolve human seat changes before any driver advances a vehicle. This
 # prevents a bot handing over the wheel from driving twice in the same tick.
 if stage==0:
  for p in players:
   if p.pig or !p.alive:continue
   var request=inputs.get(p.id)
   if request==null:continue
   p.yaw=request.yaw
   p.pitch=clampf(request.pitch,-1.44,1.44)
   if request.key==1 or request.sel>=0:
    board(p,-1 if request.key==1 else request.sel,inputs)
 for p in players:
  if !p.alive:continue
  var c=inputs.get(p.id)
  if c==null:
   c=bot(p,dt)
   p.yaw=c.yaw
   p.pitch=clampf(c.pitch,-1.44,1.44)
   if !p.pig and stage==0 and (c.key==1 or c.sel>=0):board(p,-1 if c.key==1 else c.sel)
  elif stage!=0 or p.pig:
   p.yaw=c.yaw
   p.pitch=clampf(c.pitch,-1.44,1.44)
  if p.pig:
   if !p.drone and stage==0:
    if c.key in [4,5]:p.pad=clampi(pad(p)+(1 if c.key==5 else -1),first_pad(),12)
    elif c.key==6:p.pad=0
   if c.key==2:launch(p)
   elif c.key==3 and !p.drone:disguise(p)
  elif stage==1 and c.sel>=0:p.exit=c.sel
  if p.drone:
   flight(p,c,dt)
   continue
  p.aimed=c.aim and p.car<0 and p.copy<0
  if c.key==6 and (!p.pig or stage==2):start_reload(p)
  if p.car>=0:
   if p.seat==0:drive(p,c,dt)
   p.pos=cars[p.car].pos
  else:walk(p,c,dt)
  if c.fire:fire(p)
  if stage==2 and !p.pig and c.use and !c.fire and p.reload==0. and !p.move and t-p.ouch>.4 and Motion.grounded(self,p):
   var site=near_flag(p.pos)
   if site>=0 and !planting.has(site):
    p.capture=site
    planting[site]=p
 projectiles(dt)
 if stage==0:
  for j in 2:
   var car=cars[j]
   if car.seats[0]<0:roll(car,dt)
   for occupant in car.seats:
    if occupant>=0:players[occupant].pos=car.pos
   if car.seats.count(-1)==3:
    car.idle+=dt
    if car.idle>9 and car.pos!=garage(j) and !near_runner(car):wreck(j,-1)
   else:car.idle=0.
  advance()
  check_mines()
  for p in players:
   if !p.pig and p.alive and p.pos.distance_to(Vector3(0,0,42))<5.2:
    enter_pipe()
    break
 elif stage==1:
  for p in players:
   if !p.pig and p.alive and p.pos.z<14.55:
    town()
    break

 else:
  update_flags(planting,dt)
  if !done:
   var pulse=floori((t-phase+.000001)/30.)
   if pulse>oink_pulse:
    oink_pulse=pulse
    for pig in players:
     if pig.pig and pig.alive:sound("oink",pig.pos+Vector3.UP*.78)

# Derive unlocks from replicated progress so restores and clients agree.
func flag_group():
 if progress[0]<CAPTURE or progress[1]<CAPTURE:return 0
 if progress[2]<CAPTURE or progress[3]<CAPTURE:return 1
 return 2

func flag_active(i):
 return stage==2 and progress[i]<CAPTURE and FLAG_GROUP[i]==flag_group()

func near_flag(pos):
 for i in FLAGS.size():
  if flag_active(i) and pos.distance_squared_to(FLAGS[i])<5.0625:return i
 return -1

func update_flags(planting,dt):
 var group=flag_group()
 for i in FLAGS.size():
  if FLAG_GROUP[i]!=group or progress[i]>=CAPTURE:continue
  var p=planting.get(i)
  if p!=null and p.alive and t-p.ouch>.4:
   progress[i]=minf(CAPTURE,progress[i]+dt)
   if progress[i]>=CAPTURE-.000001:
    progress[i]=CAPTURE
    p.planted+=1
    p.capture=-1
    times.append(t)
    sound("flag",FLAGS[i])
    announce("ABCDE"[i]+"   /   "+NAMES[i]+" secured")
  else:
   progress[i]=floorf((progress[i]+.000001)/2.)*2.
 if group!=flag_group():announce("Flags open   /   "+GROUP_NAMES[flag_group()])
 if times.size()==FLAGS.size():
  done=true
  if round_no==1:first=t

func aim(c,a,b):
 var d=a.direction_to(b)
 c.yaw=atan2(-d.x,-d.z)
 c.pitch=asin(clampf(d.y,-1,1))
func route(p,c,goal):
 var src=Vector2i(roundi(p.pos.x),roundi(p.pos.z))
 var dest=Vector2i(roundi(goal.x),roundi(goal.z))
 if !nav.is_in_boundsv(src) or !nav.is_in_boundsv(dest):return
 if p.path.is_empty() or p.ai<t:
  p.ai=t+3.
  p.path=Array(nav.get_id_path(src,dest,true))
 while !p.path.is_empty():
  var v=Vector3(p.path[0].x,0,p.path[0].y)
  if v.distance_to(p.pos)>.42:
   goal=v
   break
  p.path.pop_front()
 aim(c,p.pos,goal)
 c.z=1.
 c.fast=true
func assault(p,c):
 if p.plan<0 or !flag_active(p.plan) or t>=p.action:
  p.path.clear()
  var best=INF
  var choice=-1
  for i in FLAGS.size():
   if !flag_active(i):continue
   var cost=p.pos.distance_to(FLAGS[i])-progress[i]*6.
   for ally in players:
    if ally!=p and ally.alive and !ally.pig and ally.plan==i:cost+=178.
   if cost<best:
    best=cost
    choice=i
  if choice<0:return
  p.plan=choice
  p.action=t+16.
 if p.pos.distance_to(FLAGS[p.plan])<1.94:
  c.use=true
  return
 route(p,c,FLAGS[p.plan])
func bot(p,dt):
 var c=basecmd()
 c.yaw=p.yaw
 c.pitch=p.pitch
 if practice_idle:
  c.brake=true
  return c
 if p.pig:
  if p.drone:
   var dest=Vector3.ZERO
   var dist=1e5
   for q in players:
    if q.pig or !q.alive or (stage==0 and protected_spawn(q.pos.z,q)):continue
    var pos=q.pos+Vector3.UP
    var d=p.air.distance_to(pos) + (12. if q.car>=0 and q.car!=p.id%2 else 0.)
    if d<dist:
     dist=d
     dest=pos
   if dist>(1160 if stage==0 else 999):
    c.key=2
    return c
   aim(c,p.air,dest)
   c.yaw+=.012*sin(t*4+p.id)
   c.fast=dist>125.
   c.z=.92 if stage==0 else .75
   return c
  if stage==0:
   if p.fly<t and t>=next_sortie and lead()<base_z(district(lead()))-13:
    c.key=2
    next_sortie=t+rng.randf_range(15.,24.)
   return c
  if p.copy<0 and p.lock<t and t-phase>.5:
   c.key=3
  if stage==1:return c
  var enemy=null
  var limit=17.
  for q in players:
   if !q.pig and q.alive:
    var dst=p.pos.distance_to(q.pos)
    if dst<limit and wall(eye(p),q.pos+Vector3.UP)>=eye(p).distance_to(q.pos+Vector3.UP)-.02:
     limit=dst
     enemy=q
  if enemy!=null and (limit<13 or p.ouch>t-4 or enemy.capture>=0):
   aim(c,eye(p),enemy.pos+Vector3.UP*1.2)
   c.yaw+=rng.randf_range(-.07,.07)
   if p.delay+.22<t and rng.randf()<dt*6:c.fire=true
  elif p.fly<t and t-phase>2+p.id%3:c.key=2
  elif p.pos.y>=0.:
   var best=-1
   var score=INF
   for i in FLAGS.size():
    if !flag_active(i):continue
    var cost=p.pos.distance_to(FLAGS[i])-progress[i]*20.
    if cost<score:
     best=i
     score=cost
   if best>=0 and p.pos.distance_to(FLAGS[best])>10.:
    if p.plan!=best:
     p.path.clear()
     p.plan=best
    route(p,c,FLAGS[best])
  return c
 if stage==0:
  if p.car>=0:
   var car=cars[p.car]
   if p.seat==0:
    var z=maxf(DRAIN,car.pos.z-21.)
    var dest=Vector3(road_goal(car.pos,z)+(p.car*2-1)*minf(2.34,(z-DRAIN)*.17),0,z)
    aim(c,car.pos,dest)
    c.x=clampf(angle_difference(c.yaw,car.yaw)*6,-1,1)
    if t>=car.depart:c.z=1.
    elif absf(car.speed)>0.:c.brake=true
   elif car.seats[0]<0 and t-p.born>5.:
    c.sel=0
    c.brake=t<car.depart
   elif p.seat==2 and car.seats[1]<0:c.sel=1
   elif p.seat==1:
    for q in players:
     if q.drone and q.air.distance_to(p.pos)<66:
      aim(c,eye(p),q.air+q.velocity*(q.air.distance_to(p.pos)/151.))
      c.yaw+=.026*sin(17*t)
      c.fire=rng.randf()<minf(.6,.014+p.deaths*.017)
      break
   return c
  var z=maxf(DRAIN,p.pos.z-10.)
  var goal=Vector3(road_goal(p.pos,z),0,z)
  var shortest=INF
  var priority=INF
  var moving=false
  for j in 2:
   var car=cars[j]
   var d=car.pos.distance_to(p.pos)
   # An occupied car missing its driver takes priority at the depot.
   var score=d-(13. if car.seats[0]<0 and car.seats.count(-1)<3 else 0.)
   if score<priority and d<150. and -1 in car.seats and (absf(car.speed)<5 or d<REACH):
    shortest=d
    priority=score
    goal=car.pos
    moving=absf(car.speed)>1.
  aim(c,p.pos,goal)
  c.z=1.
  c.fast=true
  if shortest<REACH:
   c.z=0.
   if t-p.born>5. or moving:c.key=1
  return c
 if stage==1:
  c.yaw=0.
  c.z=1.
  return c
 for q in players:
  if !q.pig or !q.alive:continue
  if q.copy>=0 and q.pulse<t-2 and !q.drone and !q.move:continue
  var to=q.pos+Vector3.UP*(.65 if q.copy>=0 else 1.3)
  if eye(p).distance_to(to)<33 and wall(eye(p),to)>=eye(p).distance_to(to)-.1 and p.ammo>0:
   aim(c,eye(p),to)
   c.yaw+=rng.randf_range(-.05,.05)
   c.fire=p.delay+.22<t
   return c
 assault(p,c)
 return c
func state():
 var units=[]
 for p in players:
  var q=p.duplicate()
  q.erase("path")
  units.append(q)
 return [t,stage,round_no,first,done,phase,units,cars.duplicate(true),bolts.duplicate(true),progress.duplicate(),times.duplicate(),events.duplicate(),fx.duplicate(true),depot,spent.duplicate()]
func apply(s):
 t=s[0]
 stage=s[1]
 round_no=s[2]
 first=s[3]
 done=s[4]
 phase=s[5]
 players=s[6]
 cars=s[7]
 bolts=s[8]
 progress=s[9]
 oink_pulse=floori((t-phase+.000001)/30.) if stage==2 else 0
 times=s[10]
 events=s[11]
 fx=s[12]
 depot=s[13]
 spent=s[14]



