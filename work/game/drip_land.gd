extends RefCounted

# Shared street furniture and collision are generated from the same coordinates
# as the buildings. Arterials run north/south across the four river crossings.
const DARK="metal:475454"
const COPPER="metal:8e6143"
const WOOD="wood:9f8769"
const SLATE="cement:898984"
const PALE="cement:cac5b4"
const LAMP="glow:ffd591"
const BRICK="wall:b2816a"
const NAVY="metal:365660"
const RIVER=-210.
const CROSS=[-240.,-80.,80.,240.]
const DISTRICT=["ORCHARD RISE","BELL HILL","CIVIC STEPS","EAST WORKS","MILLBANK","WASHHOUSE ROW","MARKET CROSS","LAST STOP"]
const HUE=["536144","55495c","6c5340","723e32","35545c","36554e","83472c","354359"]
var g
var rng=RandomNumberGenerator.new()

func build(geometry,sites):
 g=geometry
 rng.seed=730607
 river()
 for col in 4:
  avenue(CROSS[col],col)
 for w in 8:
  var x=CROSS[w%4]
  for row in 3:
   var z=sites[w*12+row*4].pos.z+22.
   street(x,z,w,row)
   for lot in 4:
    yard(sites[w*12+row*4+lot],lot)
   accents(x,z,w,row)
 outskirts()
 g=null

func block(p,x,y,z,m):
 g.box(p,Vector3(x,y,z),m)
func trim(p,x,y,z,m,a=Vector3.ZERO):
 g.box(p,Vector3(x,y,z),m,false,a)
func beam(a,b,r,m):
 var axis=a.direction_to(b)
 # Long local Z axis, square-section rail or timber.
 trim((a+b)*.5,r,r,a.distance_to(b),m,Vector3(-asin(axis.y),atan2(axis.x,axis.z),0))
func placard(p,content,width,color,yaw=0.,height=.62):
 var prev=g.copies.begin("Road sign")
 var turn=Vector3(0,yaw,0)
 trim(p,width+.08,height+.08,.09,DARK,turn)
 for sign_dir in [-1,1]:
  var n=Vector3.BACK.rotated(Vector3.UP,yaw)*sign_dir
  trim(p+n*.048,width,height,.024,color,turn)
  g.label(content,p+n*.07,yaw+(PI if sign_dir<0 else 0.),minf(.0065,width/(maxi(content.length(),1)*44.)))
 g.copies.finish(prev)
func lamp(p,dir,h):
 var prev=g.copies.begin("Street lamp")
 var arm=Vector3.RIGHT*dir
 var top=p+Vector3.UP*h
 block(p+Vector3.UP*h*.5,.16,h,.16,DARK)
 trim(p+Vector3.UP*.27,.33,.54,.33,SLATE)
 beam(top,top+arm*1.71,.095,DARK)
 beam(top-Vector3.UP*.78,top+arm,.064,DARK)
 trim(top+arm*1.56,.8,.21,.41,DARK)
 trim(top+arm*1.56-Vector3.UP*.13,.63,.1,.32,LAMP)
 g.copies.finish(prev)
func bench(p):
 var prev=g.copies.begin("Bench")
 for dx in [-.83,.83]:
  block(p+Vector3(dx,.23,0),.18,.46,.57,SLATE)
  trim(p+Vector3(dx,.61,-.23),.076,.67,.08,DARK,Vector3(-.14,0,0))
 block(p+Vector3.UP*.46,2.1,.13,.62,WOOD)
 block(p+Vector3(0,.789,-.25),2.1,.25,.08,WOOD)
 g.copies.finish(prev)
func verge(p,n):
 for j in n:
  var angle=rng.randf()*TAU
  var reach=rng.randf_range(.4,1.7)
  g.rush(p+Vector3(cos(angle)*reach,.011,sin(angle)*reach),rng.randf_range(.18,.64))

func river():
 g.water(Vector3(0,-.82,RIVER),Vector3(640,.09,28.))
 for side in [-1.,1.]:
  g.water(Vector3(680.*side,-.82,RIVER),Vector3(720,.09,124.))
 for side in [-1,1]:
  var bank=RIVER+14.*side
  trim(Vector3(0,-1.02,bank+side*.4),640,2.08,.81,SLATE)
  trim(Vector3(0,.006,bank+side*2.55),640,.012,3.48,"street:acada5")
  # Cut all four passages into the parapet. Avoid even small snags on the
  # corner where the bridge rail and quay meet.
  var start=-320.
  for end in [-246.,-86.,74.,234.,320.]:
   var middle=Vector3((start+end)*.5,0,bank+side*.4)
   block(middle+Vector3.UP*.46,end-start,.92,.7,SLATE)
   trim(middle+Vector3.UP*.94,end-start,.09,.84,PALE)
   for k in range(int(start)+3,int(end)-1,9):
    var base=Vector3(k,0,bank+side*.4)
    trim(base+Vector3.UP*.55,.92,1.1,.95,SLATE)
    trim(base+Vector3.UP*1.13,1.04,.12,1.06,PALE)
    trim(base+Vector3(0,-.12,-side*.63),.51,1.27,.33,WOOD)
    if k%4==0:verge(base+Vector3.BACK*side*.75,8)
   start=end+12.
 for i in 4:bridge(i)
func bridge(i):
 var c=Vector3(CROSS[i],0,RIVER)
 block(c-Vector3.UP*.17,12,.34,28,DARK)
 trim(c+Vector3.UP*.007,12,.014,28,["wood:b7a18b","wood:9b8b72","wet:ffffff","asphalt:ffffff"][i])
 for side in [-1,1]:
  var edge=c+Vector3.RIGHT*side*5.91
  block(edge+Vector3.UP*.5,.18,1,28,PALE if i==2 else DARK)
  trim(edge+Vector3.UP*1.04,.29,.1,28,WOOD if i<2 else DARK)
  for a in [-1,1]:
   var p=edge+Vector3.BACK*12*a
   trim(p+Vector3.UP*.88,.5,1.76,.49,SLATE)
   trim(p+Vector3.UP*1.89,.29,.39,.29,LAMP)
   trim(p+Vector3.UP*2.10,.44,.08,.44,DARK)
  if i==0:
   for dz in range(-14,15,4):
    var post=edge+Vector3.BACK*dz
    block(post+Vector3.UP*2.45,.21,4.9,.19,WOOD)
    beam(post+Vector3.UP*4.,post+Vector3(-side,4.88,0),.18,WOOD)
    beam(post+Vector3.UP*4.86,post+Vector3(-5.91*side,6.56,0),.2,WOOD)
   trim(c+Vector3(3.09*side,5.77,0),6.58,.18,29,"metal:727c78",Vector3(0,0,-.28*side))
  if i==1:
   for dz in range(-13,14,2):
    var p=edge+Vector3.BACK*dz
    block(p+Vector3.UP*1.58,.092,3.16,.12,NAVY)
    if dz<13:
     var a=p+Vector3.UP*3.13
     beam(a,a+Vector3.BACK*2,.12,NAVY)
     beam(a,a+Vector3(0,-2,2),.08,NAVY)
  if i==2:
   for j in range(-12,13,6):
    var post=edge+Vector3.BACK*j
    block(post+Vector3.UP*1.65,.56,3.3,.66,PALE)
    trim(post+Vector3.UP*3.3,.78,.25,.93,SLATE)
    if j<12:
     beam(post+Vector3.UP*3.36,post+Vector3(0,4.62,1.45),.46,PALE)
     beam(post+Vector3(0,4.62,1.45),post+Vector3(0,4.62,4.55),.46,PALE)
     beam(post+Vector3(0,4.62,4.55),post+Vector3(0,3.36,6),.46,PALE)
  if i==3:
   trim(c+Vector3(.75*side,.054,0),.09,.088,28,DARK)
   trim(c+Vector3(3.67*side,.054,0),.09,.088,28,DARK)
   for dz in range(-14,15,4):
    var post=edge+Vector3.BACK*dz
    block(post+Vector3.UP*2.6,.27,5.2,.29,COPPER)
    if dz<14:
     beam(post+Vector3.UP,post+Vector3(0,5.15,4),.16,COPPER)
     beam(post+Vector3.UP*5.15,post+Vector3(0,1,4),.16,COPPER)
   trim(edge+Vector3.UP*5.23,.49,.29,28,COPPER)
 if i==3:
  for j in range(-14,15,4):block(c+Vector3(0,5.23,j),12.16,.24,.21,COPPER)
 if i==0:
  for j in range(-13,14,4):block(c+Vector3(0,4.88,j),12.16,.19,.18,WOOD)
  trim(c+Vector3.UP*6.69,.23,.2,29,COPPER)


# Asphalt through-roads, tile thresholds, two flanking lanes and runoff edges.
# Intersections stay open. Thin surfacing never participates in collision.
func avenue(x,col):
 for ends in [[-450.,-224.],[-196.,30.]]:
  var z0=ends[0]
  var z1=ends[1]
  var dz=z1-z0
  var center=Vector3(x,.012,(z0+z1)*.5)
  trim(center,10.6,.024,dz,"wet:ffffff" if col==1 else "asphalt:ffffff")
  for side in [-1,1]:
   trim(center+Vector3.RIGHT*6.45*side,2.3,.022,dz,"street:b2aca1")
   if col in [2,3]:trim(center+Vector3(4.65*side,.014,0),.071,.004,dz,"a7a693")
   # Arcades, garden paths, service alleys and grass shoulders alternate.
   var alley=center+Vector3.RIGHT*(42.5*side)
   trim(alley-Vector3.UP*.006,4.2,.012,dz,"dirt:d7bea0" if col==0 else "street:adafa8")
   for k in range(int(z0)+11,int(z1)-6,26):
    if col==1 and k%4==3:continue
    if k>15:continue
    var p=Vector3(x+side*9.46,0,k+rng.randf_range(-2,2))
    if col!=3 or k%3==0:g.tree(p)
    verge(p,5)
  for j in range(int(z0)+5,int(z1)-4,8):
   var k=fposmod(float(j)+393.,70.) if z0< -210 else fposmod(float(j)+123.,70.)
   if k<7. or k>63.:continue
   if col!=1:trim(Vector3(x,.027,j),.11,.004,2.38,"aba99d")
   for side in [-1,1]:
    trim(Vector3(x+5.38*side,.065,j),.18,.106,7.97,SLATE)
  for sign_side in [-1,1]:
   var endpoint=z1-5 if sign_side==1 else z0+5
   var w=col+(4 if z0> -210 else 0)
   var marker=Vector3(x+sign_side*6.8,0,endpoint)
   if endpoint<24:
    block(marker+Vector3.UP*1.39,.13,2.78,.13,DARK)
    placard(marker+Vector3.UP*2.71,DISTRICT[w],4.15,HUE[w],0,.79)
    trim(marker+Vector3.UP*3.18,4.23,.09,.32,DARK)
    trim(marker+Vector3.UP*3.12,1.3,.042,.19,LAMP)
 if col==3:
  for span in [[-450.,-224.],[-196.,30.]]:
   for rail in [-.75,.75,3.67,-3.67]:
    trim(Vector3(x+rail,.063,(span[0]+span[1])*.5),.089,.074,span[1]-span[0],DARK)
func street(x,z,w,row):
 var width=[6.,6.8,9.5,10.6,6.2,7.4,7.,9.][w]
 var surf=["dirt:d6bc99","wet:ffffff","asphalt:ffffff","asphalt:ffffff","wet:ffffff","wet:ffffff","wet:ffffff","asphalt:ffffff"][w]
 if w==0 and row==1:surf="wet:ffffff"
 if w==4 and row==2:surf="dirt:ddd2c0"
 if w==2 and row==1:surf="wet:ffffff"
 var s=1 if row%2==0 else -1
 var p=Vector3(x,0,z)
 # A shallow dogleg in the secondary streets; the two ends of every
 # connector return to the same line at each district seam.
 for side in [-1,1]:
  var bend=side*s*[3.,1.2,0.,0.,2.2,1.4,1.6,.25][w]
  for half in [-1,1]:
   var yaw=-half*side*atan(bend/40.)
   var q=p+Vector3(side*(40+half*20),.019,-bend*.5)
   trim(q,40.64,.038,width,surf,Vector3(0,yaw,0))
   for edge in [-1,1]:
    var offset=Vector3.BACK*edge*(width*.5+1.23)
    var walk="wood:a99b88" if w==4 and row==1 else "street:b5b2aa"
    if w!=0:trim(q+offset,40.1,.029,2.53,walk,Vector3(0,yaw,0))
    if half<0 and w!=0:
     var curb=q+Vector3(-side*1.2,.035,0)+Vector3.BACK*edge*(width*.5+.087)
     trim(curb,19.,.11,.19,SLATE,Vector3(0,yaw,0))
  if w in [2,3,7]:
   for dash in range(10,78,8):trim(p+Vector3(dash*side,.041,-bend*.5),2.65,.004,.1,"b7ac94")
  var pole=p+Vector3(7.86*side,0,side*(width*.5+1.74))
  lamp(pole,-side,5.65 if w in [3,7] else 4.6)
  placard(pole+Vector3.UP*2.76,g.streets[w][row].to_upper(),3.25,HUE[w])
  if w in [2,5,6]:
   for k in range(-3,4):trim(p+Vector3(side*10.3,.043,k*.82),2.85,.006,.42,"b4b2a5")
  if w==5:continue
  var west=Vector3(x+side*69.,0,z+width*.5+1.6)
  if w in [0,1,4]:g.tree(west)
  elif row!=2 or w<4:lamp(west,-side,5.8)
  if w in [3,7]:
   beam(pole+Vector3.UP*5.65,west+Vector3.UP*5.65,.048,DARK)

func yard(b,lot):
 var p=b.pos
 var w=b.ward
 var rural=w in [0,1,4,5]
 var s=1 if lot%2==0 else -1
 var mat="dirt:cabfa8" if w in [0,4] else "street:aaa89e"
 # Individual front paths and back lanes anchor doors to the street.
 trim(p+Vector3(0,.007,(b.hd+22.)*.5),3.3,.014,22.-b.hd,mat)
 trim(p+Vector3(0,.005,-(b.hd+22.)*.5),2.5,.01,22.-b.hd,mat)
 var back=p-Vector3.BACK*21.
 if rural:
  var green=back+Vector3.RIGHT*6*s
  g.tree(green)
  verge(green,8)
  if w==0:
   for offset in [-9,0,9]:
    var tree=back+Vector3(offset,0,-8)
    g.tree(tree)
    verge(tree,8)
  if (b.index+w)%2:
   var fence=back+Vector3(-8*s,0,2)
   block(fence+Vector3.UP*.55,10.,1.1,.21,WOOD)
   trim(fence+Vector3.UP*1.13,10.,.096,.26,SLATE)
   for j in [-5.,-1.67,1.67,5.]:trim(fence+Vector3(j,.63,0),.28,1.26,.33,WOOD)
  else:bench(back+Vector3(-6*s,0,0))
 else:
  var wall=back+Vector3(-7*s,0,1)
  var h=1.14 if b.index%2==0 else 1.74
  block(wall+Vector3.UP*h*.5,8.,h,.37,BRICK if w==3 else SLATE)
  trim(wall+Vector3.UP*h,8.17,.12,.49,PALE)
  for j in [-4.,0.,4.]:trim(wall+Vector3(j,h*.56,0),.59,h*1.12,.62,PALE)
  if (b.index+w)%3:verge(wall+Vector3(1,0,.52),9)
  else:g.tree(back+Vector3.RIGHT*7*s)
 if b.index%4==3 or w==0:
  var side=p+Vector3(-13.3*s,0,-2)
  verge(side,7)
 if rural and not b.hero:
  var flower=p+Vector3(-s*7,0,b.hd+1.54)
  block(flower+Vector3.UP*.31,2.4,.62,.85,SLATE)
  trim(flower+Vector3.UP*.645,2.25,.085,.72,"413835")
  for j in 7:
   g.rush(flower+Vector3((j-3)*.33,.66,.14*cos(j)),rng.randf_range(.27,.58))


# Each street has a working purpose. Group small silhouettes near the curb,
# leaving the center of every shopfront free for approaches and retreat.
func accents(x,z,w,row):
 var p=Vector3(x,0,z)
 for side in [-1,1]:
  var a=p+Vector3(17*side,0,7.7)
  var b=p+Vector3(51*side,0,6.9)
  var c=p+Vector3(31*side,0,-6.9)
  match w*3+row:
   0: # Pear lane
    for j in 6:
     var h=.73+rng.randf_range(0,.82)
     block(b+Vector3(j*1.58*side,h*.5,0),1.55,h,.61,SLATE)
    fruit(a)
   1: # Nursery garden trellises
    for j in 5:
     var q=a+Vector3(j*2.24*side,0,0)
     block(q+Vector3.UP*1.08,.13,2.16,.12,WOOD)
     trim(q+Vector3.UP*2.12,2.3,.12,1.,WOOD)
     verge(q,9)
    bench(b)
   2: # Stacked firewood
    for j in 4:
     var q=b+Vector3(side*5.2*(j%2),0,-.38+j*.26)
     block(q+Vector3.UP*.59,4.8,1.18,.22,WOOD)
     for h in 4:
      trim(q+Vector3(0,.17+h*.283,-.09),4.9,.24,.14,"wood:7c5a3d")
   3: # Covered church walk
    arcade(a,side,PALE,"roof:656561")
    trim(a+Vector3(side*6,4.42,0),.23,1.65,.23,COPPER)
    trim(a+Vector3(side*6,4.61,0),.83,.21,.23,COPPER)
   4: # Hanging wayfinding lanterns
    for j in 4:lamp(b+Vector3(side*j*5.8,0,0),-side,3.4)
    bench(c)
   5: # Cloister corner
    arcade(b,side,SLATE,"roof:665f5b")
    g.tree(a)
    bench(c)
   6: # Town hall square
    if side<0:fountain(a)
    else:bench(a)
    for j in 4:block(b+Vector3(j*side*3.,.34,0),.31,.68,.31,SLATE)
   7: # Parcel lockers
    for j in 3:
     var q=a+Vector3(side*2.2*j,0,0)
     block(q+Vector3.UP*.79,1.66,1.58,.53,"metal:8f3324")
     trim(q+Vector3.UP*1.62,1.73,.14,.64,DARK)
     for k in 3:
      trim(q+Vector3(0,.48+.43*k,.27),1.55,.045,.03,"222323")
      trim(q+Vector3(0,.56+.43*k,.29),.31,.06,.031,"ccc0a4")
    bench(b)
   8: # Copper lamp gallery
    for j in 5:
     var q=a+Vector3(side*j*4.8,0,0)
     block(q+Vector3.UP*1.3,.18,2.6,.18,COPPER)
     trim(q+Vector3.UP*2.74,.29,.43,.29,LAMP)
     trim(q+Vector3.UP*3.01,.43,.12,.43,COPPER)
    bench(b)
   9: # District heat network
    for base in [a,b]:
     for sign_z in [-1,1]:
      var post=Vector3(base.x,0,z+sign_z*7.6)
      block(post+Vector3.UP*3.19,.35,6.38,.36,COPPER)
      trim(post+Vector3.UP*.54,.58,1.08,.61,SLATE)
     block(Vector3(base.x,6.24,z),2.46,.32,16.,DARK)
     for dx in [-.52,.52]:
      var center=Vector3(base.x+dx,6.8,z)
      g.draw(center,Vector3(.76,17,.76),COPPER,Vector3(PI/2,0,0),"tube")
      for ring in [-7.,0.,7.]:g.draw(center+Vector3.BACK*ring,Vector3(.88,.2,.88),DARK,Vector3(PI/2,0,0),"tube")
   10: # Factory palettes
    freight(a)
    freight(c)
   11: # Boiler service road
    for j in 3:
     var q=a+Vector3(5*side*j,0,0)
     block(q+Vector3.UP*2.65,2.65,5.3,2.65,"metal:82765e")
     for band in [1.,3.,5.]:trim(q+Vector3.UP*band,2.84,.17,2.84,COPPER)
     trim(q+Vector3.UP*5.61,.3,.62,.3,DARK)
   12: # Mill loading gantries
    arcade(a,side,WOOD,"wood:a58b65")
    var end=a+Vector3(7*side,3.53,0)
    beam(end,end+Vector3(0,0,-3.4),.21,DARK)
    beam(end+Vector3(0,0,-3.4),end+Vector3(0,-1.45,-3.4),.07,COPPER)
   13: # Sack houses
    freight(b)
    for j in 4:
     block(a+Vector3(side*j*.92,.28,(j%2)*.18),.89,.56,.65,"wall:d2b988")
   14: # Old landing
    for j in 6:
     var q=b+Vector3(j*1.7*side,0,0)
     block(q+Vector3.UP*.56,.21,1.12,.22,WOOD)
     trim(q+Vector3.UP*1.13,.25,.17,.25,DARK)
     if j>0:beam(q+Vector3.UP*.8,q+Vector3(-1.69*side,.8,0),.06,WOOD)
    bench(a)
   15: # Sheet Street
    lines(a)
    lines(b)
   16: # Old baths
    arcade(a,side,"wall:c9c9be","metal:446369")
    bench(c)
    block(b+Vector3.UP*.53,4.6,1.06,1.19,"wall:9bcbc6")
    trim(b+Vector3.UP*1.09,4.29,.06,1.02,"22424a")
   17: # Blue door washing court
    lines(b)
    bench(a)
    block(c+Vector3.UP*.89,3.64,1.78,.47,NAVY)
    trim(c+Vector3.UP*1.81,3.84,.14,.67,DARK)
   18: # Covered market
    stall(a,side)
    stall(b,-side)
    stall(c,side)
   19: # Bakery
    stall(a,-1)
    bench(c)
    for k in 3:fruit(b+Vector3(k*1.84*side,0,0))
   20: # Produce stalls
    for j in 3:fruit(b+Vector3(2.2*j*side,0,0))
    if side<0:fountain(a)
    else:stall(a,1)
   21: # Platform canopy
    arcade(a,side,NAVY,"metal:5e767a")
    placard(a+Vector3(side*6.,2.97,0),"PLATFORM  "+str(1 if side<0 else 2),3.36,NAVY)
    bench(a+Vector3(6.*side,0,0))
    railway(b)
   22: # Workshops
    freight(b)
    for j in 5:trim(a+Vector3(j*3.2*side,.054,0),.098,.015,5.62,"bea573")
   23: # Signal close
    railway(a)
    bench(b)
func arcade(p,d,m,roof):
 var prev=g.copies.begin("Arcade")
 for j in 4:
  var post=p+Vector3(4.*j*d,0,0)
  block(post+Vector3.UP*1.7,.32,3.4,.32,m)
  trim(post+Vector3.UP*.27,.58,.54,.58,SLATE)
  for side in [-1,1]:beam(post+Vector3.UP*2.63,post+Vector3(.92*side,3.4,0),.15,m)
 block(p+Vector3(6.*d,3.42,0),14.12,.25,3.28,roof)
 g.copies.finish(prev)
func lines(p):
 var prev=g.copies.begin("Clothesline")
 for d in [-1,1]:block(p+Vector3(4.3*d,1.55,0),.13,3.1,.13,WOOD)
 trim(p+Vector3.UP*2.94,8.65,.051,.058,DARK)
 for j in 6:
  var q=p+Vector3(-3.95+j*1.34,2.94,0)
  var tint=["ddd6cc","7d999a","a77362","c4bdb0","98868b","b4ac90"][j]
  var h=1.5+.29*sin(3.56*j+p.z)
  for k in 5:
   trim(q+Vector3(.21*k,-h*.5,.047*sin(k*1.6)),.238,h,.039,"wall:"+tint,Vector3(.06,cos(k*1.6)*.28,0))
  for k in [0,1]:trim(q+Vector3(k*.81,0,0),.047,.15,.094,WOOD)
 g.copies.finish(prev)
func fruit(p):
 var prev=g.copies.begin("Fruit stand")
 block(p+Vector3.UP*.35,1.43,.7,.87,WOOD)
 trim(p+Vector3.UP*.705,1.31,.033,.75,"423427")
 for j in 10:
  g.draw(p+Vector3((j%5-2)*.24,.807,(j%2-.5)*.31),Vector3(.219,.23,.22),"a58e42" if j%3 else "8f4027",Vector3.ZERO,"dot")
 g.copies.finish(prev)
func stall(p,d):
 var prev=g.copies.begin("Market stall")
 for side in [-1,1]:
  block(p+Vector3(side*1.83,1.43,.04),.11,2.86,.11,DARK)
 for j in 11:
  var tint="wall:e5d7b9" if j%2 else ("wall:9e4538" if d>0 else "wall:3c7273")
  var q=p+Vector3((j-5)*.397,2.81,0)
  trim(q,.399,.09,3.32,tint,Vector3(.082,0,0))
  trim(q+Vector3(0,-.29,1.64),.399,.31,.049,tint)
 block(p+Vector3.UP*.51,3.37,1.02,1.,WOOD)
 trim(p+Vector3.UP*1.04,3.52,.09,1.12,"wood:c1ae8a")
 g.copies.finish(prev)
func freight(p):
 var prev=g.copies.begin("Freight container")
 block(p+Vector3.UP*1.38,6.39,2.76,2.54,COPPER)
 for j in 17:trim(p+Vector3(-2.94+j*.37,1.38,0),.13,2.57,2.61,"metal:744335")
 for j in [-1,1]:trim(p+Vector3(j*3.2,1.38,0),.16,2.87,2.72,DARK)
 g.copies.finish(prev)
func railway(p):
 var prev=g.copies.begin("Rail signal")
 block(p+Vector3.UP*2.6,.26,5.2,.26,DARK)
 trim(p+Vector3.UP*4.74,.66,1.63,.39,DARK)
 for i in 3:
  var q=p+Vector3(0,4.31+i*.44,0)
  g.draw(q,Vector3(.31,.43,.31),"glow:ff4727" if i==2 else "181e20",Vector3(PI/2,0,0),"tube")
  trim(q+Vector3.UP*.189,.43,.048,.77,DARK)
 g.copies.finish(prev)
func fountain(p):
 var prev=g.copies.begin("Fountain")
 block(p+Vector3.UP*.33,4.42,.66,4.42,SLATE)
 trim(p+Vector3.UP*.672,4.27,.05,4.27,"metal:444c4b")
 for side in [-1,1]:
  trim(p+Vector3(2.15*side,.74,0),.31,.33,4.6,PALE)
  trim(p+Vector3(0,.74,2.15*side),4.6,.33,.31,PALE)
 for shape in [[1.42,1.59,.97],[2.14,2.71,.39],[2.83,1.06,.93],[3.39,1.79,.33]]:
  g.draw(p+Vector3.UP*shape[0],Vector3(shape[1],shape[2],shape[1]),PALE,Vector3.ZERO,"tube")
 g.copies.finish(prev)
func outskirts():
 # Dress the transition where the last row of paving meets the fields.
 # The verge is beyond both player limits, clear of the drain entrance.
 for sign_x in [-1.,1.]:
  for segment in 64:
   var x=sign_x*(2.5+segment*5.)
   trim(Vector3(x,.018,29.67),4.99,.061,.49,SLATE)
   if segment%4==1:
    trim(Vector3(x,.056,29.67),.82,.026,.37,DARK)
    for k in 8:trim(Vector3(x+k*.093-.32,.071,29.67),.048,.012,.32,"252928")
   if absf(x)<55.:continue
   for i in 15:
    var u=x+rng.randf_range(-2.4,2.4)
    var v=rng.randf_range(30.15,32.14)
    var height=rng.randf_range(.12,.48)*(.81+.37*cos(u*.42))
    g.rush(Vector3(u,.014,v),height)
   if segment%6==1:
    for i in 4:
     var p=Vector3(x+i*2.3,0,34.1+cos(x*.21)*1.16)
     trim(p+Vector3.UP*.47,.16,1.01,.14,"wood:796245")
     if i<3:
      for h in [.41,.79]:trim(p+Vector3(1.15,h,0),2.36,.104,.072,"wood:8e8166")
 # Outlying terrain and the river bed are continuous meshes in rim.gd.
 for k in 3:
  var north=k==0
  var side=1 if k==1 else -1
  var parallel=Vector3.RIGHT if north else Vector3.BACK
  var outward=Vector3.FORWARD if north else Vector3.RIGHT*side
  var start=Vector3(-320,0,-450) if north else Vector3(320*side,0,-450)
  var length=640 if north else 480
  for j in range(0,length,8):
   var p=start+parallel*(j+4)
   if not north and absf(p.z-RIVER)<17.:continue
   var height=rng.randf_range(1.22,1.74)
   var size=parallel*8.+outward.abs()*.46
   g.draw(p+outward*.29+Vector3.UP*height*.5,size+Vector3.UP*height,BRICK if k==1 else SLATE)
   g.draw(p+outward*.29+Vector3.UP*height,size+outward.abs()*.14+Vector3.UP*.097,PALE)
   trim(p+parallel*3.87+outward*.29+Vector3.UP*.97,.8,1.94,.8,SLATE)
   if j%3==0:verge(p-outward*.77,7)
   g.tree(p+outward*rng.randf_range(3.4,14.))
   if j%3==1:g.tree(p+outward*rng.randf_range(18.,32.))
