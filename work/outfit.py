"""Field uniform, articulated trousers, leather boots and a shared two-hand grip.
Coordinates in cm, +z toward the muzzle. Run from the folder containing work/.
"""
import tailor as t
from tailor import *
t.out=Path("work/uniforms")
t.out.mkdir(exist_ok=True)
types.extend(["field","suede"])
def colors(pig):
 global name,field,shadow,tape,trim,accent,lining,skin,nail,web,straw,hide,olive2,sole
 name='pig' if pig else 'orc'
 field='677789' if pig else '78805a'
 shadow='303b48' if pig else '43452e'
 tape='424c53' if pig else '655539'
 trim='c6b596' if pig else 'd7bf8c'
 accent='c5523c' if pig else 'dda436'
 lining='202329'
 skin='d9927a' if pig else '809444'
 nail='edb39a' if pig else 'a9a763'
 web='56616b' if pig else '887256'
 straw='939483' if pig else 'a79469'
 hide='494342' if pig else '604b3b'
 olive2='3a474f' if pig else '585b40'
 sole='272727'
def sew(points,r=.14,c=None,mat='cloth',n=5):
 tube(points,r,c if c is not None else trim,mat,n=n)
def band(pos,u,v,r,c,mat='cloth',power=.79):
 a=np.linspace(0,2*pi,49)
 tube(np.stack([pos[0]+u*signed(sin(a),power),0*a+pos[1],pos[2]+v*signed(cos(a),power)],1),r,c,mat,n=6)
def textile(rows,base,wrinkle=.08,p=.89,segments=44,sub=4,phase=0):
 # Tailored cross sections. Broad folds compress into sharp valleys near joints.
 u=np.linspace(0,len(rows)-1,sub*(len(rows)-1)+1)
 y,rx,rz,xx,zz,pressure=CubicSpline(np.arange(len(rows)),rows)(u).T
 a,y=np.meshgrid(np.arange(segments)*2*pi/segments,y)
 t0=y*.74+1.6*cos(2*a+.31*y+phase)+1.05*sin(a*3-y*.1)
 roll=sin(t0)+.43*sin(2*t0-.54)+.25*cos(t0*2.75+a)
 k=1+wrinkle*(pressure[:,None]*roll+.22*cos(9*a+y*.28)+.28*sin(a*4.-.22*y))
 v=np.stack([xx[:,None]+signed(sin(a),p)*rx[:,None]*k,y,zz[:,None]+signed(cos(a),p)*rz[:,None]*k],-1)
 color=rgb(base)[None,:]*(.94+.08*roll.reshape(-1,1))
 surface(v,color,'field')
def patch(pos,w,h,kind=0,side=1):
 x,y,z=pos
 inset(pos,(w,h,.51),lining,'suede',n=18)
 inset((x,y,z+.41*side),(w-.38,h-.33,.23),shadow,'cloth',n=16)
 for j in [-1,1]:stitch((x-w+.6,y+j*(h-.62),z+.67*side),(x+w-.6,y+j*(h-.62),z+.67*side),straw,.084,12)
 if kind==0:
  for i in [-1,1]:
   for k in [0,1]:sew([(x+i*w*.53,y+.76-k*1.56,z+.76*side),(x,y+1.66-k*1.56,z+.76*side)],.38,accent,'trim',6)
 else:
  for k in [0,1]:inset((x,y,z+.78*side),(.61 if k else 2.04,2.04 if k else .61,.18),accent,'trim')
def clipper(pos,w,side=1):
 x,y,z=pos
 inset(pos,(w,2.17,.64),lining,'suede',n=14)
 inset((x,y,z+side*.63),(w-.31,1.83,.32),'626660','steel',n=14)
 inset((x,y,z+side*.96),(w-.73,1.46,.15),tape,'cloth')
 for j in [-1,1]:inset((x,y+j*.6,z+side*1.21),(w-.66,.16,.18),lining,'trim',n=8)
def satchel(pos,w,h,d,side=1):
 x,y,z=pos
 ell(pos,(w,h,d),web,'cloth',n=22,p=.31)
 ell((x,y+h*.42,z+side*d*.51),(w+.16,h*.56,d*.66),tape,'cloth',n=20,p=.3)
 for k in [-1,1]:
  stitch((x+k*(w-.71),y,z+side*d*1.17),(x+k*(w-.71),y+h*.82,z+side*d*1.17),straw,.092,7)
 sew([(x-w+.52,y-h*.09,z+side*d*1.16),(x,y-h*.15,z+side*d*1.19),(x+w-.52,y-h*.09,z+side*d*1.16)],.14,shadow)
 inset((x,y-.3,z+side*d*1.22),(1.32,h*.58,.31),olive2,'cloth')
 ell((x,y-1.27,z+side*(d*1.22+.42)),(.66,.66,.21),'393a34','steel',n=12)
def body(pig):
 colors(pig)
 textile([(-10,1,1,0,0,.1),(-8,15,10,0,0,.23),(-3,19,13,0,0,.36),(4,19,13.6,0,0,.46),(9,17,12,0,0,.77),(15,17.4,12.6,0,0,.51),(22,18.1,12.4,0,0,.24),(34,21,13,0,.56,.19),(46,23,14,0,.5,.21),(53,24,12.4,0,.4,.4),(57,18,11,0,.8,.21),(60,11,10,0,1,.11),(63,.2,.2,0,1,.04)],field,.072,.86,60)
 # Ribbed cowl under the head and shaped vest panels.
 profile([(52,10,9,0,0),(56,14,13,0,1),(61,12,11,0,1),(65,10,10,0,2),(69,8,8,0,2)],shadow,n=48,fold=.012)
 for i in range(5):band((0,56+i*1.52,1),13.14-i*.48,12.6-i*.58,.91,olive2,'cloth',.96)
 profile([(8,17,11,0,0),(10,19,14,0,0),(17,20,15.5,0,0),(38,21.1,16.7,0,.3),(46,19,16,0,0),(51,16,14,0,.2),(53,13,12,0,0)],olive2,n=58,p=.65,fold=.011)
 for y in [11.1,15.,19.,23.]:band((0,y,0),20.25,15.77,.75,tape,'cloth',.6)
 inset((0,31.5,15.26),(16.35,18.67,2.97),shadow,'cloth',n=34)
 inset((0,32,17.73),(15.59,16.6,1.35),web,'cloth',n=24)
 for j in range(5):
  for i in range(6):
   x=(i-2.5)*4.79
   inset((x,25+j*3.72,19.11),(2.31,1.03,.51),tape,'cloth',n=10)
   sew([(x-1.93,24.16+j*3.72,19.61),(x+1.93,24.16+j*3.72,19.61)],.079,straw)
 patch((0,45.42,19.29),7.24,3.13)
 for side in [-1,1]:
  path=np.array([(14*side,29,16.14),(15*side,43,15.3),(15.24*side,51,11.83),(16*side,56,8.23),(16.35*side,59.11,.12),(16.32*side,56.61,-8.32),(15*side,48,-13.27),(14*side,33,-17.12)])
  for i in range(-3,4):
   tube(path+[i*.93,0,0],1.13,tape,'cloth',steps=20,n=8)
  for i in [-1,1]:tube(path+[i*3.31,.76,.56],.26,hide,'suede',steps=19,n=6)
  clipper((side*14.78,43.5,16.54),3.74)
  for i in [-1,1]:
   stitch((side*14.78+2.5*i,34,17.43),(side*14.78+2.5*i,40.39,16.93),trim,.096,7)
  for y in [30,34,38]:
   inset((side*14.47,y,17.96),(3.22,1.14,.53),olive2,'cloth')
 # Separate carrier and offset equipment. Compact first aid bag, radio and gloves clip.
 for j in range(3):satchel(((j-1)*9,19,20.5),4.12,7.64,3.62)
 satchel((-18.98,15.2,10.61),4.93,7.,4.5)
 patch((-18.98,15.1,16.79),3.31,3.3,1)
 inset((18.9,25.92,11.2),(3.25,9.62,3.5),lining,'suede')
 for i in range(5):inset((18.9,26+i*1.1,14.81),(2.55,.23,.29),steel,'steel',n=8)
 tube([(18,34,11),(18,38,11),(19.1,46,10)],[.85,.57,.32],lining,'suede')
 tube([(17.4,36,12.1),(15,33.2,22.56),(9.4,37,21.44),(10,49,18),(13,55,10)],.43,lining,'suede',steps=32)
 # Waist.
 profile([(-3,19,13,0,.2),(-2,20,14,0,.2),(3,20.42,14.4,0,.2),(4,18,13,0,.2)],hide,'suede',p=.68)
 for y in [-1.62,3.1]:band((0,y,.21),20.47,14.4,.2,straw,'cloth',.68)
 clipper((0,.7,15.11),4.5)
 for i in [-1,1]:
  for x in [7,12,16]:inset((x*i,1,14.39-.18*(x-7)),(.92,3.36,.58),shadow,'cloth')
  satchel((i*18,2,8.3),3.88,5,3.2)
 # Shaped waterproof day pack, offset roll, cargo straps, grab loop, zip teeth.
 inset((0,32,-17.3),(17.78,21.22,7.71),tape,'cloth',n=36)
 ell((0,33,-23.03),(16.7,18.59,6.72),olive2,'field',n=36,p=.44)
 for j in [-1,1]:
  satchel((j*18,28,-18),4.34,10,4.54,-1)
  tube([(j*11,52,-20),(j*11,48,-27),(j*11,37,-30),(j*10,21,-30),(j*9,13,-23)],1.66,web,'cloth',steps=24,stretch=(1,.45))
  clipper((j*10.85,31,-30.01),2.47,-1)
  stitch((j*15.48,23,-27.68),(j*15.48,42,-27.68),straw,.14,16)
 satchel((0,18.42,-27.07),8.66,5.42,3.8,-1)
 patch((0,39,-29.72),6.6,3.52,0,-1)
 tube([(-6,51,-18),(-5,56,-20),(5,56,-20),(6,51,-18)],1.11,hide,'suede',steps=16)
 if pig:
  tube([(-16,41,-18),(-18,67,-20),(-18.2,74,-21)],[.83,.33,.17],lining,'suede')
  for j in [27,30,33]:inset((0,j,-29.77),(6.9,.59,.31),web,'cloth')
 else:
  tube([(-18,49,-24),(18,49,-24)],4.34,field,'field',n=26)
  for k in [-1,1]:
   tube([(k*11,49,-24),(k*14,49,-24)],4.5,hide,'suede',n=24)
   ell((k*18,49,-24),(.45,4.34,4.34),field,'cloth',n=22)
 done(name+'_body')


def legs(pig):
 colors(pig)
 # Independent left/right trousers with cargo pocket on the outside and crotch clearance.
 for side in [-1,1]:
  letter='l' if side<0 else 'r'
  textile([(-47,.5,.5,0,1,.12),(-44,6.1,6.65,0,1,.31),(-40,8.5,8.7,0,0,.77),(-36,8.18,9.2,0,-.21,.96),(-31,8.37,9.55,0,-.5,.84),(-24,9.26,10.74,0,-.6,.41),(-20,9.72,11.78,0,-.66,.42),(-12,10.14,12.46,0,-.41,.23),(-5,10.4,12.64,0,.1,.42),(0,10.11,12.42,0,.32,.36),(5,8.22,9.43,0,.31,.3),(7,.24,.41,0,0,.34)],field,.075,.86,46,5,side)
  # Side seams, box pleat, snap flap and a retaining strap.
  for sign in [-1,1]:
   tube([(sign*8.16,-37,-.5),(sign*9.3,-24,-.7),(sign*10.4,-13,-.6),(sign*10.31,-5,.1)],.27,shadow,'cloth',steps=18,n=6)
  ell((side*9.41,-17,2.26),(3.31,8.32,7.94),field,'field',n=24,p=.32)
  inset((side*12.32,-18.52,2.4),(.74,6.36,1.47),olive2,'cloth')
  inset((side*12.44,-12.4,2.31),(.93,2.98,8.14),web,'cloth')
  for j in [-1,1]:
   z=2.41+5.11*j
   ell((side*13.4,-13.26,z),(.19,.62,.62),lining,'steel',n=12)
   stitch((side*12.83,-15.59,z),(side*12.83,-23.78,z),straw,.1,9)
  band((0,-32,0),8.82,9.91,.87,shadow)
  done(name+'_leg_'+letter)
 # The upper edge of the shin rotates under the knee guard.
 textile([(-38,3,3,0,0,.25),(-33,6.1,6.66,0,-1,.47),(-28,6.66,7.46,0,-1,.53),(-25,7.16,8.6,0,-1,.79),(-21,7.61,9.29,0,-.95,.93),(-15,8.43,9.45,0,-1.21,.75),(-9,8.31,9,0,-.61,.81),(-3,8.31,8.32,0,0,.53),(3,7.78,7.76,0,0,.52),(7,2,2,0,0,.35)],field,.078,.91,44,5,2)
 profile([(-12,8,9,0,-1),(-11.6,8.85,9.78,0,-1),(-9.1,8.9,9.82,0,-1),(-8.6,8,9,0,-1)],tape,'cloth',p=.84)
 ell((0,-2.2,6.84),(7.81,10.36,3.34),shadow,'suede',n=28,p=.59)
 ell((0,-2.36,8.85),(6.79,8.54,2.23),'363a35','suede',n=24,p=.58)
 for j in range(3):
  y=-5.8+j*2.64
  tube([(-5.2,y,10.55),(0,y-.85,11.18),(5.2,y,10.55)],.45,steel,'suede',n=8,steps=10)
 for x in [-4.83,4.83]:
  for y in [-8.03,3.08]:stud((x,y,10.39),.47)
 done(name+'_shin')
 # Ankle to sole = 8 cm. Layered heel, toe bumper, leather gaiter, tongue, laces.
 profile([(-6.14,7.53,15.1,0,6.6),(-4.42,7.64,15.6,0,6.5),(-1.3,7.57,15.14,0,6.7),(1.54,7.51,13.72,0,6.42),(4.82,7.08,9.82,0,2.67),(8.68,6.61,7.76,0,.21),(13.7,7.31,8.08,0,-.5),(16.17,7.31,8.16,0,-.51),(17.71,6.21,7.6,0,-.66)],hide,'suede',n=44,p=.76,fold=.024)
 profile([(-7.3,7.33,15.48,0,6.9),(-6.6,8.21,16.37,0,6.79),(-4.81,8.16,16.56,0,6.64),(-3.46,7.93,16.1,0,6.64)],sole,'suede',n=48,p=.71)
 band((0,-3.62,6.61),7.94,16.11,.29,shadow,'suede',.71)
 for k in range(9):
  for side in [-1,1]:inset((side*3.91,-7.04,-7.1+k*3.44),(3.56,.91,1.44),lining,'suede',(0,side*13,0),10)
 ell((0,-1.44,16),(7.23,3.94,6.23),'423c34','suede',n=22,p=.71)
 inset((0,7.18,8.67),(3.75,8.72,1.37),shadow,'cloth',(16,0,0))
 band((0,15.87,-.51),7.08,8.29,.99,lining,'suede')
 for side in [-1,1]:
  tube([(side*7.7,-3,-4),(side*7.64,1,2.42),(side*5.58,4.34,9.8),(side*3.6,10.92,7.67),(side*4.1,15.28,6.9)],.24,straw,'cloth',steps=18,n=6)
  for j in range(6):
   y=2+j*2.28;z=11.61-3.7*(j/5)**.62
   stud((side*3.7,y,z),.65)
   tube([(side*3.7,y,z+.46),(0,y+1.09,12.83-j*.65),(-side*3.7,y+2.28,z-.28)],.32,'998567','cloth',steps=7,n=7)
 done(name+'_boot')
def sleeve(start,end,r0,r1,phase):
 start,end=np.array(start),np.array(end)
 direction=unit(end-start)
 u=unit(np.cross(direction,[0,0,1]))
 b=np.cross(u,direction)
 theta=np.arange(44)[None,:,None]*2*pi/44
 q=np.linspace(0,1,54)[:,None,None]
 fold=sin(25*q+sin(theta*2+phase)*1.97+sin(theta+q*7))
 wave=.60*fold+.32*sin(42*q+cos(theta*3)*2.1)+.23*cos(7*theta+7*q)
 rad=(1.-q)*r0+q*r1+1.26*sin(pi*q)+wave*(.35+q*.53)
 v=start+(end-start)*q+(u*cos(theta)+b*sin(theta))*rad
 color=rgb(field)[None,:]*(.94+.058*wave.reshape(-1,1))
 surface(v,color,'field')
 for i in [4,26]:
  tube(v[:,i,:],.13,shadow,'cloth',n=5)
 for gap,w,r,c in [(7,3,r1+.82,olive2),(4,3.5,r1+.55,tape),(1,3,r1,lining)]:
  tube([end-direction*gap,end-direction*(gap-w)],r,c,'suede' if gap==1 else 'cloth',n=30)
def armset(pig):
 colors(pig)
 for side in [-1,1]:
  x=side
  elbow=(x*30,22,2 if x>0 else 15)
  # Shoulder seam follows the upper arm. Forearms converge onto the grips.
  textile([(14,.3,.5,x*30,elbow[2],.16),(17,6.84,7,x*30,elbow[2],.71),(21,8.48,8.74,x*30,elbow[2],.86),(26,8.54,8.72,x*29.31,elbow[2]*.82,.93),(32,8.22,9.16,x*28.61,elbow[2]*.68,.82),(39,8.87,10.2,x*27.54,elbow[2]*.42,.49),(46,9.65,10.61,x*25.56,elbow[2]*.23,.45),(51,9.62,10.4,x*23.66,1.4,.39),(55,8.31,8,x*22.83,1,.33),(57,4.51,5,x*22,1,.29),(57.7,.4,.4,x*22,1,.2)],field,.079,.94,44,5,x)
  ell((x*32.19,22,elbow[2]-5.01),(7.37,8.2,4.23),olive2,'suede',n=22,p=.62)
  ell((x*32.9,41,elbow[2]*.45+4.18),(1.97,7.66,6.54),shadow,'cloth',rot=(0,-x*37,x*10),n=20,p=.42)
  for k in range(2):
   tube([(x*31.78,44-3*k,elbow[2]*.45+9.26),(x*35,42-3*k,elbow[2]*.45+5.16),(x*37.19,44-3*k,elbow[2]*.45+.53)],.67,accent,'trim',n=8)
  wrist=world_pt((8,-13,-7) if x>0 else (-8,-10,39))
  sleeve(elbow,wrist,8.37,5.33,side)
 done(name+'_sleeves')
# Match the weapon transform in models.gd. Godot uses -Z forward.
rotation=Rotation.from_euler('y',-1.03).as_matrix()
def world_pt(pt):return rotation@(np.array(pt)*.78)+np.array([14.5,36.,27.])


def finger(path,thick,thumb=False):
 # Taper across three rounded joints. Wrap the base with a rolled glove hem.
 path=np.array(path)
 u=np.linspace(0,1,len(path))
 curve=CubicSpline(u,path)
 q=np.linspace(0,1,46)
 pts=curve(q)
 r=np.interp(q,[0,.18,.34,.45,.57,.72,.79,.91,.96,1],[1.16,1.08,1.03,1.07,.87,.86,.92,.84,.61,.025])*thick
 # Sculpt paired skin creases on either side of the joints.
 folds=sum(exp(-((q-c)/.015)**2) for c in (.486,.521,.727,.758))
 r*=1.-.071*folds
 tint=.08+.13*exp(-((q-.52)/.13)**2)+.1*exp(-((q-.76)/.08)**2)
 joint=paint(skin,'a34930' if name=='pig' else '957046',tint)
 joint*=(1.-.14*folds)[:,None]
 tube(pts,r,np.repeat(joint,18,axis=0),'skin',n=18)
 tube(pts[:16],r[:16]+.162,hide,'suede',n=16)
 tube(pts[13:18],r[13:18]+.218,lining,'suede',n=16)
 tube(pts[15:17],r[15:17]+.254,web,'cloth',n=16)
 # Nail follows the distal phalanx and faces out of the curved grip.
 d=unit(curve(.89,1))
 normal=-unit(curve(.77,2)-np.dot(curve(.77,2),d)*d)
 tangent=unit(np.cross(normal,d))
 theta=np.arange(18)*2*pi/18
 alpha=np.linspace(-1.568,1.568,10)[:,None]
 cap=(curve(.865)+normal*thick*.79)+thick*(cos(alpha)[:,:,None]*(.58*sin(theta)[None,:,None]*tangent+.75*cos(theta)[None,:,None]*d)+sin(alpha)[:,:,None]*.15*normal)
 surface(cap,nail,'bone')
def hands(pig):
 colors(pig)
 # Right palm, index alongside receiver, middle, ring, little and opposing thumb.
 ell((6.7,-11.7,-3.53),(4.09,6.67,6.94),hide,'suede',rot=(16,-12,-6),p=.74,n=32)
 ell((8.73,-10.83,-3.26),(2.68,5.24,5.43),tape,'cloth',rot=(14,-10,-8),p=.67,n=28)
 for j in range(3):
  y=-10.07-j*2.83
  z=1.64-j*.87
  finger([(7.56,y,-2.42),(6.04,y+.2,z+1.4),(3.42,y-.17,z+2.54),(-.94,y-.36,z+2.51),(-3.43,y-.55,z+.74),(-4.1,y-.76,z-1.17)],1.46-j*.123)
  ell((9.64,y,-.27),(1.42,1.11,1.72),lining,'suede',n=14,p=.73)
 finger([(7.03,-7.76,-1.8),(7.11,-6.87,3.06),(6.66,-5.06,7.26),(6.53,-4.87,10.5),(6.11,-5.07,13.71)],1.39)
 finger([(6.71,-9.42,-7.04),(4.78,-8.32,-7.79),(.79,-8.17,-7.18),(-3.7,-8.21,-5.15),(-5.01,-8.67,-1.53)],1.79,True)
 tube([(5.71,-16,-7.26),(9.38,-15.71,-8.15),(11.32,-11.2,-6.33),(10.16,-6.57,-4.16)],.21,straw,'cloth',steps=18,n=6)
 # Supporting left hand. Contoured palm runs lengthwise below the handguard.
 ell((-3.57,-7.95,43.97),(6.86,4.03,8.51),hide,'suede',rot=(4,-18,-7),p=.72,n=36)
 ell((-7.46,-7.86,43.09),(4.41,4.37,6.45),tape,'suede',rot=(2,-21,-15),p=.77,n=32)
 ell((-3.14,-10.84,44.34),(5.83,1.74,6.02),olive2,'cloth',rot=(3,-18,0),p=.58,n=22)
 for j in range(4):
  z=39.55+j*3.04
  s=[1.21,-.12,-.6,.01][j]
  finger([(-3,-9.6,z),(1.67,-9.33,z+.28),(5.31,-6.81,z+.39),(6.76,-3.32,z+.56),(6.32,.76-s,z+.63),(5.02,3.54-s,z+.37)],[1.24,1.44,1.51,1.4][j])
  ell((.75,-10.94,z), (2.74,1.13,1.24),shadow,'suede',rot=(0,0,14),p=.57,n=16)
 finger([(-8.21,-7.94,39.29),(-8.56,-4.88,41.69),(-7.71,-1.99,44.95),(-6.82,.03,48.61),(-5.84,.61,52.18)],1.87,True)
 for j in range(3):
  pts=[(-10.68,-8.63+j*.28,38.9+j*2.18),(-11.56,-6.59+j*.89,40.81+j*1.91),(-10.28,-4.29+j*.72,42+j*1.76)]
  tube(pts,.34,shadow,'suede',steps=8,n=9)
 tube([(-8.6,-11.35,39.5),(-10.61,-9.57,42.4),(-10.72,-6.08,45.8),(-9.09,-4.33,46.53)],.18,straw,'cloth',steps=16,n=6)
 for side in [-1,1]:
  end=np.array((8,-13,-7) if side>0 else (-8,-10,39))
  start=np.array((30,-44,-24) if side>0 else (-39,-48,12))
  d=unit(end-start)
  tube([end-d*3.8,end,end+d*3.7],[6.16,6.49,5.16],hide,'suede',n=28)
  tube([end-d*3,end-d*.67],6.59,lining,'suede',n=30)
  tube([end-d*1.45,end-d*1.06],6.67,web,'cloth',n=30)
 # Third person uses identical hands fitted directly to the weapon frame.
 saved=parts.copy()
 done(name+'_grip')
 parts.update(saved)
 sleeve((-39,-48,12),(-8,-10,39),12.14,6.59,.1)
 sleeve((30,-44,-24),(8,-13,-7),12.61,6.52,1.8)
 # Hook-and-loop closure, reinforcement piping and stitched edge at the cuff.
 a=np.array([-8.,-10.,39.])
 d=unit(a-[-39.,-48.,12.])
 cross=unit(np.cross(d,[0,0,1]))
 normal=unit(np.cross(d,cross))
 for i in [0,1]:
  angle=np.linspace(-2.4,1.71,30)
  sew((a-d*(2.43+i*3.75))+(cos(angle)[:,None]*cross+sin(angle)[:,None]*normal)*7.14,.139,straw)
 done(name+'_hands')
if __name__=='__main__':
 for pig in (False,True):
  body(pig);legs(pig);armset(pig);hands(pig)

