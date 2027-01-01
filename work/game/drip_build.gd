extends RefCounted

# Dripton architectural shell. Positive Z faces the shopfront. Slab cutouts,
# railings, lower doors and the two ground doors share a single coordinate
# convention with the authoritative walking surface and route planner.
const PLINTH = "cement:8a8880"
const LIME = "cement:ded8c5"
const PIPE = "metal:465259"
const OAK = "wood:664e3a"
const LIGHT = "glow:ffcd88"
const INK = "1d2c32"
const BOX = "metal:697478"
const PAINT = ["788350","62596e","4e726e","983c22","315157","315b76","9e3d2b","36526c"]
const SKIN = ["e0cca4","b1afaa","d3cfc2","c67658","aaa397","cfb5a3","e8cca4","b4bcbc"]
const RIDGE = ["726257","585967","597572","724d42","55564b","894d3d","a65944","51606d"]
const PITCH = [.45,.55,.29,.21,.40,.38,.33,.21]

var geo
var origin:Vector3
var x:float
var z:float
var ward:int
var id:int
var key:int
var hall:bool
var tall:float
var coat:String
var cap:String
var enamel:String

func build(g,b):
 geo=g
 origin=b.pos
 x=b.hw
 z=b.hd
 ward=b.ward
 id=b.index
 key=ward*12+id
 hall=b.hero
 tall=3.9+.38*((id*7+ward*3)%5)
 if hall:tall=6.8+.55*(ward%3)
 if ward==3:tall+=1.2
 enamel="metal:"+PAINT[ward]
 var texture="wall:" if (id+ward)%3 or ward in [3,5] else "wall2:"
 var tint=SKIN[ward]
 if id%4==3:tint="d9c8b8"
 if id%4==1:tint="b3aca0"
 coat=texture+tint
 if ward==0 and id in [2,7,9]:coat="wood:967358"
 if ward==3 and id in [1,6,9]:coat="metal:917e6e"
 cap=("metal:" if ward in [2,3,7] else "roof:")+RIDGE[ward]
 _lower(b.get("link",false))
 _stairs()
 for side in [-1,1]:
  _front(side,b.title)
  _flank(side)
 _inside()
 _roof()
 if hall:_landmark()
 geo=null

func _put(a,y,d,w,h,l,material,solid=true,rot=Vector3.ZERO):
 geo.box(origin+Vector3(a,y,d),Vector3(w,h,l),material,solid,rot)

func _note(text,a,y,d,angle=0.,size=.006):
 geo.label(text,origin+Vector3(a,y,d),angle,size)

# Unlike the exterior streets, each site has a two-sided undercroft. Linked
# basements have a clear 2.6 m opening aligned with the independent tunnels.
func _lower(link):
 var masonry="wall2:888784" if ward%2 else "wall:9c948c"
 # A quarter-metre slab puts the AABB top exactly at float32(-3.2).
 _put(0,-3.325,0,x*2,.25,z*2,PLINTH)
 for side in [-1,1]:
  _put((x-.15)*side,-1.6,0,.3,3.2,z*2,masonry)
  _put((x-.276)*side,-2.9,0,.12,.6,z*2-.5,PLINTH,false)
  _put((x-3.2)*side,-.44,0,.11,.13,z*2-.3,PIPE,false)
  _put((x-3.2)*side,-.60,0,.09,.08,z*2-.3,enamel,false)
  for d in [-z*.68,0.,z*.68]:
   _put((x-3.2)*side,-.42,d,.23,.49,.08,BOX,false)
  _put(0,-.23,side*z*.63,x*2-.55,.22,.26,PIPE,false)
  _put(0,-.37,side*z*.63,2.1,.12,.3,BOX,false)
  _put(0,-.446,side*z*.63,1.88,.043,.19,LIGHT,false)
 _put(0,-1.6,-z+.15,2*x,3.2,.3,masonry)
 if link:
  _put((1.7-x)*.5,-1.6,z-.15,x+1.7,3.2,.3,masonry)
  _put((4.3+x)*.5,-1.6,z-.15,x-4.3,3.2,.3,masonry)
  _put(3,-.38,z-.15,2.6,.76,.3,masonry)
  _put(3,-.49,z-.34,3.1,.54,.13,enamel,false)
  _note("SERVICE   /   B1",3,-.49,z-.419,PI,.0055)
  for side in [-1,1]:
   _put(3+side*1.39,-1.98,z-.32,.14,2.43,.14,BOX,false)
 else:
  _put(0,-1.6,z-.15,x*2,3.2,.3,masonry)
 # A wall lamp and high-contrast stair marker are visible from the west bay.
 _put(-x+1.6,-1.57,-z+.32,2.12,.68,.1,enamel,false)
 _note("B1    /    %02d" % (id+1),-x+1.6,-1.57,-z+.385,0.,.007)
 _put(-x+1.6,-1.10,-z+.4,.85,.1,.19,LIGHT,false)
 _put(x-.44,-1.55,-z*.36,.28,3.1,.45,PLINTH)
 _put(x-.44,-1.55,z*.36,.28,3.1,.45,PLINTH)

func _stairs():
 var floor_mat="wood:a68e6c" if ward in [0,1,4,5] and id!=6 else "cement:b2aaa0"
 var a=-x+1.6
 # The slab ends slightly behind the top lip for the walking capsule.
 _put(1.35,-.1,0,2*x-2.7,.2,2*z,floor_mat)
 _put(-x+.25,-.1,0,.5,.2,2*z,floor_mat)
 _put(a,-.1,-(z+3)*.5,2.2,.2,z-3,floor_mat)
 _put(a,-.1,(z+3.56)*.5,2.2,.2,z-3.56,floor_mat)
 _put(a,-.1,3.28,2.2,.2,.56,floor_mat,false)
 # Thirty-centimetre treads. Collision below the stair bed guards against
 # shots crossing the staircase without snagging players walking its slope.
 for i in 20:
  var y=-3.2+(i+1)*.16
  var d=-2.85+i*.3
  _put(a,y-.108,d,2.2,.216,.3,PLINTH,false)
  _put(a,y-.012,d-.124,2.19,.028,.052,"metal:b8a364" if i%5==4 else BOX,false)
 for i in range(1,6):
  var h=.5333333*i-.33
  _put(a,-3.2+h*.5,-2.5+i,2.2,h,1.,PLINTH)
 _put(a,-1.77,3.09,2.2,2.86,.18,PLINTH)
 _put(a+1.18,-1.12,0,.16,4.16,6.24,PLINTH)
 _put(a-1.18,-1.6,0,.16,3.2,6.24,PLINTH)
 _put(a,.48,-3.09,2.2,.96,.18,PLINTH)
 _put(a+1.18,.96,0,.115,.108,6.36,PIPE,false)
 _put(a,.96,-3.09,2.35,.108,.12,PIPE,false)
 for d in [-3.09,-1.05,1.05,3.09]:
  _put(a+1.18,.78,d,.093,.46,.093,PIPE,false)
 _put(a-1.04,.78,-3.09,.093,.46,.093,PIPE,false)
 _put(a-1.,-.64,0,.083,.085,6.8,BOX,false,Vector3(-atan(3.2/6.),0,0))
 _put(a+1.18,.45,2.5,.24,.32,.34,LIGHT,false)
 _put(a+1.18,.18,2.5,.28,.18,.38,PIPE,false)
 _put(a+1.18,.65,2.5,.28,.085,.38,PIPE,false)
 _put(a,.009,3.4,2.18,.017,.1,"cfad55",false)

# Front and rear doors stay centered for quick, readable routes. Windows
# beside both openings are real sight lines with masonry above and below.
func _front(side,title):
 var d=(z-.15)*side
 var rim=side*(z+.01)
 var sill=1.04 if ward not in [2,3,6] else .87
 var top=2.82 if !hall else 3.68
 var wide=3.15 if ward in [2,3,6,7] else 2.
 if hall:wide+=1.25
 _put(0,(2.54+tall)*.5,d,2.6,tall-2.54,.3,coat)
 for sign_x in [-1,1]:
  var width=x-1.3
  var a=(x+1.3)*.5*sign_x
  _put(a,sill*.5,d,width,sill,.3,coat)
  _put(a,(tall+top)*.5,d,width,tall-top,.3,coat)
  var post=(width-wide)*.5
  for j in [-1,1]:
   var l=a+j*(wide+post)*.5
   _put(l,(top+sill)*.5,d,post,top-sill,.3,coat)
   _put(a+j*(wide*.5+.046),(top+sill)*.5,d,.10,top-sill,.386,OAK,false)
  _put(a,top+.06,d,wide+.38,.125,.39,OAK,false)
  _put(a,sill-.04,d,wide+.42,.12,.57,LIME,false)
  _put(a,.235,d,width,.47,.39,PLINTH,false)
  _put(a,top-.38,d,wide,.08,.12,PIPE)
  if wide>3.:
   for j in [-1,1]:_put(a+wide*j*.205,(top+sill)*.5,d,.075,top-sill,.11,PIPE)
  elif (id+ward)%3==0:
   for j in [-1,1]:
    var s=a+(wide*.5+.55)*j
    _put(s,(sill+top)*.5,rim,.8,top-sill,.106,enamel,false)
    for h in [sill+.22,top-.23]:_put(s,h,rim+.07*side,.74,.08,.066,PIPE,false)
  _put(1.42*sign_x,1.32,d,.24,2.64,.43,enamel,false)
  _put((x-.17)*sign_x,tall*.5,d,.38,tall,.39,PLINTH,false)
  _put((x-.43)*sign_x,tall*.5,rim+.094*side,.14,tall,.14,PIPE,false)
  if side==1:
   for h in [.42,2.87]:_put((x-.43)*sign_x,h,rim+.081,.19,.074,.22,BOX,false)
   _put(sign_x*1.74,2.16,rim+.17,.17,.42,.21,PIPE,false)
   _put(sign_x*1.74,2.17,rim+.24,.131,.29,.17,LIGHT,false)
  if hall:
   _put(a,top+.32,rim,wide+.7,.27,.38,LIME,false)
   _put(a,top+.72,d,wide*.8,.44,.38,PIPE,false)
   for j in [-1,0,1]:_put(a+j*wide*.255,top+.72,d,wide*.235,.3,.392,LIGHT if side==1 else BOX,false)
 _put(0,2.59,d,3.09,.16,.48,OAK,false)
 if side==1:
  _put(0,2.993,z+.052,5.89,.68,.135,enamel,false)
  _put(0,2.693,z+.119,5.72,.024,.039,LIME,false)
  _put(0,3.287,z+.119,5.72,.024,.039,LIME,false)
  var copy="%02d   %s" % [id+1,title.to_upper()]
  _note(copy,0,3.005,z+.135,0.,minf(.0069,.133/copy.length()))
  if ward==6:
   for j in 15:
    var shade="b24e37" if j%2 else "eddbac"
    _put((j-7)*.41,3.73,z+1.,.411,.088,2.29,shade,false,Vector3(.23,0,0))
    _put((j-7)*.41,3.36,z+2.11,.411,.25,.1,shade,false)
  elif ward in [3,7] or hall:
   _put(0,3.70,z+1.,x*1.54,.165,2.35,cap,false,Vector3(.093,0,0))
   for j in [-1,1]:
    _put(x*.69*j,3.13,z+.76,.14,.13,2.,PIPE,false,Vector3(-.51,0,0))
    _put(x*.69*j,3.51,z+1.05,.157,.152,2.27,PIPE,false)
  else:
   _put(0,3.52,z+.51,6.18,.125,1.62,cap,false,Vector3(.166,0,0))
 else:
  _put(0,2.946,-z-.035,1.45,.52,.11,enamel,false)
  _note("%02d · %02d" % [ward+1,id+1],0,2.943,-z-.105,PI,.0056)
  _put(0,3.27,-z-.37,2.99,.096,1.08,PIPE,false,Vector3(-.18,0,0))

func _flank(side):
 var at=(x-.15)*side
 var framing=OAK if ward in [0,4,5] else PIPE
 _put(at,tall*.5,0,.30,tall,z*2-.6,coat)
 _put(at,.23,0,.41,.46,z*2,PLINTH,false)
 _put(at,tall-.12,0,.48,.24,z*2,framing,false)
 var count=5 if hall or ward==3 else 3
 for i in count:
  var d=lerpf(-z*.72,z*.72,float(i)/(count-1))
  if ward==4 and id==0 and side==1 and absf(d)<3.7:continue
  var at_y=tall*.59
  _put(side*(x+.06),at_y,d,.15,2.25,1.67,framing,false)
  _put(side*(x+.14),at_y,d,.028,1.97,1.44,enamel if ward==5 else "27343c",false)
  _put(side*(x+.175),at_y+.33,d,.074,.1,1.51,LIME,false)
  _put(side*(x+.175),at_y,d,.074,2.,.089,LIME,false)
  _put(side*(x+.145),at_y-1.12,d,.388,.144,1.98,PLINTH,false)
  if ward in [0,3,4,7] or hall:
   _put(side*(x+.07),tall*.5,d+1.33,.19,tall,.22,framing,false)
   _put(side*(x-.316),tall*.5,d+1.33,.11,tall,.22,framing,false)

func _inside():
 var cut=clampf(x*.43,3.,4.8)
 var h=2.8 if hall else 2.45
 # A break in the return wall on alternating plans makes a second route.
 var gap=2.42 if key%3==1 else .29
 var room="wood:89634c" if ward in [0,4,5] else "wall2:c9c2b2"
 if !hall:
  _put((x-gap+cut)*.5,h*.5,0,x-gap-cut,h,.18,room)
  _put((x+cut)*.5,(tall+h)*.5,0,x-cut,tall-h,.18,room)
  _put((x-gap+cut)*.5,.166,0,x-gap-cut,.331,.248,PIPE,false)
  _put(cut,h*.5,0,.17,h,.24,OAK,false)
 else:
  for s in [-1,1]:
   _put((x+cut-.29)*.5,1.98*s+2.09,0,x-cut-.29,.21,.34,PLINTH if s<0 else PIPE,s>0)
   _put((x+cut-.29)*.5+s*(x-cut-1.)*.5,2.,0,.34,4.,.34,PLINTH)
 for d in [-z*.57,0.,z*.57]:
  _put(0,tall-.21,d,2*x-.6,.32,.24,PIPE if ward in [3,7] else OAK,false)
  _put(0,tall-.483,d,2.85,.19,.39,PIPE,false)
  _put(0,tall-.59,d,2.56,.058,.24,LIGHT,false)

func _roof():
 _put(0,tall+.09,0,x*2+.31,.18,z*2+.31,PLINTH)
 _put(0,tall-.084,0,x*2+.39,.16,z*2+.39,PIPE,false)
 if hall or (ward in [2,3,7] and id%3!=0):
  # Parapets with an oxidised flashing cap. Workshop roof monitors are
  # stepped rather than sloped to keep the glazed clerestories distinct.
  for s in [-1,1]:
   _put(0,tall+.51,s*z,x*2+.19,.67,.23,coat)
   _put(0,tall+.89,s*z,x*2+.39,.095,.36,cap,false)
   _put(s*x,tall+.51,0,.23,.67,z*2,coat)
   _put(s*x,tall+.89,0,.36,.095,z*2,cap,false)
  if !hall:
   _put(-x*.56,tall+.78,-z*.43,3.2,1.22,2.22,BOX)
   for i in 3:_put(-x*.56,tall+.5+.28*i,-z*.43+1.129,2.76,.106,.074,INK,false)
   _put(x*.46,tall+1.,z*.34,.81,1.65,.81,PIPE)
   _put(x*.46,tall+1.86,z*.34,1.1,.17,1.1,PLINTH,false)
 else:
  var pitch=PITCH[ward]+(id%3-1)*.052
  var rise=z*tan(pitch)
  _put(0,tall+rise+.32,0,x*2+1.38,.24,.38,cap,false)
  for s in [-1,1]:
   _put(0,tall+rise*.5+.16,s*z*.5,x*2+1.25,.19,(z+1.2)/cos(pitch),cap,false,Vector3(pitch*s,0,0))
   _put(0,tall-.16,(z+.9)*s,x*2+1.36,.21,.21,PIPE,false)
   _put(0,tall-.06,(z+.83)*s,x*2+1.22,.25,.11,OAK,false)
  # Gable courses double as a stepped drone hull beneath the roof panels.
  for i in 10:
   _put(0,tall+.18+rise*(i+.5)*.1,0,x*2-.14,rise*.1,2*z*(1.-(i+.5)*.1),coat)
  for s in [-1,1]:
   _put(x*s,tall+.18+rise*.5,0,.19,rise, .22,OAK,false)
   for j in [-1,1]:
    _put(x*s,tall+.165+rise*.5,j*z*.5,.21,.38,(z+.6)/cos(pitch),OAK,false,Vector3(pitch*j,0,0))
  var a=x*.59*(1 if key%2 else -1)
  _put(a,tall+rise+.25,z*.22,.91,rise*.55+2.17,.86,coat)
  _put(a,tall+rise*1.275+1.31,z*.22,1.12,.21,1.09,PLINTH,false)
  _put(a,tall+rise*1.275+1.615,z*.22,.64,.47,.59,PIPE,false)

func _clock(a,y,d,scale):
 _put(a,y,d,2.35*scale,2.35*scale,.16,PIPE,false)
 _put(a,y,d+.1,2.14*scale,2.14*scale,.07,LIGHT,false)
 for j in 12:
  var t=j*PI/6.
  _put(a+sin(t)*.9*scale,y+cos(t)*.9*scale,d+.15,.066*scale,.21*scale,.038,INK,false,Vector3(0,0,-t))
 _put(a-.264*scale,y+.177*scale,d+.18,.76*scale,.088*scale,.039,INK,false,Vector3(0,0,-.59))
 _put(a+.211*scale,y+.246*scale,d+.215,.086*scale,.95*scale,.039,INK,false,Vector3(0,0,-.735))

func _stacks(n,height):
 for i in n:
  var a=(i-(n-1)*.5)*3.7
  var h=height-i*.95
  _put(a,tall+h*.5,-z*.36,1.65,h,1.65,"wall:b4664e")
  for j in 4:
   _put(a,tall+h*(1.-j*.18),-z*.36,1.84,.36,1.84,PLINTH,false)
  _put(a,tall+h*.95,-z*.36,1.67,1.05,1.67,LIME,false)

func _lanterns(n):
 for i in n:
  var a=(i-(n-1)*.5)*4.4
  _put(a,tall+1.,0,3.9,1.62,z*1.61,PIPE)
  _put(a,tall+1.51,.81*z,3.76,1.,.19,"789692",false)
  _put(a,tall+1.94,0,4.24,.18,z*1.68,cap,false,Vector3(0,0,.19))
  for j in [-1,0,1]:_put(a+j*1.087,tall+1.61,.826*z,.096,1.28,.11,PIPE,false)

func _wheel():
 var a=x+.92
 _put(a,3.77,0,1.49,5.35,5.35,OAK)
 _put(a,3.77,0,2.12,.73,.73,PIPE,false)
 for i in 20:
  var angle=TAU*i/20.
  var y=3.77+sin(angle)*3.46
  var d=cos(angle)*3.46
  _put(a,y,d,1.55,.178,.69,OAK,false,Vector3(-angle,0,0))
  _put(a+.745,y,d,.13,1.171,.23,PIPE,false,Vector3(-angle,0,0))
  if i%2==0:_put(a+.84,3.77+sin(angle)*1.71,cos(angle)*1.71,.18,.21,3.4,"wood:c39969",false,Vector3(-angle,0,0))

func _landmark():
 match key:
  0:
   for a in [-3.,3.]:
    _put(a,tall+2.2,0,3.6,4.38,4.5,"wood:907050")
    _put(a,tall+4.48,0,4.2,.29,5.01,cap,false)
    for j in 6:_put(a,tall+2.17+j*.29,2.32,3.14,.14,.26,OAK,false)
  6,30,42,66,72,90:
   _lanterns(3 if key in [6,72,42] else 2)
  12:
   _put(0,tall+4.1,0,5.,8.2,5.,coat)
   for s in [-1,1]:
    for k in [-1,1]:_put(2.14*s,tall+10.,2.14*k,.6,3.84,.6,LIME)
   _put(0,tall+8.22,0,5.89,.41,5.89,PLINTH)
   _put(0,tall+11.82,0,5.81,.43,5.81,PLINTH)
   _clock(0,tall+5.5,2.53,1.49)
   _put(0,tall+10.56,0,1.08,2.28,1.08,"metal:af8747")
   _put(0,tall+9.54,0,1.62,.42,1.62,"metal:af8747")
   for i in 16:
    var w=5.78-i*.35
    _put(0,tall+12.32+i*.56,0,w,.58,w,"metal:476a60")
   _put(0,tall+21.,0,.19,2.2,.19,BOX)
  18,84:
   _put(0,tall+2.24,z-2.,4.26,4.52,4.3,coat)
   _put(0,tall+4.6,z-2.,4.99,.24,4.78,cap)
   _clock(0,tall+2.41,z+.19,1.47)
  24:
   for s in [-1,1]:
    for j in 3:
     var a=s*(3.14+j*2.94)
     _put(a,tall*.5,z+.66,.66,tall,.75,LIME)
     for y in [.4,tall-.4]:_put(a,y,z+.66,.99,.74,1.,PLINTH,false)
   for i in 10:
    var w=2.*x*(1.-i*.098)
    _put(0,tall+1.+i*.37,z-.69,w,.38,2.08,LIME)
   _put(0,tall+1.,0,x*1.62,1.93,z*1.72,cap)
  36:_stacks(3,18.)
  48:
   _wheel()
   _lanterns(2)
  54:
   for s in [-1,1]:
    for j in [-1,1]:_put(2.24*s,tall+3.7,2.24*j,.38,7.42,.38,PIPE)
   _put(0,tall+9.62,0,6.84,4.67,6.84,"metal:85918e")
   for i in 3:_put(0,tall+7.56+i*2.1,0,6.99,.23,6.99,PIPE,false)
   _put(0,tall+12.13,0,7.33,.29,7.33,cap)
  60:
   _stacks(2,8.18)
   _lanterns(3)
  78:
   _stacks(1,5.9)
   _put(0,tall+1.6,z-.84,7.8,1.84,.46,enamel)
   _note("B A K E R Y",0,tall+1.57,z-.58,0.,.012)
