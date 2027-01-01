extends RefCounted
# Local static geometry is baked from the render nodes before instancing.
# Tree trunks and farm volumes come from the authoritative landscape.
var scenery={}
var cables={}
var roads
const SIZE=10.
func cell(p):return Vector2i(floori(p.x/SIZE),floori(p.z/SIZE))
func insert(grid,lo,hi,item):
 var a=cell(lo)
 var b=cell(hi)
 for z in range(a.y,b.y+1):
  for x in range(a.x,b.x+1):
   var key=Vector2i(x,z)
   if !grid.has(key):grid[key]=[]
   grid[key].append(item)
func _init(valley,solids):
 roads=valley
 # The dense inner crown catches aircraft and shots. Outer leaves flex.
 for section in roads.trees:
  for tree in section:
   var h=tree[1]
   var extent=h*(.104 if tree[2] else .148)
   var lo=tree[0]+Vector3(-extent,.32*h,-extent)
   var hi=tree[0]+Vector3(extent,.71*h,extent)
   insert(scenery,lo,hi,AABB(lo,hi-lo))
   extent*=.54
   lo=tree[0]+Vector3(-extent,.71*h,-extent)
   hi=tree[0]+Vector3(extent,.91*h,extent)
   insert(scenery,lo,hi,AABB(lo,hi-lo))
 var data=load("res://map_volumes.res")
 for b in data.blocks:
  if b.get_center().z>=35.:insert(scenery,b.position,b.end,b)
 for b in solids:insert(scenery,b.position,b.end,b)
 for i in range(0,data.wires.size(),2):
  var a=data.wires[i]
  var b=data.wires[i+1]
  if minf(a.z,b.z)<35.:continue
  insert(cables,a.min(b),a.max(b),[a,b])
func nearby(grid,lo,hi):
 var a=cell(lo)
 var b=cell(hi)
 if a==b:return grid.get(a,[])
 var result=[]
 for z in range(a.y,b.y+1):
  for x in range(a.x,b.x+1):
   result.append_array(grid.get(Vector2i(x,z),[]))
 return result
func volume(pos,r,h):
 var v=AABB(pos-Vector3(r,0,r),Vector3(2*r,h,2*r))
 for b in nearby(scenery,v.position,v.end):
  if v.intersects(b):return true
 return roads.obstructed(pos,r)
# Highest top face beneath the same horizontal footprint used by walker().
# A descending player stops here before their body enters the obstacle.
func town_support(at:Vector3,r:float,base:float,tolerance:float)->float:
 var lo=at-Vector3(r,0,r)
 var hi=lo+Vector3(2.*r,0,2.*r)
 var result=base
 for b in nearby(scenery,lo,hi):
  if b.end.y<=result or b.end.y>at.y+tolerance:continue
  if lo.x<b.end.x and hi.x>b.position.x and lo.z<b.end.z and hi.z>b.position.z:
   result=b.end.y
 return result
# For long diagonal sight lines the old rectangle query returned entire
# blocks of buildings. Reject cells wholly outside the swept line before
# fetching their contents. Exact intersection and nearest-hit tests stay below.
func line_cells(grid:Dictionary,a:Vector3,b:Vector3,lo:Vector3,hi:Vector3,padding:float):
 var first=cell(lo)
 var last=cell(hi)
 if first==last:return grid.get(first,[])
 if last.x-first.x<=1 or last.y-first.y<=1:return nearby(grid,lo,hi)
 var dx=b.x-a.x
 var dz=b.z-a.z
 var bound=(absf(dx)+absf(dz))*(SIZE*.5+padding+.002)
 var result=[]
 for z in range(first.y,last.y+1):
  var row=dx*((z+.5)*SIZE-a.z)
  for x in range(first.x,last.x+1):
   if absf(row-dz*((x+.5)*SIZE-a.x))>bound:continue
   var bucket=grid.get(Vector2i(x,z))
   if bucket!=null:result.append_array(bucket)
 return result

func trace(a,b,r=0.):
 var d=a.distance_to(b)
 var margin=Vector3.ONE*r
 var lo=a.min(b)-margin
 var hi=a.max(b)+margin
 for group in [line_cells(scenery,a,b,lo,hi,r),roads.boxes(lo,hi)]:
  for box in group:
   if box.position.y>hi.y or box.end.y<lo.y:continue
   var hull=box.grow(r) if r>0. else box
   var hit=hull.intersects_segment(a,b)
   if hit!=null:d=minf(d,a.distance_to(hit))
 if hi.y>2.6:
  for wire in line_cells(cables,a,b,lo,hi,r+.017):
   var pair=Geometry3D.get_closest_points_between_segments(a,b,wire[0],wire[1])
   if pair[0].distance_to(pair[1])<r+.017:d=minf(d,maxf(0.,a.distance_to(pair[0])-.001))
 return d

# Separating axes of a turning truck and either an AABB or another truck.
func overlap(a,yaw,center,angle,w,l):
 var delta=center-a
 var right=Vector3.RIGHT.rotated(Vector3.UP,yaw)
 var fwd=Vector3.FORWARD.rotated(Vector3.UP,yaw)
 var across=Vector3.RIGHT.rotated(Vector3.UP,angle)
 var along=Vector3.FORWARD.rotated(Vector3.UP,angle)
 for axis in [right,fwd,across,along]:
  if absf(delta.dot(axis))>=1.06*absf(axis.dot(right))+2.27*absf(axis.dot(fwd))+w*absf(axis.dot(across))+l*absf(axis.dot(along)):return false
 return true
func truck(v,pos,cars,people):
 var low=pos-Vector3(2.55,0,2.55)
 var high=pos+Vector3(2.55,2.27,2.55)
 for group in [nearby(scenery,low,high),roads.boxes(low,high)]:
  for b in group:
   if b.position.y>high.y or b.end.y<.08 or b.end.x<low.x or b.position.x>high.x or b.end.z<low.z or b.position.z>high.z:continue
   if overlap(pos,v.yaw,b.get_center(),0.,b.size.x*.5,b.size.z*.5):return true
 for other in cars:
  if is_same(v,other) or other.pos.distance_squared_to(pos)>26:continue
  if overlap(pos,v.yaw,other.pos,other.yaw,1.06,2.27) and pos.distance_squared_to(other.pos)<v.pos.distance_squared_to(other.pos):return true
 for p in people:
  if p.pig or !p.alive or p.car>=0 or p.pos.distance_squared_to(pos)>10:continue
  if overlap(pos,v.yaw,p.pos,0.,.3,.3) and p.pos.distance_squared_to(pos)<p.pos.distance_squared_to(v.pos):return true
 return false
func walker(p,pos,cars,people,stage):
 if stage!=1 or p.pig:
  if volume(pos+Vector3.UP*.015,.31,1.105 if p.crouch else 1.755):return true
 if stage==0 and !p.pig:
  for car in cars:
   if car.pos.distance_squared_to(pos)>10.:continue
   var d=(pos-car.pos).rotated(Vector3.UP,-car.yaw)
   if absf(d.x)<1.37 and absf(d.z)<2.58 and pos.distance_squared_to(car.pos)<p.pos.distance_squared_to(car.pos):return true
 for other in people:
  if other.id==p.id or !other.alive or other.car>=0 or (other.pig!=p.pig and stage!=2):continue
  var delta=pos-other.pos
  if absf(delta.y)>1.38:continue
  delta.y=0
  var width=.61 if p.copy<0 and other.copy<0 else .78
  if delta.length_squared()<width*width and delta.dot(pos-p.pos)<0:return true
 return false


func vehicle_line(a,b,cars,skip):
 var d=a.distance_to(b)
 for i in 2:
  if i==skip:continue
  var v=cars[i]
  if a.distance_to(v.pos)>d+3.:continue
  var inv=Basis(Vector3.UP,-v.yaw)
  var p=inv*(a-v.pos)
  var q=inv*(b-v.pos)
  for shape in [AABB(Vector3(-1.06,0,-2.27),Vector3(2.12,2.07,4.54)),AABB(Vector3(-.48,2.05,-.65),Vector3(.96,.89,1.36))]:
   var hit=shape.intersects_segment(p,q)
   if hit!=null:d=minf(d,p.distance_to(hit))
 return d
