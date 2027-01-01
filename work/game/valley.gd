extends RefCounted
# Longitudinal station in metres from the gate, transverse position in metres east.
const LENGTH=9480.
const BASE=9522.
const WIDTH=282.
const TRUNK=[[0,0],[86,0],[240,23],[489,66],[716,49],[862,21],[1065,-19],[1292,-12],[1535,-68],[1784,-95],[2018,-62],[2267,8],[2595,45],[2803,16],[3031,34],[3340,94],[3684,73],[3927,7],[4185,-23],[4436,-88],[4674,-81],[4945,-31],[5132,-11],[5420,-45],[5615,-26],[5960,45],[6230,66],[6560,27],[6794,46],[7086,84],[7270,58],[7608,-26],[7860,-64],[8175,-23],[8487,-37],[8702,-8],[8920,27],[9205,2],[9310,0],[9480,0]]
# Side roads follow separate alignments. Zero width means the track rejoins the trunk.
const WEST=[[0,0],[84,0],[235,78],[431,156],[637,186],[866,156],[1012,118],[1224,49],[1336,0],[1726,0],[1926,56],[2106,112],[2445,207],[2695,182],[3022,137],[3305,53],[3401,0],[3912,0],[4080,61],[4426,113],[4652,82],[5020,126],[5407,92],[5583,0],[5801,0],[6047,76],[6277,122],[6536,106],[6805,167],[7174,188],[7380,117],[7542,0],[8034,0],[8362,113],[8567,153],[8935,195],[9126,64],[9228,0],[9480,0]]
const EAST=[[0,0],[406,0],[584,62],[831,142],[1092,195],[1436,179],[1668,206],[1930,181],[2203,88],[2412,0],[2781,0],[3010,83],[3203,112],[3560,91],[3794,156],[4105,117],[4382,0],[4634,0],[4846,95],[5110,167],[5410,215],[5811,118],[6138,54],[6267,0],[6680,0],[6884,104],[7042,81],[7474,154],[7897,208],[8351,116],[8586,61],[8723,0],[9480,0]]
# Junctions, with distances along the highway and the lane they open onto.
const FORKS=[[84,-1,"Sawyer"],[406,1,"Stonebridge"],[1726,-1,"Quarry"],[2781,1,"Relay Hill"],[3912,-1,"West Farm"],[4634,1,"Ironworks"],[5801,-1,"Marsh Road"],[6680,1,"Pine Ridge"],[8034,-1,"Old Mill"]]
const GROVES=[[265,650,-1],[770,1150,1],[1320,1760,-1],[2120,2530,-1],[2910,3150,1],[3440,3980,-1],[4400,4740,1],[5300,5700,-1],[5830,6360,1],[6540,7160,-1],[6840,7470,1],[7780,8050,-1],[8390,8640,1],[8810,9230,-1]]
const DANGER=[[398,-1],[724,1],[1132,1],[2080,-1],[2470,-1],[3145,1],[3830,1],[4280,-1],[4850,1],[5170,1],[6060,-1],[6630,-1],[7370,1],[7950,1],[8450,-1],[8984,-1]]
const CROSSINGS=[[536,661,-1],[1431,1350,1],[2636,2760,-1],[3731,3802,1],[4936,4820,-1],[5460,5564,1],[6890,7015,-1],[7655,7550,1],[8660,8794,-1]]
var axes=PackedVector3Array()
var connections=PackedVector2Array()
var trees=[]
var fields=[]
var mines=[]
var structures=[]
var obstacles={}
var mine_bins={}
var forest_rng=RandomNumberGenerator.new()
# Each forest spans a section of an existing grove shown on the map.
# Start station, end station, bank, depth from road, conifer fraction.
const FORESTS=[[280,589,-1,143,.89],[2130,2420,-1,139,.26],[5310,5592,1,146,.61],[6880,7180,1,157,.93]]
const CELL=32.
var hidden_count=0

func curve(points,d):
 var k=0
 while k<points.size()-2 and d>points[k+1][0]:k+=1
 var a=points[k]
 var b=points[k+1]
 var prev=points[maxi(0,k-1)]
 var after=points[mini(k+2,points.size()-1)]
 var h=float(b[0]-a[0])
 var t=clampf((d-a[0])/h,0,1)
 var left=0. if a[1]==prev[1] or a[1]==b[1] else (b[1]-prev[1])*h/(b[0]-prev[0])
 var right=0. if b[1]==after[1] or a[1]==b[1] else (after[1]-a[1])*h/(after[0]-a[0])
 return lerpf(a[1],b[1],t*t*(3.-2.*t))+t*(1.-t)*((1.-t)*left-t*right)
func _init():
 forest_rng.seed=4477
 for i in 9481:
  var x=curve(TRUNK,i)
  axes.append(Vector3(x-maxf(0.,curve(WEST,i)),x,x+maxf(0.,curve(EAST,i))))
  connections.append(Vector2(0,0))
 for link in CROSSINGS:
  var a=link[0]
  var b=link[1]
  var x0=axes[a].y
  var x1=axes[b][1+link[2]]
  var width=3.3*sqrt(1.+pow((x1-x0)/(b-a),2))
  for i in range(mini(a,b),maxi(a,b)+1):
   connections[i]=Vector2(lerpf(x0,x1,float(i-a)/(b-a)),width)
 for j in 24:trees.append([])
 for spec in DANGER:
  var z=BASE-spec[0]
  var r=centers(z)
  var pos=Vector3((r.y+r[1+spec[1]])*.5,0,z)
  fields.append(pos)
  for row in 7:
   for col in 4:
    var m=pos+Vector3((col-1.5)*9.+rnd(-2,2),0,(row-3)*10.+rnd(-2.,2.))
    if clearance(m)<9:continue
    add_mine(m)
 hidden_count=mines.size()
 layout()
 woodland()
 scatter()
func centers(z):
 var d=clampf(BASE-z,0.,9479.9999)
 var index=int(d)
 return axes[index].lerp(axes[index+1],d-index)
func connector(z):
 var d=clampf(BASE-z,0.,9479.9999)
 var index=int(d)
 return connections[index].lerp(connections[index+1],d-index)
func bound(z):
 return lerpf(17.,WIDTH,smoothstep(142.,287.,z))
func clearance(pos):
 var a=centers(pos.z)
 var link=connector(pos.z)
 var r=absf(pos.x-a.y)-5.
 r=minf(r,minf(absf(pos.x-a.x),absf(pos.x-a.z))-3.65)
 if link.y>0.:r=minf(r,absf(pos.x-link.x)-link.y)
 return r
func side_paved(z):
 var d=BASE-z
 return (d>=1726 and d<=3401) or (d>=5801 and d<=7542)
func east_paved(z):
 var d=BASE-z
 return (d>=406 and d<=2412) or (d>=4634 and d<=6267)
func surface(pos):
 var a=centers(pos.z)
 var x=pos.x
 if pos.z>BASE-31. and absf(x)<41.:return 2
 if absf(x-a.y)<=4.85:return 2
 if absf(x-a.x)<=3.62:return 2 if side_paved(pos.z) else 1
 if absf(x-a.z)<=3.62:return 2 if east_paved(pos.z) else 1
 var link=connector(pos.z)
 if link.y>.1 and absf(x-link.x)<link.y:return 1
 return 1 if clearance(pos)<1.36 else 0
func water(x,z,field=false):
 # The exact same continuous field is evaluated by the wet ground shader.
 var a=x+1.41*sin(.39*z+.27*x)+.33*cos(1.57*z+.83*x)
 var b=z+1.08*sin(.61*x-.31*z)+.27*cos(1.46*x-.95*z)
 var level=.84*sin(.69*a+.36*b)+.63*sin(1.06*a-.57*b)+.46*cos(.51*a+.83*b)+.24*sin(2.3*a+1.17*b)
 level+=.42*cos(x*.124+z*.182)+.22*sin(.082*z-.053*x)
 return smoothstep(1.02,1.92,level-(.79 if field else 0.))
func sample(pos:Vector3)->Vector2:
 var kind=surface(pos)
 return Vector2(kind,water(pos.x,pos.z,kind==0))
func rnd(lo,hi):return forest_rng.randf_range(lo,hi)
func cell(point:Vector3)->Vector2i:
 return Vector2i(floori(point.x/CELL),floori(point.z/CELL))
func solid(p,half):
 var box=AABB(p-Vector3(half.x,0,half.z),Vector3(2*half.x,half.y,2*half.z))
 var lo=cell(box.position)
 var hi=cell(box.end)
 for z in range(lo.y,hi.y+1):
  for x in range(lo.x,hi.x+1):
   var key=Vector2i(x,z)
   if !obstacles.has(key):obstacles[key]=[]
   obstacles[key].append(box)
func boxes(lo:Vector3,hi:Vector3)->Array:
 var a=cell(lo)
 var b=cell(hi)
 if a==b:return obstacles.get(a,[])
 var found={}
 for z in range(a.y,b.y+1):
  for x in range(a.x,b.x+1):
   for box in obstacles.get(Vector2i(x,z),[]):found[box]=true
 return found.keys()
func obstructed(pos,radius):
 if pos.z<138:return false
 var extent=Vector3(radius,0,radius)
 for b in boxes(pos-extent,pos+extent):
  if pos.y<b.end.y and pos.x>b.position.x-radius and pos.x<b.end.x+radius and pos.z>b.position.z-radius and pos.z<b.end.z+radius:return true
 return false
func add_mine(pos):
 var key=cell(pos)
 if !mine_bins.has(key):mine_bins[key]=[]
 mine_bins[key].append(mines.size())
 mines.append(pos)
func mine_at(pos,radius,spent={}):
 var extent=Vector3(radius,0,radius)
 var lo=cell(pos-extent)
 var hi=cell(pos+extent)
 for z in range(lo.y,hi.y+1):
  for x in range(lo.x,hi.x+1):
   for index in mine_bins.get(Vector2i(x,z),[]):
    if !spent.has(index) and pos.distance_squared_to(mines[index])<radius*radius:return index
 return -1
func in_field(pos,pad=0.):
 for f in fields:
  if absf(pos.z-f.z)<=35.+pad and absf(pos.x-f.x)<=19.+pad:return true
 return false
func scatter():
 # Place visible mines last, keeping IDs stable for the hidden fields. One
 # independent seed keeps unrelated visual effects out of the game state.
 var rng=RandomNumberGenerator.new()
 rng.seed=81647
 for i in 17700:
  var z=rng.randf_range(138.,BASE-53.)
  var span=minf(bound(z)-3.,274.)
  var pos=Vector3(rng.randf_range(-span,span),0,z)
  if clearance(pos)<8. or in_field(pos,3.):continue
  if obstructed(pos,2.2) or mine_at(pos,4.7)>=0:continue
  add_mine(pos)
func plant(x,d,height,evergreen,dense=false):
 if d< -49. or d>LENGTH-208 or absf(x)>WIDTH+25:return
 var pos=Vector3(x,0,BASE-d)
 if clearance(pos)<4.8:return
 for f in fields:
  if absf(pos.z-f.z)<43 and absf(pos.x-f.x)<25:return
 if obstructed(pos,.61 if height<4. else 1.24):return
 trees[int(d/395.)].append([pos,height,evergreen,forest_rng.randi(),dense])
 solid(pos,Vector3(.033*height,height*.71,.033*height))
func building(p,half,type):
 structures.append([p,half,type])
 solid(p,half)
func layout():
 for sign_x in [-1,1]:
  for i in 4:solid(Vector3(sign_x*11.,0,BASE+2.-i*7.),Vector3(.51,1.,1.98))
  solid(Vector3(sign_x*13.6,0,BASE+26.5),Vector3(1.7,2.46,5.4))
  solid(Vector3(sign_x*8.1,0,BASE-28),Vector3(.1,11.,.1))
  building(Vector3(sign_x*26,0,BASE+9),Vector3(8,6.3,15),"garage")
  building(Vector3(sign_x*18,0,BASE-21),Vector3(3,8.4,3),"tower")
  building(Vector3(sign_x*16,0,BASE+38),Vector3(11,5.,6),"depot")
  building(Vector3(sign_x*40,0,BASE+7),Vector3(.38,3.3,39),"wall")
  building(Vector3(sign_x*25,0,BASE-32),Vector3(15,2.6,.34),"wall")
 building(Vector3(0,0,BASE+46),Vector3(40,3.3,.4),"wall")
 # Farm buildings stand on the ends of the cross lanes.
 for spec in CROSSINGS:
  var d=spec[1]
  var a=axes[d]
  var p=Vector3(a[1+spec[2]]+spec[2]*23,0,BASE-d)
  if clearance(p)>16 and clearance(p+Vector3(0,0,21))>13:
   building(p,Vector3(8.1,5.8,10.2),"barn")
   for x in [-5,4]:solid(p+Vector3(x,0,21.),Vector3(3.5,10.,3.5))
 # Verge furniture and poles use the same stationing as their visible meshes.
 for n in 23:
  var side=-1 if n<9 or n>16 else 1
  if n in [4,5,6,13,14,17,18]:continue
  for i in range(0,48,6):
   var z=BASE-n*395.-i*8.22
   var p=Vector3(centers(z).y+side*6.12,0,z)
   var pole=p+Vector3(4*side,0,0)
   if z<=BASE-42 and clearance(p)>.94 and clearance(pole)>2.:solid(pole,Vector3(.12,8.7,.12))
 for patch in GROVES:
  for i in int((patch[1]-patch[0])*.92):
   var d=rnd(patch[0],patch[1])
   var x=axes[int(d)].y+patch[2]*rnd(14.,188.)
   plant(x,d,rnd(5.8,21.),forest_rng.randf()<.69)
 # Irregular hedgerows along field boundaries, broken at roads and farm entrances.
 for i in 105:
  var d=rnd(117,9150)
  var tilt=rnd(-.36,.32)
  var side=1 if i%2 else -1
  var start=axes[int(d)].y+side*rnd(8.,63.)
  for j in forest_rng.randi_range(12,34):
   var step=j*6.4
   if forest_rng.randf()<.16:continue
   plant(start+side*step+rnd(-2,2),d+tilt*step+rnd(-1.2,1.2),rnd(4.,14.),false)
 for i in 103:
  var d=rnd(70,9100)
  var side=1 if i%2 else -1
  var offset=rnd(12.,21.)
  for j in forest_rng.randi_range(4,13):
   var dist=d+j*rnd(7.1,8.4)
   plant(axes[int(dist)].y+side*offset+rnd(-1.7,1.7),dist,rnd(6.,17.),i%3==0)

func woodland():
 # Include roadside saplings and trees around the motor pool in collisions.
 for group in trees:
  for item in group.duplicate():
   if !item[2] and item[3]%2==0:
    var pos=item[0]+Vector3(1.43,0,-1.34)
    plant(pos.x,BASE-pos.z,rnd(1.84,3.83),false)
 for i in 75:
  plant((1 if i%2 else -1)*rnd(48,76),rnd(-48,74),rnd(8,24),i%3==0)
 # Ragged edges, occasional clearings and a mix of tall trees and saplings.
 for spec in FORESTS:
  var start=spec[0]
  var length=spec[1]-start
  for i in int(length*spec[3]*.062):
   var d=rnd(start,spec[1])
   var offset=rnd(10.,spec[3])
   var edge=sin(PI*(d-start)/length)
   if offset>spec[3]*(.42+.53*sqrt(edge))+9.*sin(d*.079):continue
   var x=centers(BASE-d).y+offset*spec[2]
   var density=sin(x*.089+d*.048)+cos(d*.123-x*.04)
   if density< -1.76:continue
   var height=rnd(4.,9.) if forest_rng.randf()<.18 else rnd(11.8,23.)+density
   plant(x,d,height,forest_rng.randf()<spec[4],true)

