extends SceneTree

var errors=0
func check(ok,what):
 print("PASS " if ok else "FAIL ",what)
 if !ok:errors+=1

func can_copy(sim,id,b):
 var pig=sim.players[3]
 var target=b.get_center()
 target.y=minf(target.y,.42)
 for axis in [Vector3.BACK,Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD]:
  var at=target+axis*(1.35+absf(b.size.dot(axis))*.5)
  at.y=0.
  if sim.contact.volume(at+Vector3.UP*.01,.31,1.77):continue
  pig.pos=at
  pig.copy=-1
  sim.aim(pig,sim.eye(pig),target)
  sim.disguise(pig)
  if pig.copy==id:return true
 return false

func _init():
 var sim=preload("res://match.gd").new()
 var city=sim.city
 sim.start()
 sim.enter_pipe()
 sim.town()
 var counts=[]
 var per_ward=[]
 var per_lot=[]
 for pair in [[counts,10],[per_ward,8],[per_lot,96]]:
  pair[0].resize(pair[1])
  pair[0].fill(0)
 var blockers=0
 var overlapped=0
 var copied=0
 var placed=[]
 for item in city.courtyards:
  var pos=item[1]
  var lot=city.site(pos)
  counts[item[0]]+=1
  per_ward[lot.ward]+=1
  per_lot[lot.ward*12+lot.index]+=1
  var b=city.copies.entries[item[3]].bounds
  if can_copy(sim,item[3],b):copied+=1
  else:print("Cannot copy ",city.COURT_NAMES[item[0]]," ",pos)
  for previous in placed:
   if b.intersects(previous):
    print("Overlap ",b," with ",previous)
    overlapped+=1
  placed.append(b)
  for a in city.avenues:
   var dx=absf(pos.x-a)-.5*b.size.x
   if dx<7.6 or absf(absf(pos.x-a)-42.5)-.5*b.size.x<2.1:blockers+=1
  for row in city.rows:
   if absf(pos.z-row-22.)-.5*b.size.z<7.5:blockers+=1
  for site in city.sites:
   if absf(pos.x-site.pos.x)-.5*b.size.x<2. and absf(pos.z-site.pos.z)-.5*b.size.z<22.:blockers+=1
  if absf(pos.z+210.)-.5*b.size.z<18.:blockers+=1
 print("Kinds ",counts," / neighborhoods ",per_ward)
 print("Total ",placed.size()," / min per lot ",per_lot.min()," / max ",per_lot.max())
 check(placed.size()>=550 and counts.min()>=12,"all ten models distributed throughout the village")
 check(per_lot.min()>=2,"all 96 addresses have nearby detail")
 check(blockers==0,"streets, alleys, doors and quays remain open")
 check(overlapped==0,"distinct footprints for all new props")
 check(copied==placed.size(),"reachable copies from adjacent ground (%d)"%copied)
 var routes=0
 for exit in city.exits:
  for flag in sim.FLAGS:
   if !sim.nav.get_id_path(Vector2i(exit.x,exit.z),Vector2i(flag.x,flag.z)).is_empty():routes+=1
 check(routes==15,"all drain exits connect to all flags")
 var view=preload("res://drip_render.gd").new()
 var world=preload("res://models.gd").new()
 view.install_courtyards(city)
 var tested={}
 var matched=0
 for i in city.courtyards.size():
  var item=city.courtyards[i]
  var kind=item[0]
  if tested.has(kind):continue
  tested[kind]=true
  var obj=view.outdoor[i][0]
  var lod=view.street_meshes[kind]
  view.update_courtyards(item[1])
  var replica=view.mimic(world,city,item[3],item[1]).get_child(0)
  var same=obj.mesh==lod[1] and replica.mesh==obj.mesh and replica.material_override==obj.material_override and replica.rotation.is_equal_approx(obj.rotation)
  view.update_courtyards(item[1]+Vector3.UP*52.)
  if same and obj.mesh==lod[0] and lod[0].get_faces().size()<lod[1].get_faces().size():matched+=1
 check(matched==10,"all ten disguises match nearby meshes and switch to lighter scenery at distance")
 world.free()
 view.free()
 print("TOTAL ERRORS ",errors)
 quit(errors)
