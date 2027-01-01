extends RefCounted
const WOOD="wood:af885f"
const STEEL="metal:7a8584"
const RUBBER="252c30"
const IVORY="d3cbb3"
const BRASS="metal:cca664"
const COLOR=["939a54","735575","597879","ad502d","547a85","5c9898","b54830","364e69"]
var pieces=[]
func put(x,y,z,w,h,d,mat,shape="b",r=Vector3.ZERO):
 pieces.append([Vector3(x,y,z),Vector3(w,h,d),mat,r,shape])
func wheels():
 for x in [-.31,.31]:
  for z in [-.24,.24]:
   put(x,.104,z,.21,.096,.21,RUBBER,"tube",Vector3(0,0,PI/2))
func model(k):
 pieces=[]
 var paint="metal:"+COLOR[k/6]
 match k:
  0,1,5,35,40:
   var h=.64 if k in [0,40] else 1.
   for a in [-1,1]:
    for b in [-1,1]:put(a*.38,h*.5,b*.36,.071,h,.074,WOOD)
    for i in 6:
     put(a*.4,h*(i+.5)/6,0,.04,h*.135,.79,WOOD)
     put(0,h*(i+.5)/6,a*.4,.82,h*.135,.04,"wood:c49c6c")
   put(0,h-.05,0,.78,.08,.78,WOOD)
   if k in [0,40]:
    for i in 9:put((i%3-1)*.25,h,(i/3-1)*.24,.24,.29,.24,"bdd250" if k==0 else "db7731","dot")
   elif k==5:
    put(0,1.04,0,.96,.093,.96,paint)
    put(0,.23,.424,.47,.066,.06,RUBBER)
   else:put(0,.48,.448,.092,1.13,.06,WOOD,"b",Vector3(0,0,-.68))
  2,30,32,34,41,44:
   if k in [2,34,44]:wheels()
   var y=.18 if k in [2,34,44] else 0.
   put(0,y+.32,0,.8,.64,.68,paint if k!=30 else IVORY)
   put(0,y+.65,0,.86,.08,.74,IVORY if k!=44 else STEEL)
   for i in 3:put(0,y+.115+i*.195,.345,.74,.027,.035,STEEL if k!=41 else "ed813f")
   if k in [2,34,44]:
    put(0,.72,-.36,.69,.68,.043,STEEL)
    put(0,1.04,-.36,.8,.07,.085,RUBBER)
   if k in [30,32,34]:
    for i in 3:put((i-1)*.23,y+.69,.03,.32,.23,.48,["ded3c3","bb8373","607d8a"][i],"dot")
  3,10,11,14,20,22,26,29,33,37,45:
   var w=.5 if k in [3,10] else .78
   var h=.66 if k in [11,26,33,37] else .94
   var mat="c37a50" if k in [11,37] else ("metal:3566ab" if k==29 else (IVORY if k==3 else paint))
   put(0,h/2,0,w,h,w,mat,"tube")
   for i in ([.09,.29,.49,.69,.89] if k==22 else [.03,.33,.94]):
    put(0,i*h,0,w+.056,.052,w+.056,STEEL,"tube")
   put(0,h+.01,0,w-.05,.028,w-.05,RUBBER,"tube")
   if k in [11,37]:
    for i in 9:put(.15*sin(i*4),h+.14,.15*cos(i*4),.14,.45,.12,"7c9951","dot",Vector3(.6,sin(i),cos(i)))
   elif k==33:
    put(0,.75,0,.05,1.1,.05,WOOD,"tube",Vector3(0,0,.27))
   elif k in [3,45]:put(0,h+.04,0,w+.09,.097,w+.09,STEEL,"tube")
   elif k==10:
    for i in 3:put(.08*i,1,.05*i,.035,.63,.035,WOOD,"tube",Vector3(.28*i,0,.12))
  4,6,8,9,15,47:
   for a in [-1,1]:
    for b in [-1,1]:put(a*.33,.23,b*.24,.083,.46,.085,WOOD)
   put(0,.49,0,.86,.14,.66,"744835" if k==15 else WOOD)
   if k!=8:put(0,.79,-.28,.85,.61,.12,paint if k!=15 else "794e3a","b",Vector3(-.15,0,0))
   if k in [15,9]:
    for a in [-1,1]:put(a*.4,.64,0,.11,.34,.62,WOOD)
   if k==6:put(0,1.06,0,.78,.08,.65,WOOD,"b",Vector3(.25,0,0))
  12,23,27,28,36,38:
   for a in [-1,1]:
    put(a*.36,.57,0,.052,1.12,.054,STEEL)
    put(a*.36,.04,0,.1,.08,.68,RUBBER)
   for i in 4:put(0,.22+i*.29,0,.74,.037,.56 if k in [36,12] else .062,STEEL)
   if k in [38,23]:put(0,.65,0,.72,.78,.077,paint)
   if k in [12,28]:wheels()
   if k==12:
    for i in 3:put(.07*(i-1),.35+i*.29,0,.49,.21,.47,WOOD)
   if k==27:put(0,.71,0,.82,.82,.82,"f67640","ring",Vector3(PI/2,0,0))
   if k==36:
    for i in 9:put((i%3-1)*.216,.34+(i/3)*.29,0,.19,.19,.5,"d9aa62","dot")
  16,24,25,31,42,18:
   if k in [16,24]:
    put(0,.51,0,.87,1.14,.8,"b29871" if k==24 else "94885e","s")
    put(0,1.,0,.35,.16,.32,WOOD,"tube")
    put(0,.52,.395,.24,.17,.025,IVORY)
   elif k==42:
    for i in 4:put(0,.128+i*.24,0,.94,1.25,.94,RUBBER,"ring")
   else:
    var d=.6 if k==31 else .83
    put(0,.48,0,d,.96,d,"946758" if k==31 else WOOD,"tube")
    for i in range(0,9,1 if k==25 else 4):put(0,.075+i*.104,0,d+.09,.076,d+.09,WOOD if k!=31 else IVORY,"tube")
  _:
   var mat=WOOD if k in [7,13,46] else paint
   put(0,.434,0,.814,.87,.635,mat)
   put(0,.86,0,.855,.07,.67,STEEL)
   if k==13:put(0,.905,0,.51,.02,.06,RUBBER)
   elif k in [17,19]:
    for i in 3:
     put(0,.16+.27*i,.326,.77,.24,.033,mat)
     put(0,.18+.27*i,.37,.25,.049,.058,BRASS)
   elif k==21 or k==39:
    put(0,.69,.33,.42,.07,.42,IVORY,"tube",Vector3(PI/2,0,0))
    put(0,.68,.378,.026,.27,.02,RUBBER,"b",Vector3(0,0,.5))
    if k==39:put(0,1.02,0,.76,.095,.76,STEEL,"tube")
   else:
    for a in [-1,1]:put(a*.27,.438,.33,.063,.85,.048,BRASS)
    put(0,.98,0,.34,.16,.069,RUBBER)
 return pieces

func furnish(g,b):
 var n=b.ward
 var j=b.index
 var right=b.pos+Vector3(b.hw-1.6,0,b.hd*.48)
 var paint="metal:"+COLOR[n]
 var k=(j+n)%5
 # Open shelves, tills and workshop counters, leaving the central aisle clear.
 for layer in 2:
  var group2=g.copies.begin("Stock shelves")
  var p=right-Vector3.UP*3.2*layer
  var h=2.15 if layer or k==0 else .94
  var wood=WOOD if n in [0,1,4,6] else STEEL
  g.solids.append(AABB(p-Vector3(.57,0,1.92),Vector3(1.14,h,3.84)))
  for side in [-1,1]:
   g.box(p+Vector3(0,h*.5,side*1.9),Vector3(1.,h,.08),wood,false)
  g.box(p+Vector3(.46,h*.5,0),Vector3(.095,h,3.8),wood,false)
  for l in (4 if h>1. else 2):
   var sy=.16+l*(h-.2)/(3 if h>1. else 1)
   g.box(p+Vector3(0,sy,0),Vector3(1.1,.084,3.8),wood,false)
   for i in 6:
    var f=posmod(i*47+j*11+l*9+n*3,13)
    if f<3:continue
    var sh=.15+f*.018
    var item=p+Vector3(-.15+.1*(i%3),sy+.042+.5*sh,-1.5+i*.595)
    var container=g.copies.begin("Jar" if (f+n)%3==0 else "Tin")
    g.draw(item,Vector3(.28,sh,.26),[paint,IVORY,"946241","a49169","777e66"][f%5],Vector3(0,f,0),"tube" if (f+n)%3==0 else "b")
    g.box(item+Vector3(0,sh*.5,0),Vector3(.2,.035,.19),BRASS,false)
    g.copies.finish(container)
  g.copies.finish(group2)
 var center=b.pos+Vector3(b.hw*.69,0,-b.hd*.5)
 if n in [3,5,7] and j%3==0:
  for a in [-1,1]:
   var group3=g.copies.begin("Washer" if n==5 else "Machine")
   var m=center+Vector3(0,0,a*1.05)
   g.box(m+Vector3.UP*.82,Vector3(1.45,1.64,1.81),paint)
   g.draw(m+Vector3(-.74,.74,0),Vector3(1.13,.13,1.13),STEEL,Vector3(0,0,PI/2),"tube")
   g.draw(m+Vector3(-.83,.74,0),Vector3(.94,.07,.94),"233035",Vector3(0,0,PI/2),"tube")
   g.box(m+Vector3(-.75,1.44,.51),Vector3(.074,.1,.27),"glow:d6b982",false)
   g.copies.finish(group3)
 else:
  var group2=g.copies.begin("Bed" if k in [1,3] else "Work table")
  g.box(center+Vector3.UP*.78,Vector3(1.63,.13,3.23),WOOD)
  for a in [-1,1]:
   for v in [-1,1]:g.box(center+Vector3(.69*a,.36,1.47*v),Vector3(.12,.72,.12),STEEL,false)
  if k in [1,3]:
   g.box(center+Vector3.UP*.97,Vector3(1.5,.24,3.),IVORY,false)
   g.box(center+Vector3(0,1.15,-1.),Vector3(1.34,.17,.66),"ebe0c4",false)
   g.box(center+Vector3(0,1.12,.61),Vector3(1.56,.09,1.72),COLOR[n],false)
  else:
   for i in 6:g.box(center+Vector3(.24*sin(i),.86+i*.015,.45*cos(i)),Vector3(.3,.016,.42),IVORY,false,Vector3(0,i,0))
   g.draw(center+Vector3(.37,.99,-.88),Vector3(.24,.28,.24),paint,Vector3.ZERO,"tube")
  g.copies.finish(group2)
 # Basement wall treatment, working storage and district-specific machinery.
 var low=b.pos+Vector3(b.hw-.98,-3.2,-b.hd*.45)
 for i in 3:
  var group2=g.copies.begin("Boiler" if n in [0,3,4,5] else "Crate stack")
  var c=low+Vector3(0,0,1.48*(i-1))
  if n in [0,3,4,5]:
   g.solids.append(AABB(c-Vector3(.59,0,.59),Vector3(1.18,1.85,1.18)))
   g.draw(c+Vector3.UP*.94,Vector3(1.18,1.88,1.18),paint,Vector3.ZERO,"tube")
   for band in [.18,1.58,1.85]:g.draw(c+Vector3.UP*band,Vector3(1.215,.07,1.215),STEEL,Vector3.ZERO,"tube")
   g.draw(c+Vector3.UP*2.39,Vector3(.21,1.04,.21),BRASS,Vector3.ZERO,"tube")
   g.draw(c+Vector3(-.61,1.42,0),Vector3(.32,.07,.32),IVORY,Vector3(0,0,PI/2),"tube")
   g.box(c+Vector3(-.66,1.44,0),Vector3(.02,.025,.21),RUBBER,false,Vector3(.63*i,0,0))
  else:
   var h=1+(i+j)%3
   g.solids.append(AABB(c-Vector3(.62,0,.62),Vector3(1.24,.77*h,1.24)))
   for l in h:
    var ctr=c+Vector3.UP*(.4+l*.77)
    g.box(ctr,Vector3(1.2,.72,1.2),WOOD,false)
    for f in [-1,1]:g.box(ctr+Vector3(-.62,0,f*.42),Vector3(.09,.74,.063),STEEL,false)
    g.box(ctr-Vector3.RIGHT*.62,Vector3(.055,.23,.38),IVORY,false)
  g.copies.finish(group2)
 var panel=b.pos+Vector3(-b.hw+5.2,-1.64,-b.hd+.35)
 g.box(panel,Vector3(3.42,.72,.1),paint,false)
 var caption=preload("res://drip_data.gd").ROOMS[n][j][1].to_upper()
 g.label(caption,panel+Vector3.BACK*.061,0.,.005)
 # Two parallel runs of conduit and high-contrast bands at the stair.
 for off in [-.18,.18]:
  g.draw(b.pos+Vector3(1.38+off,-.43,0),Vector3(.092,b.hd*1.94,.092),BRASS if off<0 else paint,Vector3(PI/2,0,0),"tube")
 for i in 3:
  var group2=g.copies.begin("Locker")
  var q=b.pos+Vector3(-2.72,-3.2,1.6+i*1.66)
  if i==2 and b.hd<=8:
   g.copies.finish(group2)
   continue
  g.box(q+Vector3.UP*.83,Vector3(1.32,1.66,1.32),WOOD if n in [0,4,6] else paint)
  for r in [-1,1]:
   g.box(q+Vector3(.69,.82,.49*r),Vector3(.06,1.64,.076),STEEL,false)
  for r in range(4):g.box(q+Vector3(.67,1.14+r*.089,0),Vector3(.06,.033,.59),RUBBER,false)
  g.copies.finish(group2)
 # Side counters occupy the deep rooms. Preserve the approach to the west stair.
 if b.hw>=9:
  var group2=g.copies.begin("Sideboard")
  var cabinet=b.pos+Vector3(-3.3,0,.2)
  g.box(cabinet+Vector3.UP*.48,Vector3(1.5,.96,3.),paint)
  g.box(cabinet+Vector3.UP*.99,Vector3(1.7,.106,3.15),WOOD,false)
  for i in 4:
   var center2=cabinet+Vector3(.48,1.19,.61*i-.91)
   var cup=g.copies.begin("Cup")
   g.draw(center2,Vector3(.23,.29,.23),[IVORY,BRASS,STEEL,"596245"][i],Vector3.ZERO,"tube")
   g.copies.finish(cup)
  for k2 in 4:g.box(cabinet+Vector3(.78,.25+.17*k2,0),Vector3(.04,.026,2.6),STEEL,false)
  g.copies.finish(group2)
 if b.hero:
  for i in 3:
   var previous=g.copies.begin("Bench")
   var q=b.pos+Vector3(-6.67,0,(i-1)*2.7)
   g.box(q+Vector3.UP*.46,Vector3(3.2,.16,.72),WOOD)
   g.box(q+Vector3(0,.76,.36),Vector3(3.2,.74,.12),paint)
   for a in [-1,1]:g.box(q+Vector3(a*1.35,.24,0),Vector3(.12,.48,.6),STEEL,false)
   g.copies.finish(previous)
