extends Node3D

# The other four bores are fully enclosed. Render only the one occupied by
# the player being followed, at a separate location from town geometry.
const ORIGIN=Vector3(110,-32,0)
const STRIDE=.84
const AXIS=.39
var rig
var arms=[]
var fill
var gait=0.

func build(w):
 position=ORIGIN
 var face=Vector3(PI/2,0,0)
 var g=w.static_geo
 w.part(g,Vector3(0,1.2,36),Vector3(8.5,3.1,7),w.concrete)
 w.part(g,Vector3(0,2.69,39.4),Vector3(8.8,.28,1.1),w.plate)
 for i in range(-2,3):
  var mouth=Vector3(i*1.52,.64,39.63)
  w.part(g,mouth,Vector3(1.37,.2,1.37),"0b1012","tube",face)
  w.part(g,mouth+Vector3.BACK*.09,Vector3(1.49,1.23,1.49),w.IRON,"ring",face)
  w.part(g,mouth+Vector3(0,.95,.09),Vector3(.47,.08,.12),w.lampmat)
  for j in 6:
   w.part(g,mouth+Vector3(0,1.2,.02)+Vector3((j-2.5)*.22,0,0),Vector3(.192,.31,.16),w.GOLD if j%2 else w.MATTE,"b",Vector3(0,0,-.34))
 w.signboard("DRIPTON    /    DRAIN  05",Vector3(0,2.33,39.57),0)
 var shell=CylinderMesh.new()
 shell.top_radius=.627
 shell.bottom_radius=.627
 shell.height=32.
 shell.cap_top=false
 shell.cap_bottom=false
 shell.radial_segments=64
 shell.flip_faces=true
 var lining=MeshInstance3D.new()
 lining.mesh=shell
 lining.position=Vector3(0,AXIS,27.)
 lining.rotation=face
 lining.material_override=w.pbr("cement",1.48,"708082",.51)
 add_child(lining)
 var flange=TorusMesh.new()
 flange.inner_radius=.596
 flange.outer_radius=.641
 flange.rings=64
 flange.ring_segments=10
 w.shapes.collar=flange
 var steel=w.pbr("metal",1.16,"62655e",.41)
 var runner=w.pbr("metal",.93,"444e50",.39)
 var exit_light=w.glow("a7d5d5","c3f8fd",2.6)
 w.part(self,Vector3(0,-.037,27),Vector3(1.04,.074,32),runner)
 for side in [-1,1]:
  w.part(self,Vector3(side*.359,.002,27),Vector3(.015,.003,32),"b48a44")
  for k in 2:
   var pipe=Vector3(side*(.556-.014*k),.536+.045*k,27)
   w.part(self,pipe,Vector3(.026,32,.026),"733923" if k else w.IRON,"tube",face)
 for i in 21:
  var z=42.-1.5*i
  var center=Vector3(0,AXIS,z)
  w.part(self,center,Vector3.ONE,steel,"collar",face)
  for side in [-1,1]:
   for j in 4:
    var a=.67+.426*j
    w.part(self,center+Vector3(side*.598*sin(a),.598*cos(a),0),Vector3(.028,.035,.028),w.MATTE,"stick",Vector3(0,0,-a*side))
   w.part(self,Vector3(side*.554,.558,z),Vector3(.036,.097,.036),steel,"b",Vector3(0,0,.31*side))
   w.part(self,Vector3(side*.39,.006,z),Vector3(.093,.015,.11),steel)
   for j in 2:
    w.part(self,Vector3(side*.405,.013,z+.26+j*.18),Vector3(.033,.016,.098),"d4a653","b",Vector3(0,-side*.61,0))
  if i%2==0:
   w.part(self,center+Vector3.UP*.577,Vector3(.195,.049,.32),w.IRON)
   w.part(self,center+Vector3.UP*.547,Vector3(.151,.019,.275),w.lampmat if i%4==0 else exit_light)
   lamp(center+Vector3.UP*.412,"ffd19a" if i%4==0 else "a1d6f6",.48,2.52)
 w.part(self,Vector3(0,AXIS,11.45),Vector3(1.25,.02,1.25),exit_light,"tube",face)
 for i in range(-4,5):
  w.part(self,Vector3(i*.131,AXIS,11.53),Vector3(.023,1.22,.024),w.MATTE)
 lamp(Vector3(0,.45,12.3),"b6f7ff",1.4,3.1)
 fill=lamp(Vector3(0,.77,39.6),"b9d1dc",.22,2.25)
 # The fixed rings, brackets and bolts share meshes and materials. Keep
 # moving lights and the articulated crawler separate from this batch.
 var shell_parts=w.node(self)
 for item in get_children():
  if item is MeshInstance3D:item.reparent(shell_parts,false)
 w.batch_geometry(shell_parts)
 rig=w.actor(self,false)
 rig[4].visible=false
 rig[3].position=Vector3(0,.765,.025)
 for side in [-1,1]:arms.append(make_arm(w,side))
 visible=false

func lamp(at,tint,power,radius):
 var light=OmniLight3D.new()
 light.position=at
 light.light_color=Color(tint)
 light.light_energy=power
 light.omni_range=radius
 add_child(light)
 return light

func make_arm(w,side):
 var shoulder=w.node(rig[0])
 var forearm=w.node(rig[0])
 var palm=w.node(rig[0])
 var cloth=w.pbr("wood",.48,"50553b",.86)
 var pad=w.paint("302e27")
 for sleeve in [shoulder,forearm]:
  var width=.163 if sleeve==shoulder else .137
  w.ball(sleeve,Vector3(0,-.49,0),Vector3(width,1.27,width),cloth)
  for i in 3:
   var y=.29+i*.17
   w.part(sleeve,Vector3(0,-y,0),Vector3(width,.043,width),w.WEB if i>0 else w.OLIVE,"tube",Vector3(.012*i,0,0))
 w.ball(forearm,Vector3.ZERO,Vector3(.153,.54,.156),pad)
 w.part(forearm,Vector3(0,-.82,0),Vector3(.101,.12,.101),pad,"tube")
 w.ball(palm,Vector3(0,-.004,-.044),Vector3(.125,.072,.15),pad)
 w.ball(palm,Vector3(0,.021,-.056),Vector3(.105,.034,.094),w.WEB)
 for i in 4:
  var x=side*(i-1.5)*.026
  var length=[.085,.097,.088,.069][i]
  w.ball(palm,Vector3(x,-.018,-.093-length*.36),Vector3(.028,.039,length),pad,Vector3(-.093,-x*2.,0))
  w.ball(palm,Vector3(x,.005,-.086),Vector3(.03,.027,.043),w.MATTE)
 w.ball(palm,Vector3(-side*.062,-.013,-.06),Vector3(.037,.037,.098),pad,Vector3(0,.52*side,0))
 return [shoulder,forearm,palm]

func align_segment(segment,a,b):
 segment.transform=Transform3D(Basis(Quaternion(Vector3.DOWN,a.direction_to(b)))*Basis.from_scale(Vector3(1,a.distance_to(b),1)),a)

func pose(z,time,yaw,pitch,first):
 var phase=TAU*(39.-z)/STRIDE
 var sway=sin(phase)
 var breath=sin(3.5*time)*.003
 var hip=.255+breath+.008*gait*cos(phase*2.)
 var body=rig[2]
 rig[0].position=Vector3(0,0,z)
 body.position=Vector3(.015*sway,hip,0.)
 body.rotation=Vector3(-1.324+.015*cos(phase*2.),.085*sway,.091*cos(phase))
 rig[3].rotation=Vector3(1.06+pitch*.22,yaw*.48,-sway*.062)
 rig[3].visible=!first
 body.get_child(0).visible=!first
 for j in 2:
  var side=-1 if j==0 else 1
  var theta=phase+PI*j
  # The knee tucks on the side opposite the reaching palm. Each boot
  # follows its shin with the toe turned down toward the floor.
  var bend=.5+.5*sin(theta)
  var thigh=Basis(Vector3.UP,side*(.055+.616*bend))*Basis(Vector3.RIGHT,-1.253)
  var shin=Basis(Vector3.UP,-side*(.04+.37*bend))*Basis(Vector3.RIGHT,-1.84-.215*bend)
  var foot=Basis(Vector3.UP,side*(.2-.3*bend))*Basis(Vector3.RIGHT,-1.96-.18*bend)
  rig[1][j].position=Vector3(side*.109,hip,0.)
  rig[1][j].basis=thigh
  rig[5][j].basis=thigh.inverse()*shin
  rig[6][j].basis=shin.inverse()*foot
  # Plant for half the cycle. The wrist stays at the same world station
  # during the pull, then clears the floor and reaches for its next hold.
  var cycle=fposmod(theta/TAU+.25,1.)
  var reach=cycle*2. if cycle<.5 else 1.-smoothstep(.5,1.,cycle)
  var lift=maxf(0.,-sin(cycle*TAU))
  var hand=Vector3(side*(.246+.061*lift),.046+.091*lift,-1.018+reach*STRIDE*.5)
  var shoulder=body.transform*Vector3(side*.214,.512,0)
  var axis=shoulder.direction_to(hand)
  var pole=Vector3(side*.86,-1.,.9)
  var arc=sqrt(maxf(0.,.322*.322-shoulder.distance_squared_to(hand)*.25))
  var elbow=(shoulder+hand)*.5+pole.slide(axis).normalized()*arc
  elbow.x=side*minf(absf(elbow.x),.431)
  elbow.y=maxf(.117,elbow.y)
  align_segment(arms[j][0],shoulder,elbow)
  align_segment(arms[j][1],elbow,hand)
  arms[j][2].position=hand
  arms[j][2].rotation=Vector3(-.14*lift,.07*side,side*.09*lift)
 fill.position.z=z+.63

func follow(p,time,yaw,pitch,first,dt):
 var z=p.pos.z
 var old=rig[0].position.z
 if absf(old-z)<.5:z=lerpf(old,z,1.-exp(-35.*dt))
 gait=move_toward(gait,float(p.move),dt*8.)
 var phase=TAU*(39.-z)/STRIDE
 var look=clampf(yaw,-.72,.72)
 var tilt=clampf(pitch,-.64,.44)
 pose(z,time,look,tilt,first)
 rig[0].visible=p.alive
 var nod=.008*gait*cos(2.*phase)
 if first:
  return [ORIGIN+Vector3(.019*sin(phase),.39+nod,z-.506),look,tilt-.327,.019*sin(phase),83.]
 return [ORIGIN+Vector3(-.115*look,.86+nod*.32,z+1.95),look*.26,-.259+tilt*.31,.008*sin(phase),69.]
