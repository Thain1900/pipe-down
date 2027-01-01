extends RefCounted
# Assisted arcade FPV. All motion is evaluated by the match host.
const RADIUS=.13
static func reset(p):
 p.velocity=Vector3.ZERO
 p.bank=0.
 p.tilt=0.
 p.load_factor=.18
 p.last_air=p.air
 p.heading=p.yaw
 p.elevation=p.pitch
static func motion(p,c,dt,t,road):
 p.last_air=p.air
 var top=(52. if c.fast else 39.) if road else (22. if c.fast else 13.)
 var blend=1.-exp(-24.*dt)
 var turn=angle_difference(p.heading,p.yaw)
 p.heading=lerp_angle(p.heading,p.yaw,blend)
 p.elevation=lerpf(p.elevation,p.pitch,blend)
 var frame=Basis.from_euler(Vector3(p.elevation,p.heading,0),EULER_ORDER_YXZ)
 var input=frame*Vector3(c.x*.77,0,-c.z)+Vector3.UP*c.y*.65
 var power=clampf(input.length(),0.,1.)
 var desired=input.limit_length()*top
 var gust=Vector3(sin(t*1.36+p.id)+.24*sin(6.*t),.15*sin(3.7*t),cos(.97*t))*minf(.48,p.air.y*.11)
 var change=desired+gust-p.velocity
 var rate=55. if road else 31.
 if power<.01 or change.dot(p.velocity)<0:rate*=1.26
 var dv=(change*(1.-exp(-dt*(5.8 if road else 8.3)))).limit_length(rate*dt)
 p.velocity+=dv
 var local=frame.inverse()*(dv/maxf(dt,.001))
 var roll=clampf(-.008*local.x-.18*c.x+turn*.55,-.81,.81)
 p.bank=lerpf(p.bank,roll,1.-exp(-8.*dt))
 p.tilt=lerpf(p.tilt,clampf(.007*local.z-.21*c.z,-.62,.42),1.-exp(-9.*dt))
 var demand=.19+.37*p.velocity.length()/top+.27*dv.length()/(rate*dt)+.12*maxf(c.y,0.)+.09*float(c.fast)*power
 p.load_factor=lerpf(p.load_factor,clampf(demand,.12,1.),1.-exp(-12.*dt))
 p.air+=p.velocity*dt
static func contact(p,q):
 var closest=Geometry3D.get_closest_point_to_segment(q,p.last_air,p.air)
 return closest.distance_to(q)
static func step(s,p,c,dt):
 var road=s.stage==0
 motion(p,c,dt,s.t,road)
 var a=p.last_air
 var b=p.air
 var span=s.roads.WIDTH+4 if road else 319.
 if absf(b.x)>span or b.z<(39. if road else -449.) or b.z>(s.BASE+55 if road else 29.) or b.y<(.095 if road else -3.06):
  s.land(p)
  return
 if b.y>78.:
  p.air.y=78.
  p.velocity.y=minf(p.velocity.y,0.)
  b=p.air
 if s.contact.trace(a,b,RADIUS)<a.distance_to(b)-.00001 or s.contact.volume(b-Vector3.UP*.07,RADIUS,.14):
  s.land(p)
  return
 if road:
  for k in 2:
   var car=s.cars[k]
   if b.distance_squared_to(car.pos)>24.:continue
   var inv=Basis(Vector3.UP,-car.yaw)
   var hull=AABB(Vector3(-1.08,0,-2.27),Vector3(2.16,2.06,4.54)).grow(RADIUS)
   var turret=AABB(Vector3(-.53,1.98,-.74),Vector3(1.06,.92,1.51)).grow(RADIUS)
   var start=inv*(a-car.pos)
   var end=inv*(b-car.pos)
   if hull.has_point(end) or turret.has_point(end) or hull.intersects_segment(start,end)!=null or turret.intersects_segment(start,end)!=null:
    if !s.protected_spawn(car.pos.z,car):s.wreck(k,p.id)
    s.land(p)
    return
 for q in s.players:
  if q.drone and q.id!=p.id and contact(p,q.air)<.26:
   s.land(q)
   s.land(p)
   return
  if q.pig or !q.alive or q.car>=0 or q.pos.distance_squared_to(b)>10:continue
  var pair=Geometry3D.get_closest_points_between_segments(a,b,q.pos+Vector3.UP*.26,q.pos+Vector3.UP*(.91 if q.crouch else 1.56))
  if pair[0].distance_to(pair[1])<.48:
   if !road or !s.protected_spawn(q.pos.z,q):s.out(q,p.id)
   s.land(p)
   return
