extends SceneTree
var errors=0
func check(condition,label):
 print("PASS " if condition else "FAIL ",label)
 if !condition:errors+=1

func _init():
 var sim=preload("res://match.gd").new()
 sim.start()
 var map=sim.roads
 var markers=preload("res://mine_display.gd").new()
 var visible=map.mines.size()-map.hidden_count
 print("Visible ",visible,"  hidden ",map.hidden_count)
 var invalid=0
 var pieces={}
 for i in map.mines.size():
  var p=map.mines[i]
  var hidden=i<map.hidden_count
  if hidden!=map.in_field(p) or map.clearance(p)<8. or map.surface(p)>0 or map.obstructed(p,1.4):invalid+=1
  if map.mine_at(p,.1)!=i:invalid+=1
  if !hidden:pieces[Vector2i(int((map.BASE-p.z)/395.),int(signf(p.x)))]=true
 check(invalid==0,"all mines in the correct zones, clear of roads and obstacles")
 check(visible>10000 and pieces.size()==48,"scatter covers both sides of every section")
 var fields={}
 for i in map.hidden_count:
  for field in map.fields:
   if map.mines[i].distance_to(field)<38.:fields[field]=true
 check(fields.size()==map.fields.size(),"every marked field has hidden hazards")
 var id=map.hidden_count
 var pos=map.mines[id]
 markers.sync(map,pos,{})
 var other=markers.visible_ids[-1]
 var count=markers.visible_ids.size()
 check(id in markers.visible_ids and count==markers.multimesh.visible_instance_count and count<500,"camera-local instancing")
 var driver=sim.players[0]
 sim.board(driver,0)
 sim.cars[0].pos=pos
 sim.check_mines()
 var peer=preload("res://match.gd").new()
 peer.apply(bytes_to_var(var_to_bytes(sim.state())))
 markers.sync(peer.roads,pos,peer.spent)
 check(!driver.alive and peer.spent.has(id) and id not in markers.visible_ids and count-1==markers.visible_ids.size(),"remote detonation removes only the affected marker")
 markers.sync(map,pos,{other:true})
 check(id in markers.visible_ids and other not in markers.visible_ids,"different snapshot with same spent count")
 sim.start(2)
 markers.sync(map,pos,sim.spent)
 check(markers.visible_ids.size()==count,"round reset restores markers")
 var exposed=0
 for zone in map.fields:
  markers.sync(map,zone,{})
  for n in markers.visible_ids:
   if n<map.hidden_count:exposed+=1
 check(exposed==0,"no markers rendered for buried mines in any field")
 markers.free()
 var plants=preload("res://trees.gd").new()
 var densities=[0,0,0,0]
 var missing=0
 var draws=0
 var included=0
 for section in map.trees:
  var parent=Node3D.new()
  plants.stand(parent,section)
  for obj in parent.get_children():
   draws+=1
   included+=obj.multimesh.instance_count
  parent.free()
  for item in section:
   var p=item[0]
   if !map.obstructed(p,.05):missing+=1
   if item[4]:
    for k in map.FORESTS.size():
     if map.BASE-p.z>=map.FORESTS[k][0] and map.BASE-p.z<=map.FORESTS[k][1]:densities[k]+=1
 print("Dense trees ",densities,"   tiled batches ",draws)
 var total=densities.reduce(func(a,b):return a+b)
 check(missing==0 and densities.min()>800,"four dense stands with solid trunks")
 check(included==total*4 and draws<total*.35,"near and distant trunks and canopy use tiled instances")
 var border=Vector3(-32.,0,96.)
 map.solid(border,Vector3.ONE)
 var boxes=map.boxes(border-Vector3.ONE,border+Vector3.ONE)
 check(boxes.count(AABB(border-Vector3(1,0,1),Vector3(2,1,2)))==1,"grid crossing returns one box per obstacle")
 print("TOTAL ERRORS ",errors)
 quit(errors)
