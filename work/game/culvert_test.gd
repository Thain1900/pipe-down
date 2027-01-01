extends SceneTree
const DT=1./60.
var errors=0
func check(ok,message):
 print("PASS " if ok else "FAIL ",message)
 if !ok:errors+=1

func _initialize():
 call_deferred("test")

func test():
 var sim=preload("res://match.gd").new()
 for round_no in [1,2]:
  sim.start(round_no)
  sim.enter_pipe()
  var orcs=sim.players.filter(func(p):return !p.pig)
  var keys={}
  var lanes={}
  for p in orcs:
   lanes[p.pos.x]=p.id
   var c=sim.basecmd()
   c.fast=true
   c.z=1.
   c.x=1.
   c.y=1.
   c.sel=(p.id+1)%3
   c.yaw=2.
   c.pitch=1.
   c.fire=true
   keys[p.id]=c
  check(lanes.size()==5,"distinct lanes in round %d"%round_no)
  for frame in 120:sim.step(DT,keys)
  var valid=true
  for p in orcs:
   if p.pos.y!=0. or lanes.get(p.pos.x)!=p.id or !p.crouch or !p.move or p.ammo!=20 or absf(p.pos.z-37.25)>.002:valid=false
  check(valid,"all five crawl independently with no sprint, jump or firing")
  var leader=orcs[0]
  keys[leader.id].z=0.
  var held=leader.pos
  for frame in 40:sim.step(DT,keys)
  check(leader.pos==held and !leader.move,"stationary player holds position")
  keys[leader.id].z=-1.
  for frame in 60:sim.step(DT,keys)
  check(absf(leader.pos.z-held.z-.47)<.001,"backward crawl")
  sim.out(leader,-1)
  leader.respawn=sim.t+DT
  sim.step(DT,keys)
  check(leader.alive and lanes[leader.pos.x]==leader.id and leader.pos.z==39. and leader.crouch,"respawn inside own bore")
  for frame in 1700:
   sim.step(DT,keys)
   if sim.stage==2:break
  check(sim.stage==2 and absf(sim.t-28.)<.15,"first player through opens town without a jam")
  for p in orcs:
   if p.crouch or p.pos.distance_to(sim.city.exits[keys[p.id].sel])>4.:valid=false
  check(valid,"town exits and standing movement restored")
 sim.start()
 sim.enter_pipe()
 for frame in 1750:
  sim.step(DT,{})
  if sim.stage==2:break
 check(sim.stage==2,"bots traverse the drain")
 var w=preload("res://scene.gd").new()
 root.add_child(w)
 w.static_geo=w.node(w)
 w.concrete=w.pbr("cement",3.5,"b4b6b4")
 w.lampmat=w.glow("fac180","ff923d",2.15)
 w.plate=w.pbr("metal",3.)
 w.drain()
 var pipe=w.tunnel
 pipe.visible=true
 var player={"alive":true,"pos":Vector3(0,0,39.),"move":true}
 var chase=pipe.follow(player,0,0.,0.,false,.25)
 check(chase[0].z>40. and pipe.rig[3].visible and !pipe.rig[4].visible,"third-person full body without rifle")
 var eye=pipe.follow(player,0,0.,0.,true,.25)
 check(eye[0].z<39. and !pipe.rig[3].visible,"first-person crawl view")
 var low=100.
 var high=0.
 var radius=0.
 var samples=[]
 for obj in pipe.rig[0].find_children("*","MeshInstance3D",true,false):
  if pipe.rig[4].is_ancestor_of(obj):continue
  var pts=PackedVector3Array()
  for i in obj.mesh.get_surface_count():
   var verts=obj.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
   for j in range(0,verts.size(),13):pts.append(verts[j])
  samples.append([obj,pts])
 var hand=[]
 for frame in 32:
  var z=39.-pipe.STRIDE*frame/32.
  pipe.pose(z,frame*DT,0,0,false)
  hand.append(pipe.arms[0][2].global_position)
  var inv=pipe.rig[0].global_transform.affine_inverse()
  for pair in samples:
   var points=(inv*pair[0].global_transform)*pair[1]
   for point in points:
    high=maxf(high,point.y)
    low=minf(low,point.y)
    radius=maxf(radius,Vector2(point.x,point.y-pipe.AXIS).length())
 print("Floor ",low,"   highest vertex ",high,"   radial extent ",radius)
 check(radius<.596 and high<.87 and low>-.004,"prone rig fits inside steel collars")
 check(hand[0].distance_to(hand[7])<.002 and hand[16].y>hand[7].y+.08,"palm stays planted during pull and lifts on return")
 w.district_view.free()
 w.standards.free()
 w.mine_display.free()
 w.mirror.free()
 w.reflect.free()
 w.sun.free()
 w.cam.free()
 w.free()
 print("TOTAL ERRORS ",errors)
 quit(errors)
