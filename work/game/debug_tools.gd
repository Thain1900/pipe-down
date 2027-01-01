extends RefCounted
# Local tools only. Nothing in this file is an RPC or part of a host snapshot.
const SCENES=["DRIVER","FPV PILOT","FOOT APPROACH","PIPE CRAWL","FLAG RUN","MOVING PROP"]
var original={}
var retry={}
var district=0
var ward=5
var metrics=false
var idle=false
var slow=false
var shield=false
var supplies=false
var title="LIVE MATCH"
var message=""
var until=0.
var frames=[]
var selected=false

func active():return !original.is_empty()
func allowed(g):return !g.online and g.host and g.page=="play" and !g.test
func reset(s):
 original.clear()
 retry.clear()
 title="LIVE MATCH"
 selected=false
 metrics=false
 idle=false
 slow=false
 shield=false
 supplies=false
 s.practice_guard=-1
 s.practice_idle=false
 s.practice_refill=-1
 frames.clear()
 until=0.
 message=""
func notify(g,text):
 message=text
 until=g.clock+2.25
func sample(dt):
 if !metrics:return
 frames.append(dt*1000.)
 if frames.size()>100:frames.pop_front()
func save(g):
 var s=g.sim
 # The network snapshot deliberately omits bot paths, RNG and the host tick.
 var state=s.state()
 state[6]=s.players
 return {"sim":state.duplicate(true),"id":g.my,"tick":s.tick,"rng":s.rng.state,"sortie":s.next_sortie,"mouse":g.mouse,"spectate":g.spectate,"steps":g.footsteps,"title":title,"district":district,"slots":g.slots.duplicate(),"net_tick":g.net_tick}
func load_point(g,point):
 var s=g.sim
 s.apply(point.sim.duplicate(true))
 s.tick=point.tick
 s.rng.state=point.rng
 s.next_sortie=point.sortie
 g.my=point.id
 g.slots=point.slots.duplicate()
 g.net_tick=point.net_tick
 g.mouse=point.mouse
 g.spectate=point.spectate
 g.footsteps=point.steps
 title=point.title
 district=point.district
func open(g):
 if g.page!="play" or g.sim.done:return
 if !selected:
  var p=g.sim.players[g.my]
  district=g.sim.district(g.sim.lead()) if p.pig else p.depot
  selected=true
 g.escape=true
 g.clicked=false
 g.sel=-1
 g.key=0
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 g.ui.open("debug")
func resume(g):
 g.escape=false
 g.clicked=false
 g.key=0
 g.sel=-1
 g.mouse_grace=g.clock+.11
 g.ui.suspend()
 Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
func sync_controls(g):
 var s=g.sim
 s.practice_guard=g.my if shield else -1
 s.practice_idle=idle
 s.practice_refill=g.my if supplies else -1
func refresh(g):
 var s=g.sim
 var p=s.players[g.my]
 g.prev=s.stage
 g.seen=p.car
 g.last_seat=p.seat
 g.prior_drone=p.drone
 g.score_age=0.
 g.commands.clear()
 g.queue.clear()
 g.last_input.clear()
 if is_instance_valid(g.world):
  g.world.flying=-1
  g.world.wheel_fx.points.clear()
  g.world.wheel_fx.last=-1.
  for a in g.engines:a.stop()
 sync_controls(g)
 resume(g)
func begin(g):
 if active():return
 original=save(g)
 title="CURRENT POSITION"
 retry=save(g)
 metrics=true
func restore(g):
 if !allowed(g) or !active():return
 load_point(g,original)
 reset(g.sim)
 refresh(g)
 notify(g,"Match restored")
func mark(g):
 if !allowed(g) or g.sim.done:return
 begin(g)
 retry=save(g)
 notify(g,"Retry point saved")
 if g.escape:g.ui.open("debug")
func repeat(g):
 if !allowed(g) or !active():return
 load_point(g,retry)
 refresh(g)
 notify(g,"Retry point loaded")
func toggle(g,setting):
 if g.page!="play" or g.sim.done:return
 if setting=="metrics":
  metrics=!metrics
  frames.clear()
 else:
  if !allowed(g) or setting not in ["slow","shield","supplies","idle"]:return
  begin(g)
  set(setting,!get(setting))
  sync_controls(g)
 if g.escape:g.ui.open("debug")
func pick(g,dir):
 if !allowed(g):return
 district=posmod(district+dir,g.sim.DISTRICTS.size())
 g.ui.open("debug")
func pick_ward(g,dir):
 if !allowed(g):return
 ward=posmod(ward+dir,g.sim.city.names.size())
 g.ui.open("debug")
func pose_prop(s,p):
 # Find clear space by a real prop so the F key and collision checks still apply.
 for item in s.props:
  if s.city.ward(item[0])!=ward or absf(item[0].y)>.1:continue
  for dir in [Vector3.BACK,Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD]:
   var candidate=item[0]+dir*1.8
   if s.city.ward(candidate)!=ward or s.contact.volume(candidate,.5,1.8):continue
   if s.contact.walker(p,candidate,s.cars,s.players,s.stage):continue
   p.pos=candidate
   s.aim(p,s.eye(p),item[0]+Vector3.UP*.66)
   s.disguise(p)
   p.pitch=0.
   if p.copy>=0:return
func scenario(g,which):
 if !allowed(g) or g.sim.done or which<0 or which>=SCENES.size():return
 begin(g)
 var s=g.sim
 s.start(s.round_no)
 title=SCENES[which]
 var pig=which in [1,5]
 # Keep the current round's actor meshes and put the tester in the correct slot.
 g.my=3 if pig==s.players[3].pig else 0
 g.slots={1:g.my}
 g.spectate=g.my
 g.footsteps=0.
 g.net_tick=0
 var p=s.players[g.my]
 if which<3:
  s.depot=district
  for i in 2:
   var car=s.cars[i]
   car.depot=district
   car.pos=s.garage(i)
   car.depart=1.
   car.yaw=atan((s.lane(car.pos.z+2.)-s.lane(car.pos.z-2.))*.25)
  for q in s.players:
   if q.pig:continue
   q.depot=district
   q.pos=s.spawn_foot(q)
  match which:
   0:
    p.pos=s.cars[0].pos
    s.board(p,0)
   1:
    p.pad=district+1
    s.launch(p)
   2:
    var z=s.base_z(district+1)+10.
    p.pos=Vector3(s.lane(z),0,z)
    s.aim(p,p.pos,Vector3(s.lane(z-10.),0,z-10.))
 else:
  s.enter_pipe()
  if which>3:
   s.town()
   title+="   /   "+s.city.names[ward].to_upper()
   p.pos=s.city.spawn(ward)
   p.yaw=0.
   if which==5:pose_prop(s,p)
 s.events.clear()
 g.mouse=Vector2(p.yaw,p.pitch)
 sync_controls(g)
 retry=save(g)
 refresh(g)
 notify(g,title if which>3 else "Test started    /    "+title)
func handle(g,keycode):
 if g.page!="play":return false
 if keycode==KEY_F8 and active():
  restore(g)
  return true
 if keycode==KEY_F6 and active():
  repeat(g)
  return true
 if g.sim.done:return false
 if keycode==KEY_F3:
  if g.escape and g.ui.view=="debug":resume(g)
  else:open(g)
  return true
 if g.escape and g.ui.view=="debug":
  if keycode==KEY_ESCAPE:
   resume(g)
   return true
  if keycode in [KEY_LEFT,KEY_RIGHT] and !g.online:
   pick(g,1 if keycode==KEY_RIGHT else -1)
   return true
  if keycode in [KEY_M,KEY_G,KEY_S]:return true
 if keycode==KEY_F4:
  toggle(g,"metrics")
  return true
 if !allowed(g):return false
 match keycode:
  KEY_F5:mark(g)
  KEY_F7:toggle(g,"slow")
  KEY_F9:toggle(g,"idle")
  _:return false
 return true

func info(g):
 var s=g.sim
 var p=s.players[g.my]
 var at=p.air if p.drone else p.pos
 var mode="FPV" if p.drone else (s.TYPES[p.copy] if p.copy>=0 else (["DRIVER","GUNNER","RIDER"][p.seat] if p.car>=0 else ("PRONE" if s.stage==1 and !p.pig else "FOOT")))
 var lines=[
  "P%d   %s   /   %s   /   %s"%[p.id+1,"PIG" if p.pig else "ORC",["ROAD","DRAIN","TOWN"][s.stage],mode],
  "XYZ    %.1f   %.1f   %.1f"%[at.x,at.y,at.z],
  "Tick %d   •   %.2f s   •   HP %d"%[s.tick,s.t,p.hp]]
 if p.drone:
  lines.append("Speed %.1f m/s   •   Load %d%%"%[p.velocity.length(),roundi(p.load_factor*100.)])
  lines.append("Roll %+.1f°   •   Climb %+.1f"%[rad_to_deg(p.bank),p.velocity.y])
 elif p.car>=0:
  var v=s.cars[p.car]
  lines.append("%s   •   %.1f m/s   •   D%02d"%[["Field","Dirt","Asphalt"][v.surface],v.speed,v.depot+1])
  lines.append("Wet %d%%   •   Slip %d%%"%[roundi(v.wet*100.),roundi(v.slip*100.)])
 elif s.stage==0 and !p.pig:
  lines.append("Depot %02d   •   %s"%[p.depot+1,"Waiting for car" if p.request_car else "Saved"])
  lines.append("Surface   /   "+["Field","Dirt","Asphalt"][s.roads.surface(at)])
 elif p.pig:
  lines.append("Drone ready in %.1f s"%maxf(0.,p.fly-s.t))
  lines.append("Disguise lock %.1f s"%maxf(0.,p.lock-s.t))
 elif s.stage==1:
  lines.append("Exit   /   "+["West","Center","East"][p.exit])
  lines.append("Crawl   /   %.2f m"%maxf(0.,39.-at.z))
 else:
  lines.append("Flags %d/5   •   Ammo %d"%[s.times.size(),p.ammo])
  lines.append(s.city.names[s.city.ward(at)]+" / "+s.city.street(at))
 var bots=s.players.filter(func(unit):return unit.active).size()-g.slots.size()
 lines.append("%d %s   •   %d %s"%[g.slots.size(),"player" if g.slots.size()==1 else "players",bots,"bot" if bots==1 else "bots"])
 return lines
func report(g):
 var lines=info(g)
 lines.push_front("Pipe Down 0.15   /   "+("LAN" if g.online else title))
 lines.append("FPS %d   /   Draw calls %d"%[Engine.get_frames_per_second(),Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
 lines.append("Graphics   /   "+("High" if g.hi else "Light"))
 if active():lines.append("Bots idle %s   Slow %s   Shield %s   Refill %s"%[idle,slow,shield,supplies])
 return "\n".join(lines)

