extends RefCounted
# Town movement is authoritative. Keep the same footprint for every skin.
const RADIUS=.31
const STAND=1.77
const CROUCH=1.12
const SKIN=.015
const GRAVITY=15.
const JUMP=5.

static func _base(s,pos:Vector3)->float:
 # A crouch on a cellar shelf can put the feet higher than the halfway
 # point between floors. The stair lane itself uses x/z, not this hint.
 if pos.y< -1.12:pos.y=-3.2
 return s.city.floor_y(pos)

static func _support(s,at:Vector3,base:float)->float:
 if at.y<=base+SKIN:return base
 return s.contact.town_support(at,RADIUS,base,SKIN)

static func grounded(s,p)->bool:
 return absf(p.pos.y-_support(s,p.pos,_base(s,p.pos)))<.002 and absf(p.vy)<.001

static func _vertical(s,p,dt:float,jump:bool):
 var at:Vector3=p.pos
 var base=_base(s,at)
 var floor_at=_support(s,at,base)
 var height=CROUCH if p.crouch else STAND
 # Old retry points may have been saved mid-penetration. Only recover
 # upward onto a low solid that already intersects the player's feet.
 if s.contact.volume(at+Vector3.UP*SKIN,RADIUS,height-SKIN):
  var top=s.contact.town_support(at,RADIUS,base,1.2)
  if top>at.y+SKIN:
   var raised=Vector3(at.x,top,at.z)
   if !s.contact.volume(raised+Vector3.UP*SKIN,RADIUS,height-SKIN):
    at=raised
    floor_at=top
    p.vy=0.
 if at.y<=floor_at+.001 and p.vy<=0.:
  at.y=floor_at
  p.vy=0.
  p.leap=Vector3.ZERO
  if jump and !p.crouch and base==0.:p.vy=JUMP
  else:
   p.pos=at
   return
 p.vy-=GRAVITY*dt
 var next_y=at.y+p.vy*dt
 if p.vy>0.:
  if s.contact.volume(at+Vector3.UP*height,RADIUS,p.vy*dt):
   next_y=at.y
   p.vy=0.
 elif next_y<=floor_at:
  next_y=floor_at
  p.vy=0.
  p.leap=Vector3.ZERO
 at.y=next_y
 p.pos=at

static func _horizontal(s,p,delta:Vector3):
 for offset in [Vector3.RIGHT*delta.x,Vector3.BACK*delta.z]:
  if offset.length_squared()<.00000001:continue
  var loc:Vector3=p.pos+offset
  loc.x=clampf(loc.x,-319.,319.)
  loc.z=clampf(loc.z,-449.,29.)
  if s.city.crossing(loc):continue
  var base=_base(s,p.pos)
  var floor_at=_base(s,loc)
  if absf(base-floor_at)>.36:continue
  # Follow the continuous ramp. When airborne or balanced on furniture,
  # keep actual feet height until the next vertical collision sweep.
  if p.pos.y<=base+.002:loc.y=floor_at
  else:loc.y=maxf(loc.y,floor_at)
  if !s.contact.walker(p,loc,s.cars,s.players,s.stage):p.pos=loc

static func _advance(s,p,velocity:Vector3,dt:float,jump:bool):
 var before:Vector3=p.pos
 if !p.crouch and s.contact.volume(before+Vector3.UP*CROUCH,RADIUS,STAND-CROUCH):
  p.crouch=true
  velocity=velocity.limit_length(s.CROUCH_SPEED*(s.PIG_SPEED if p.pig else 1.))
 # Bound each displacement even when stepping a replay with a coarse dt.
 var count=maxi(1,ceili(dt*velocity.length()/.16))
 var tick=dt/count
 for i in count:
  _vertical(s,p,tick,jump and i==0)
  _horizontal(s,p,velocity*tick)
 p.move=Vector2(p.pos.x-before.x,p.pos.z-before.z).length_squared()>.000001
 if !p.pig and p.pos.z< -225 and p.bridge<0:p.bridge=s.city.ward(p.pos)%4

static func walk(s,p,c,dt:float,velocity:Vector3):
 p.crouch=c.down
 _advance(s,p,velocity,dt,c.y>0.)

static func step(s,p,velocity:Vector3,dt:float):
 _advance(s,p,velocity,dt,false)

