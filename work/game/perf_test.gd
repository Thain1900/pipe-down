extends SceneTree

class FullRectangle:
 extends "res://contact.gd"
 func line_cells(grid:Dictionary,_a:Vector3,_b:Vector3,lo:Vector3,hi:Vector3,_padding:float):
  return nearby(grid,lo,hi)

func _init():
 var sim=preload("res://match.gd").new()
 var ref=FullRectangle.new(sim.roads,sim.solids)
 var rng=RandomNumberGenerator.new()
 rng.seed=160
 var rays=[]
 for i in 2000:
  var a=Vector3(rng.randf_range(-300,300),rng.randf_range(-3.,8.),rng.randf_range(-440,25))
  if i%2:
   a.z=rng.randf_range(150,9500)
   a.x=sim.lane(a.z)
  if i%7==0:a=a.snapped(Vector3(10,0,10))
  var step=Vector3(rng.randf_range(-145,145),rng.randf_range(-4,8),rng.randf_range(-145,145))
  if i%5==0:step.x=0.
  rays.append([a,a+step,[0.,.15,.08][i%3]])
 var distances=[]
 var start=Time.get_ticks_usec()
 for pair in rays:distances.append(ref.trace(pair[0],pair[1],pair[2]))
 var middle=Time.get_ticks_usec()
 for i in rays.size():
  var pair=rays[i]
  if sim.contact.trace(pair[0],pair[1],pair[2])!=distances[i]:
   push_error("Ray mismatch %d"%i)
   quit(1)
   return
 print("PASS ",rays.size()," identical rays. Rectangle ",middle-start," us, filtered ",Time.get_ticks_usec()-middle," us")
 var p={"pos":Vector3.ZERO}
 for i in sim.props.size():
  p.pos=sim.props[i][0]+Vector3(rng.randf_range(-4,4),0.,rng.randf_range(-4,4))
  var best=-1
  var dist=4.3
  for j in sim.props.size():
   var at=sim.props[j][0]
   var gap=at.distance_to(p.pos)
   if gap>=dist or absf(at.y-p.pos.y)>.55:continue
   var a=p.pos+Vector3.UP*.79
   var b=at+Vector3.UP*.79
   if ref.trace(a,b)<a.distance_to(b)-.68:continue
   best=j
   dist=gap
  if sim.nearest(p)!=best:
   push_error("Wrong nearby prop %d"%i)
   quit(1)
   return
 print("PASS ",sim.props.size()," identical fallback disguise queries")
 var view=preload("res://drip_render.gd").new()
 view.install_courtyards(sim.city)
 var flags=preload("res://standards.gd").new()
 var world=preload("res://scene.gd").new()
 world.plate=StandardMaterial3D.new()
 flags.setup(world,sim)
 sim.start()
 sim.enter_pipe()
 sim.town()
 for i in 120:
  var eye=sim.city.sites[i%96].pos+Vector3(rng.randf_range(-32,32),rng.randf_range(0.,40.),rng.randf_range(-34,34))
  view.update_courtyards(eye)
  for item in view.outdoor:
   var distance=item[0].position.distance_to(eye)
   if (distance<34. and !item[2]) or (distance>=40. and item[2]):
    push_error("Invalid detail switch")
    quit(1)
    return
 print("PASS courtyard transitions across 120 camera jumps")
 for i in 5:
  sim.progress[i]=sim.CAPTURE
  flags.sync(sim)
  for j in 5:
   if flags.sails[j][1].visible!=sim.flag_active(j):
    push_error("Stale flag ring")
    quit(1)
    return
 print("PASS flag unlocks after cached updates")
 view.free()
 flags.free()
 for obj in [world.district_view,world.standards,world.mine_display,world.mirror,world.reflect,world.sun,world.cam,world]:obj.free()
 quit()
