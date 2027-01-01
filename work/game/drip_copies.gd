extends RefCounted
# A stable integer is sent to peers. Each peer rebuilds this catalogue from
# its own identical town. Only the viewed object's geometry needs a copy.
const BASE=preload("res://drip_data.gd").TYPES
var names=BASE.duplicate()
var entries={}
var grid={}
var active=-1
var flag_index={}
const REACH=5.5
const CELL=8.
func begin(label):
 var previous=active
 active=names.size()
 names.append(label)
 entries[active]={"parts":[],"bounds":AABB(),"tree":null}
 return previous
func finish(previous=-1):active=previous
func bucket(p):
 return Vector2i(floori(p.x/CELL),floori(p.z/CELL))
func register(bounds,id):
 var lo=bucket(bounds.position)
 var hi=bucket(bounds.end)
 var record=[bounds,id]
 for z in range(lo.y,hi.y+1):
  for x in range(lo.x,hi.x+1):
   var k=Vector2i(x,z)
   if !grid.has(k):grid[k]=[]
   grid[k].append(record)
func tree(item):
 var prev=begin("Tree")
 entries[active].tree=item
 var h=item[1]
 var w=h*.045
 var trunk=AABB(item[0]-Vector3(w,0,w),Vector3(2*w,h*.82,2*w))
 entries[active].bounds=trunk
 register(trunk,active)
 register(AABB(item[0]+Vector3(-h*.14,h*.36,-h*.14),Vector3(h*.28,h*.56,h*.28)),active)
 finish(prev)
func item(p,size,mat,angles,shape):
 if active==-2 or mat.begins_with("river:"):return
 var individual=active==-1
 if individual:
  var text="Street detail"
  if shape=="rushes":text="Grass tuft"
  elif mat.begins_with("glow:"):text="Light"
  elif shape=="tube":text="Pipe"
  elif size.y<.2 and maxf(size.x,size.z)>3.:text="Paving"
  elif mat.begins_with("wood:"):text="Timber"
  elif mat.begins_with("metal:"):text="Metalwork"
  elif mat.begins_with("cement:") or mat.begins_with("wall:"):text="Masonry"
  begin(text)
 var entry=entries[active]
 var extent=size.abs()
 if shape=="rushes":extent=Vector3.ONE*size.y
 var bounds=Transform3D(Basis.from_euler(angles),p)*AABB(-extent*.5,extent)
 if shape=="rushes":bounds.position.y+=size.y*.5
 var kind=mat.get_slice(":",0)
 if kind in ["wet","asphalt"]:mat="street:7c7975"
 entry.bounds=bounds if entry.parts.is_empty() else entry.bounds.merge(bounds)
 entry.parts.append([p,size,mat,angles,shape])
 register(bounds,active)
 if individual:finish()
func flag(p,i):
 var prev=begin("Flagpole "+"ABCDE"[i])
 item(p+Vector3.UP*2.5,Vector3(.19,5.,.19),"metal:9a9b97",Vector3.ZERO,"tube")
 item(p+Vector3.UP*.27,Vector3(.88,.54,.88),"metal:554b40",Vector3.ZERO,"tube")
 item(p+Vector3(.94,4.24,0),Vector3(1.88,1.15,.06),"f1af43",Vector3.ZERO,"b")
 flag_index[active]=[i,p]
 finish(prev)
func pick(a,dir,contact,progress,capture_time):
 var b=a+dir*REACH
 var limit=contact.trace(a,b)+.08
 var best=-1
 var depth=REACH
 var lo=bucket(a.min(b))
 var hi=bucket(a.max(b))
 for z in range(lo.y,hi.y+1):
  for x in range(lo.x,hi.x+1):
   for part in grid.get(Vector2i(x,z),[]):
    var bounds=part[0]
    if flag_index.has(part[1]) and bounds.size.x>1.:
     var slot=flag_index[part[1]][0]
     if progress[slot]<=0.:continue
     bounds.position.y=.54+3.29*progress[slot]/capture_time
    var hit=bounds.intersects_segment(a,b)
    if hit==null:continue
    var d=a.distance_to(hit)
    if d>.03 and d<depth and d<=limit:
     best=part[1]
     depth=d
 return best
func ratio(id):
 var b=entries[id].bounds.size
 var span=maxf(.01,maxf(b.x,maxf(b.y,b.z)))
 return clampf(1.,.74/span,1.60/span)
func hitbox(id):
 if id<BASE.size():return Vector3(.96,1.16,.96)
 var size=entries[id].bounds.size*ratio(id)
 if entries[id].tree!=null:return Vector3(.85,1.65,.85)
 return size.max(Vector3(.74,.76,.74))
func model(id):
 var entry=entries[id]
 var origin=entry.bounds.get_center()
 origin.y=entry.bounds.position.y
 var scale=ratio(id)
 var parts=[]
 for piece in entry.parts:
  var size=piece[1]*scale
  if entry.parts.size()==1:size=size.max(Vector3.ONE*.09)
  var point=(piece[0]-origin)*scale
  if entry.parts.size()==1 and piece[4]!="rushes":point.y=maxf(size.y*.5,point.y)
  parts.append([point,size,piece[2],piece[3],piece[4]])
 return parts
