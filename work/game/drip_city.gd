extends RefCounted
const Data=preload("res://drip_data.gd")
const names=Data.NAMES
const streets=Data.STREETS
const exits=[Vector3(-240,0,22),Vector3(-80,0,22),Vector3(240,0,22)]
const rows=[-415.,-345.,-275.,-145.,-75.,-5.]
const avenues=[-240.,-80.,80.,240.]
const cols=[20.,55.,105.,140.]
var copies=preload("res://drip_copies.gd").new()
var sites=[]
var solids=[]
var props=[]
const PROP_RADIUS=4.3
var loose_props={}
const COURT_SIZE=[
 Vector3(1.84,1.22,.68),Vector3(.86,.91,1.84),Vector3(1.95,1.54,1.19),
 Vector3(2.04,.99,.76),Vector3(1.05,2.04,.91),Vector3(2.24,1.92,.94),
 Vector3(2.35,2.51,1.48),Vector3(1.47,1.05,.78),Vector3(1.16,2.62,1.16),Vector3(1.61,1.48,.94)]
const COURT_NAMES=["Delivery bicycle","Gardener's barrow","Municipal skip","Cast iron bench","Pear soda machine","Log shelter","Fruit stand","Flower trough","Telephone kiosk","Village pump"]
var courtyards=[]
var signs=[]
var trees=[]
var batches={}
var ramps={}
var routes=[]
var decor=preload("res://drip_decor.gd").new()
func ward(p):
 return clampi(floori((p.x+320.)/160.),0,3)+(4 if p.z>=-210 else 0)
func row(p):
 return clampi(roundi((p.z+(145 if p.z>=-210 else 415))/70.),0,2)
func street(p):return streets[ward(p)][row(p)]
func spawn(i):return Vector3(avenues[i%4],0,rows[1 if i<4 else 4]+22.)
func site(p):
 var n=ward(p)
 var x=p.x-avenues[n%4]
 return sites[n*12+row(p)*4+(0 if x< -42.5 else (1 if x<0 else (2 if x<42.5 else 3)))]
func inside(p):
 var b=site(p)
 return absf(p.x-b.pos.x)<b.hw and absf(p.z-b.pos.z)<b.hd
func floor_y(p):
 var b=site(p)
 var v=p-b.pos
 if absf(v.x+b.hw-1.6)<1.12 and absf(v.z)<=3.3:
  return clampf((v.z-3.)*3.2/6.,-3.2,0.)
 return -3.2 if p.y< -1.6 else 0.
func crossing(p):
 return absf(p.z+210.)<14. and absf(p.x-avenues[ward(p)%4])>5.65
func box(center,size,material,solid=true,rotation=Vector3.ZERO):
 if solid:solids.append(AABB(center-size*.5,size))
 draw(center,size,material,rotation)
func draw(center,size,material,rotation=Vector3.ZERO,shape="b"):
 copies.item(center,size,material,rotation,shape)
 var i=material.find(":")
 var kind=material.left(i) if i>=0 else "flat"
 var col=material.substr(i+1)
 var near=size.length_squared()<2. or (center.y< -1. and size.length_squared()<1024.)
 var tile=80. if near else 160.
 var key=kind+"|"+shape+"|"+str(Vector2i(floori(center.x/tile),floori(center.z/tile)))+("|n" if near else "|f")
 if !batches.has(key):batches[key]=[kind,shape,near,[],[]]
 var batch=batches[key]
 batch[3].append(Transform3D(Basis.from_euler(rotation)*Basis.from_scale(size),center))
 batch[4].append(Color.from_string(col,Color.WHITE))
func label(text,world_position,yaw_radians,pixel_size=.007):
 signs.append([text,world_position,yaw_radians,pixel_size])
func tree(pos):
 var i=trees.size()
 var h=8.+float((i*13)%11)
 trees.append([pos,h,i%4==1,i*173,true])
 copies.tree(trees[-1])
 var r=h*.027
 solids.append(AABB(pos-Vector3(r,0,r),Vector3(r*2,h*.78,r*2)))
func rush(pos,size):
 draw(pos,Vector3.ONE*size,"6d7551",Vector3(0,pos.x,0),"rushes")
func water(center,size):
 box(center,size,"river:ffffff",false)
func ground(x1,z1,x2,z2,mat):
 if x2<=x1 or z2<=z1:return
 box(Vector3((x1+x2)*.5,-.13,(z1+z2)*.5),Vector3(x2-x1,.26,z2-z1),mat)
func _init():
 var arch=preload("res://drip_build.gd").new()
 for n in 8:
  var street_mat=["dirt:bbbc99","wet:ffffff","wet:ffffff","asphalt:ffffff","dirt:b9b29c","wet:ffffff","wet:ffffff","asphalt:ffffff"][n]
  for j in 12:
   var k=floori(j/4.)
   var cx=avenues[n%4]-80.
   var z=rows[k+(3 if n>=4 else 0)]
   var pos=Vector3(cx+cols[j%4],0,z)
   var hero=j==0 or j==6
   var hw=12. if hero else 8.+float((j*3+n)%4)
   var hd=12. if hero else 8.+float((j+n*3)%4)
   var b={"ward":n,"index":j,"title":Data.TITLES[n][j],"pos":pos,"hw":hw,"hd":hd,"hero":hero,"link":j in Data.LINKS[n]}
   sites.append(b)
   var left=cx+[0.,37.5,80.,122.5][j%4]
   var right=cx+[37.5,80.,122.5,160.][j%4]
   var north=-196. if n>=4 and k==0 else z-35.
   var south=-224. if n<4 and k==2 else z+35.
   ground(left,north,right,z-hd,street_mat)
   ground(left,z+hd,right,south,street_mat)
   ground(left,z-hd,pos.x-hw,z+hd,street_mat)
   ground(pos.x+hw,z-hd,right,z+hd,street_mat)
   copies.begin(b.title)
   arch.build(self,b)
   copies.finish()
   decor.furnish(self,b)
   # Copies use the very same model as the prop in the world.
   add_prop(pos+Vector3(3.2,0,hd+(1.69 if n==2 and j==0 else 1.14)),n*6+j%6)
   add_prop(pos+Vector3(-3.1,0,-4.4),n*6+(j+2)%6)
   add_prop(pos+Vector3(4.5,-3.2,-4.2),n*6+(j+4)%6)
  connect_pair(sites[12*n+Data.LINKS[n][0]],sites[12*n+Data.LINKS[n][1]])
 preload("res://drip_land.gd").new().build(self,sites)
 preload("res://courtyards.gd").new().populate(self)
func add_courtyard(kind,pos,yaw):
 var xf=Transform3D(Basis(Vector3.UP,yaw),pos)
 var dims=COURT_SIZE[kind]
 var prev=copies.begin(COURT_NAMES[kind])
 var id=copies.active
 courtyards.append([kind,pos,yaw,id])
 var entry=copies.entries[id]
 entry.yard=[kind,yaw]
 entry.bounds=xf*AABB(Vector3(-.5,0,-.5)*dims,dims)
 # Subdivide the silhouettes so players can get on a seat or shoot below an awning.
 var spans=[]
 match kind:
  0:spans=[[0,.39,0,1.75,.78,.19],[.43,.92,0,.52,.39,.52],[-.26,.83,0,.39,.23,.24]]
  1:spans=[[0,.44,-.13,.76,.87,1.3],[0,.69,.62,.63,.12,.56]]
  3:spans=[[0,.245,0,1.98,.49,.69],[0,.73,.28,1.98,.5,.14]]
  6:
   spans=[[0,.54,0,2.,1.08,1.05],[0,2.27,0,2.32,.46,1.46]]
   for x in [-.92,.92]:spans.append([x,1.57,0,.075,1.16,.075])
  7:spans=[[0,.29,0,1.44,.58,.76],[0,.71,0,1.17,.28,.52]]
  9:spans=[[0,.26,0,1.57,.52,.89],[.5,.95,0,.38,.93,.37]]
  _:spans=[[0,dims.y*.5,0,dims.x,dims.y,dims.z]]
 for span in spans:
  var size=Vector3(span[3],span[4],span[5])
  var bounds=xf*AABB(Vector3(span[0],span[1],span[2])-size*.5,size)
  solids.append(bounds)
  copies.register(bounds,id)
 copies.finish(prev)
func add_prop(pos,kind):
 # A fallback disguise query runs from the HUD on a miss. Keep the original
 # insertion order in each reachable cell so equal distances break ties as before.
 var lo=copies.bucket(pos-Vector3.ONE*PROP_RADIUS)
 var hi=copies.bucket(pos+Vector3.ONE*PROP_RADIUS)
 for z in range(lo.y,hi.y+1):
  for x in range(lo.x,hi.x+1):
   var key=Vector2i(x,z)
   if !loose_props.has(key):loose_props[key]=[]
   loose_props[key].append(props.size())
 props.append([pos,kind])
 solids.append(AABB(pos-Vector3(.43,0,.43),Vector3(.86,1.12,.86)))
 copies.register(AABB(pos-Vector3(.43,0,.43),Vector3(.86,1.12,.86)),kind)
 copies.active=-2
 for part in decor.model(kind):
  draw(pos+part[0],part[1],part[2],part[3],part[4])
 copies.finish()
func connect_pair(a,b):
 # Local vaulted passage under the street. Route through a gap between lots.
 var start=a.pos+Vector3(3.,0,a.hd)
 var end=b.pos+Vector3(3.,0,b.hd)
 var gap=avenues[a.ward%4]-(42.5 if b.index%4==1 and a.index%4==0 else 0.)
 var path=[start,Vector3(start.x,0,a.pos.z+18.)]
 if start.z!=end.z and a.pos.z!=b.pos.z:
  path.append(Vector3(gap,0,a.pos.z+18.))
  path.append(Vector3(gap,0,b.pos.z+18.))
 path.append(Vector3(end.x,0,b.pos.z+18.))
 path.append(end)
 routes.append(path)
 for j in range(path.size()-1):
  var u=path[j]
  var v=path[j+1]
  var f=u.direction_to(v)
  var side=Vector3(f.z,0,-f.x)
  var length=u.distance_to(v)
  var mid=(u+v)*.5
  var size=f.abs()*length+side.abs()*2.8
  box(mid-Vector3.UP*3.325,size+Vector3.UP*.25,"cement:9d9890")
  box(mid-Vector3.UP*.49,size+Vector3.UP*.24,"wall2:786c56")
  var a0=1.3 if j>0 else 0.
  var a1=1.3 if j<path.size()-2 else 0.
  for s in [-1.,1.]:
   box(mid+side*s*1.39+f*(a0-a1)*.5-Vector3.UP*1.86,f.abs()*(length-a0-a1)+side.abs()*.18+Vector3.UP*2.72,"wall:ada298")
  for l in range(0,int(length),6):
   box(u+f*(l+.55)-Vector3.UP*.67,Vector3(.28,.09,.28),"glow:ffc584",false)
  if j==0:continue
  var back=u.direction_to(path[j-1])
  for s in [back,f]:
   box(u-s*1.39-Vector3.UP*1.86,s.abs()*.18+Vector3(s.z,0,s.x).abs()*2.94+Vector3.UP*2.72,"wall:ada298")
  box(u-Vector3.UP*3.325,Vector3(2.8,.25,2.8),"cement:9d9890")
  box(u-Vector3.UP*.49,Vector3(2.8,.24,2.8),"wall2:786c56")


