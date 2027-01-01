extends RefCounted

# Distances in metres, angles in radians. Positive steering and side velocity
# point right in the truck's frame. The hull faces local -Z.
const WHEELBASE=2.72
const HALF_TRACK=1.024
const RADIUS=.508
const REVERSE=9.
const TOP=25.

static func reset(v):
 v.steer=0.
 v.spin=0.
 v.speed=0.
 v.side=0.
 v.turn=0.
 v.wheel_angle=0.
 v.surface=2
 v.wet=0.
 v.splash=0.
 v.slip=0.
 v.pitch=0.
 v.roll=0.
 v.heave=0.
 v.spring=0.

# Sample the actual tyre positions so the front axle hits water first and
# a one-sided puddle can pull the nose toward its deeper side.
static func advance(v,roads,throttle:float,steering:float,brake:bool,dt:float,automatic:=false)->Vector3:
 var right:=Vector3.RIGHT.rotated(Vector3.UP,v.yaw)*HALF_TRACK
 var front:=Vector3.FORWARD.rotated(Vector3.UP,v.yaw)*(.5*WHEELBASE)
 var fl:Vector2=roads.sample(v.pos+front-right)
 var fr:Vector2=roads.sample(v.pos+front+right)
 var rl:Vector2=roads.sample(v.pos-front-right)
 var rr:Vector2=roads.sample(v.pos-front+right)
 var track:=(fl+fr+rl+rr)*.25
 var before:float=v.speed
 var speed:=absf(before)
 var pace:=speed/TOP
 var entry:=maxf(0.,track.y-v.wet)*pace
 v.wet=track.y
 v.surface=roundi(track.x)
 v.splash=minf(1.,v.splash*exp(-7.*dt)+entry*2.4)
 var pull:=(fr.y+rr.y-fl.y-rl.y)*.5
 var dirt:=clampf(track.x,0.,1.)
 var paved:=maxf(track.x-1.,0.)
 var grip:=(.48+.24*dirt+.28*paved)*(1.-.55*track.y)
 var limit:=15.+7.5*dirt+2.5*paved
 var accel:=(9.-4.6*pace*pace)*grip
 var resistance:=1.2+.0019*speed*speed+2.2*(1.-paved)+1.4*(1.-dirt)
 var stopping:=brake or automatic or before*throttle<0.
 if stopping:
  var decel:=(12. if brake else 10.)*grip
  # Keep empty trucks and emergency pickups within reach after an exit.
  if automatic:decel=24. if brake else 13.
  v.speed=move_toward(before,0.,decel*dt)
 elif is_zero_approx(throttle):
  v.speed=move_toward(before,0.,resistance*dt)
 else:
  var target:=clampf(throttle,-1.,1.)*(limit if throttle>0. else REVERSE)
  var rate:=accel if absf(target)>speed else resistance+2.
  v.speed=move_toward(before,target,rate*dt)
 # Water resistance grows quadratically, plus a short bow-wave impulse on entry.
 v.speed=move_toward(v.speed,0.,track.y*speed*speed*.026*dt+entry*1.65)

 # Bicycle model with progressive steering lock and a damped yaw response.
 var steer:=clampf(steering,-1.,1.)
 var wind:=11. if steer*v.steer<=0. else 5.8
 v.steer=move_toward(v.steer,steer,wind*dt)
 v.wheel_angle=atan(.63*v.steer*WHEELBASE/(WHEELBASE+.023*speed*speed))
 var target_turn:float=v.speed*(tan(v.wheel_angle)*(.61+.39*grip)/WHEELBASE+pull*.015)
 v.turn=lerpf(v.turn,target_turn,1.-exp(-16.*grip*dt))
 v.turn=clampf(v.turn,-absf(v.speed)*.25,absf(v.speed)*.25)
 var change:float=v.turn*dt
 v.yaw-=change
 # Resolve the old world momentum in the new truck frame before the tyres
 # oppose sideslip. Loose surfaces take longer to recover after a turn.
 var side:float=v.side*cos(change)-v.speed*sin(change)
 v.speed=v.speed*cos(change)+v.side*sin(change)
 var ideal:float=v.turn*.5*WHEELBASE*(1.-pace)
 var force:=(ideal-side)*(3.+18.*grip*grip)
 var capacity:=24.*grip*(.68 if stopping else 1.)
 var lateral:=clampf(force,-capacity,capacity)
 v.side=move_toward(side,ideal,absf(lateral)*dt)
 if absf(v.speed)<.02 and absf(v.side)<.02:v.side=0.
 var skid:=clampf((absf(side-ideal)-.6)*.31,0.,1.)
 v.slip=lerpf(v.slip,skid,1.-exp(-12.*dt))
 # Bound total velocity, including any residual slide after countersteering.
 var velocity:=Vector3(v.side,0,-v.speed).limit_length(TOP)
 v.speed=clampf(-velocity.z,-REVERSE,TOP)
 v.side=velocity.x
 v.spin+=v.speed*dt/RADIUS

 # Sprung body only. Keep wheel contact and the gameplay hitbox level.
 var rough:=(1.-paved)*(.024+.03*(1.-dirt))*pace
 var ripple:=rough*(sin(v.spin*.71)+.48*sin(v.spin*1.41))
 var dive:=clampf((v.speed-before)/dt*.004,-.066,.045)
 v.pitch=lerpf(v.pitch,dive+ripple*.55,1.-exp(-9.*dt))
 v.roll=lerpf(v.roll,.004*lateral+ripple*.4,1.-exp(-8.*dt))
 v.spring-=entry*1.9
 v.spring+=((ripple-v.heave)*340.-v.spring*16.)*dt
 v.heave+=v.spring*dt
 return v.pos+velocity.rotated(Vector3.UP,v.yaw)*dt
