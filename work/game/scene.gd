extends "res://models.gd"
var standards=preload("res://standards.gd").new()
var env=Environment.new()
var mirror=SubViewport.new()
var reflect=Camera3D.new()
var cam=Camera3D.new()
var district_view=preload("res://drip_render.gd").new()
var cars=[]
var actors=[]
var flyers=[]
var copies=[]
var mounted
var hands=[]
var weapon
var turret_zoom=4
var optic=false
var shoulder=0.
var muzzle
var rain
var tracers=[]
var random=RandomNumberGenerator.new()
var sun=DirectionalLight3D.new()
var tunnel
var crowd
var hi=true
var lampmat
var plate
var concrete
var timber
var stone
var sections=[]
var road_surface:ShaderMaterial
var static_geo
var propgeo
var high=0
var flight_eye=Vector3.ZERO
var fly_yaw=0.
var fly_pitch=0.
var flying=-1
var coast=0.
var last_tick=-1
func setup(sim):
 random.seed=470
 var world=WorldEnvironment.new()
 add_child(world)
 world.environment=env
 var sky=Sky.new()
 var sky_mat=PanoramaSkyMaterial.new()
 sky_mat.panorama=load("res://art/cloud_hdri.hdr")
 sky.sky_material=sky_mat
 env.sky=sky
 env.background_mode=Environment.BG_SKY
 env.background_energy_multiplier=.48
 env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
 env.ambient_light_energy=.72
 env.tonemap_mode=Environment.TONE_MAPPER_ACES
 env.tonemap_exposure=.96
 env.tonemap_white=5.
 env.glow_enabled=true
 env.glow_intensity=.46
 env.fog_enabled=true
 env.fog_density=.0069
 env.fog_light_color=Color("859bad")
 env.fog_light_energy=.59
 env.fog_sky_affect=.56
 env.ssao_enabled=true
 env.ssao_radius=1.15
 env.ssao_intensity=2.65
 env.ssao_light_affect=.36
 env.adjustment_enabled=true
 env.adjustment_saturation=.79
 env.adjustment_contrast=1.06
 add_child(sun)
 sun.rotation_degrees=Vector3(-39,-34,0)
 sun.light_color=Color("fff3d9")
 sun.light_energy=1.28
 sun.shadow_enabled=true
 sun.shadow_blur=2.1
 sun.directional_shadow_max_distance=118
 sun.shadow_normal_bias=1.4
 add_child(mirror)
 mirror.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 mirror.size=Vector2i(896,504)
 mirror.add_child(reflect)
 reflect.cull_mask=5
 reflect.near=.035
 reflect.far=353
 reflect.current=true
 add_child(cam)
 cam.cull_mask=11
 cam.near=.035
 cam.far=665
 cam.current=true
 concrete=pbr("cement",3.5,"b4b6b4")
 timber=pbr("wood",2.5,"b59e86")
 lampmat=glow("fac180","ff923d",2.15)
 stone=pbr("leaves",6.,"999784")
 plate=pbr("metal",3.)
 build_road(sim)
 static_geo=node(self)
 propgeo=node(self)
 add_child(district_view)
 district_view.install(self,sim.city)
 add_child(standards)
 standards.setup(self,sim)
 for data in sim.cover:part(static_geo,data[0]+Vector3.UP*data[1].y*.5,data[1],concrete)
 for s in [-1,1]:
  for i in range(5,11):pole(Vector3(s*15,0,-32+i*16),i>5)
  part(static_geo,Vector3(s*13,1.75,38),Vector3(20,3.5,5),concrete)
  part(static_geo,Vector3(17.9*s,.4,87),Vector3(.27,.33,89),IRON)
  for j in 28:part(static_geo,Vector3(17.9*s,.33,43+j*3.2),Vector3(.12,.7,.16),IRON)
 drain()
 batch(static_geo)
 batch(propgeo)
 rain=MultiMeshInstance3D.new()
 var mm=MultiMesh.new()
 mm.transform_format=MultiMesh.TRANSFORM_3D
 var drop=BoxMesh.new()
 drop.size=Vector3(.006,.155,.006)
 mm.mesh=drop
 mm.instance_count=1900
 for j in mm.instance_count:
  mm.set_instance_transform(j,Transform3D(Basis(Vector3.BACK,.15),Vector3(random.randf_range(-13,13),random.randf_range(0,16),random.randf_range(-13,13))))
 rain.multimesh=mm
 var m=paint("c2d0db")
 m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 m.albedo_color.a=.26
 rain.material_override=m
 rain.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(rain)
 wheel_fx=preload("res://tyres.gd").new()
 add_child(wheel_fx)
 for i in 2:cars.append(carmodel(self))
 for i in 8:
  flyers.append(drone(self))
  copies.append([null,-1])
 for i in 48:
  tracers.append(part(self,Z,Vector3(.026,.026,1.52),glow("ffc93c","ff9721",5.6)))
 mounted=gun(cam,true)
 layers(mounted,8)
 weapon=gun(cam)
 muzzle=node(weapon,Vector3(0,.024,-.982))
 var flame=glow("ffda8c","ff8e31",5.)
 ball(muzzle,Z,Vector3(.064,.061,.16),flame)
 for i in 5:
  var end=Vector3(.071*cos(i*TAU/5),.071*sin(i*TAU/5),-.052)
  beam(muzzle,Z,end,.017,flame,"cone")
 for id in ["orc_hands","pig_hands"]:
  hands.append(cast_part(weapon,id))
 layers(weapon,8)
 rebuild(sim)

func batch(parent):
 batch_geometry(parent)

func batch_geometry(parent):
 var groups={}
 var to_local_space=parent.global_transform.affine_inverse()
 for mesh in parent.find_children("*","MeshInstance3D",true,false):
  var xf=to_local_space*mesh.global_transform
  var key=str(mesh.mesh.get_instance_id())+":"+str(mesh.material_override.get_instance_id())
  if !groups.has(key):groups[key]=[mesh.mesh,mesh.material_override,[]]
  groups[key][2].append(xf)
 for child in parent.get_children():child.free()
 for data in groups.values():
  var mm=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.mesh=data[0]
  mm.instance_count=data[2].size()
  for j in mm.instance_count:mm.set_instance_transform(j,data[2][j])
  var obj=MultiMeshInstance3D.new()
  obj.multimesh=mm
  obj.material_override=data[1]
  parent.add_child(obj)
func ground(x,z,w,h,id,scale):
 var m=ShaderMaterial.new()
 m.shader=preload("res://wet.gdshader")
 for pair in [["terrain","Diffuse"],["normal_tex","nor_gl"],["rough_tex","Rough"]]:
  m.set_shader_parameter(pair[0],load("res://"+id+"_"+pair[1]+".jpg"))
 m.set_shader_parameter("tiling",scale)
 m.set_shader_parameter("mirror_tex",mirror.get_texture())
 var mesh=part(self,Vector3(x,-.11,z),Vector3(w,.22,h),m)
 mesh.layers=2
 mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 return mesh
func light(pos,power,r):
 var l=OmniLight3D.new()
 l.position=pos
 l.light_color=Color("ffbd76")
 l.light_energy=power
 l.omni_range=r
 add_child(l)
func pole(p,wire):
 var g=static_geo
 beam(g,p,p+Vector3.UP*8.5,.205,timber)
 part(g,p+Vector3.UP*8,Vector3(2.82,.135,.139),WEB)
 var dir=-sign(p.x)
 beam(g,p+Vector3.UP*5.9,p+Vector3(dir*2.35,6.35,0),.113,IRON)
 part(g,p+Vector3(dir*2.35,6.29,0),Vector3(.621,.253,.621),IRON,"taper")
 part(g,p+Vector3(dir*2.35,6.15,0),Vector3(.539,.083,.539),lampmat,"tube")
 light(p+Vector3(dir*2.35,5.89,0),4.,9.)
 for x in [-1.13,.12,1.13]:
  var last=p+Vector3(x,8.21,0)
  part(g,last,Vector3(.13,.382,.132),IRON,"tube")
  if wire:
   for j in range(1,9):
    var next=p+Vector3(x+(dir*5 if p.z==48 else 0.)*j/8.,8.21-sin(j*PI/8)*1.02,-2*j)
    beam(g,last,next,.029,MATTE)
    last=next
var forest=preload("res://trees.gd").new()
func tree(p):
 forest.plant(static_geo,p,random.randf_range(7.,18.),false,random.randi())
func drain():
 tunnel=preload("res://culvert.gd").new()
 add_child(tunnel)
 tunnel.build(self)
func layers(g,k):
 for ch in g.find_children("*","MeshInstance3D",true,false):
  ch.layers=k
  # First-person models have a separate world character casting the shadow.
  if k==8:ch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func rebuild(sim):
 shoulder=0.
 optic=false
 for a in actors:a[0].queue_free()
 actors.clear()
 for p in sim.players:actors.append(actor(self,p.pig))
func quality(active):
 get_viewport().msaa_3d=Viewport.MSAA_DISABLED
 hi=active
 env.ssao_enabled=active
 sun.directional_shadow_max_distance=118 if active else 58
 get_viewport().scaling_3d_scale=1. if active else .74
 mirror.size=Vector2i(960,540) if active else Vector2i(448,252)

func sync(s,me,yaw,pitch,aiming,dt,preview=0):
 var p=s.players[me]
 var tube=s.stage==1 and !p.pig
 tunnel.visible=tube or preview==5
 standards.sync(s)
 var eye=s.eye(p)
 var third=p.car>=0 and p.seat!=1
 if third:
  var b=s.cars[p.car]
  if p.seat==0:
   yaw=b.yaw
   pitch=-.219+b.pitch*.34
   yaw+=clampf(b.side*.016,-.115,.115)
  eye=b.pos+Vector3.UP*1.71+Basis.from_euler(Vector3(pitch,yaw,0)).z*6.3
  eye.y=maxf(eye.y,1.)+b.heave*.61
  var pivot=b.pos+Vector3.UP*2.69
  for j in range(1,12):
   if s.contact.volume(pivot.lerp(eye,j/11.),.23,.16):
    eye=pivot.lerp(eye,(j-1)/11.)
    break
 optic=p.alive and p.seat==1 and aiming and !preview
 if !preview and !third and !tube and !p.drone:
  yaw+=p.kick.x
  pitch+=p.kick.y
 var show_copy=false
 if p.copy>=0 and !p.drone:
  # A short chase view shows the copied object. Hold aim to peek over it.
  eye=p.pos+Vector3.UP*(.93 if p.crouch else 1.4)
  if !aiming and !preview:
   pitch=clampf(pitch-.19,-1.26,.24)
   var arm=Basis.from_euler(Vector3(pitch,yaw,0)).z
   var gap=minf(3.48,s.contact.trace(eye,eye+arm*3.75,.15)-.21)
   if gap>.95:
    eye+=arm*gap
    show_copy=true
 if preview>0:
  eye=[Z,Vector3(-2,1.57,124.03),Vector3(-3.65,1.45,3.74),Vector3(1,1.64,6),Vector3(0,1.,102),Vector3(110,.95,37)][preview]
  yaw=[0.,.36,-.57,.11,0.,0.][preview]
  pitch=[0.,-.09,-.072,-.123,-.04,0.][preview]
 for chunk in sections:chunk[0].visible=!tunnel.visible and absf(chunk[1]-eye.z)<(782. if p.drone else 594.)
 var fog=.0034 if p.drone else (.0037 if optic else .0069)
 if !is_equal_approx(env.fog_density,fog):env.fog_density=fog
 var cant=0.
 var fov=39. if aiming else 68.
 if optic:
  fov=rad_to_deg(2.*atan(tan(deg_to_rad(34.))/turret_zoom))
 elif p.reload>0.:fov=68.
 if tunnel.visible:
  var chase=tunnel.follow(p,s.t,yaw,pitch,aiming,dt)
  eye=chase[0]
  yaw=chase[1]
  pitch=chase[2]
  cant=chase[3]
  fov=chase[4]
  if preview==5:
   tunnel.pose(36.,s.t,0,0,false)
   eye=tunnel.ORIGIN+Vector3(0,.86,37.61)
   pitch=-.21
 if p.drone and !preview:
  # Render between 20 Hz snapshots. Short extrapolation is cosmetic only.
  if last_tick!=s.tick:coast=0.
  else:coast=minf(coast+dt,.055)
  last_tick=s.tick
  var predicted=eye+p.velocity*coast
  if flying!=me or flight_eye.distance_to(predicted)>5.:
   flight_eye=predicted
   fly_yaw=yaw
   fly_pitch=pitch
  flying=me
  flight_eye=flight_eye.lerp(predicted,1.-exp(-52.*dt))
  eye=flight_eye
  fly_yaw=lerp_angle(fly_yaw,yaw,1.-exp(-34.*dt))
  fly_pitch=lerpf(fly_pitch,pitch,1.-exp(-34.*dt))
  var vibration=.0003+.0014*p.load_factor
  yaw=fly_yaw+sin(81.*s.t)*vibration
  pitch=fly_pitch+p.tilt*.085+cos(97.*s.t)*vibration
  cant=p.bank*.64
  fov=62. if aiming else 79.+minf(9.,p.velocity.length()*.18)
 else:flying=-1
 cam.position=eye
 cam.rotation=Vector3(pitch,yaw,cant)
 cam.fov=lerpf(cam.fov,fov,1.-exp(-12*dt))
 # The crawl is a sealed set below the world. No wet surface is visible
 # there or from a cellar below the street. Resume immediately on exit.
 var far_clip=40. if tunnel.visible else 665.
 if cam.far!=far_clip:cam.far=far_clip
 var refresh=SubViewport.UPDATE_DISABLED if tunnel.visible or (eye.y< -1. and s.city.inside(eye)) else SubViewport.UPDATE_ALWAYS
 if mirror.render_target_update_mode!=refresh:mirror.render_target_update_mode=refresh
 reflect.fov=cam.fov
 reflect.position=eye*Vector3(1,-1,1)
 reflect.rotation=Vector3(-pitch,yaw,-cant)
 rain.position=Vector3(eye.x,eye.y-12+fposmod(-s.t*15,8),eye.z)
 district_view.visible=!tunnel.visible and eye.z<600.
 district_view.illuminate(s.city,eye)
 rain.visible=!tube and eye.y>0 and (eye.z>30 or eye.y>10 or !s.city.inside(eye))
 var armed=p.alive and !tube and !third and !p.drone and p.copy<0 and !preview
 weapon.visible=armed and p.seat!=1
 hands[0].visible=!p.pig
 hands[1].visible=p.pig
 mounted.visible=armed and p.seat==1 and !optic
 var age=s.t-p.pulse
 var kick=exp(-maxf(age,0.)*24.)
 if mounted.visible:
  mounted.position=Vector3(.035,-.219,-.51+.025*kick)
  mounted.scale=Vector3.ONE*.78
  mounted.rotation=Vector3(.038+.012*kick,.024,0.)
 shoulder=lerpf(shoulder,1. if weapon.visible and aiming and p.reload==0. else 0.,1.-exp(-17.*dt))
 if weapon.visible:
  var cycle=clampf(1.-(p.reload-s.t)/s.RELOAD_TIME,0.,1.) if p.reload>0. else 0.
  var tilt=smoothstep(0.,.21,cycle)*(1.-smoothstep(.73,1.,cycle))
  var bob=sin(13*s.t)*.007 if p.move and p.vy==0. else .0012*sin(s.t*2.4)
  weapon.scale=Vector3.ONE*.6
  var low=Vector3(.158,-.19+bob,-.364)
  weapon.position=low.lerp(Vector3(0,-.191*.6,-.369),shoulder)+Vector3(-.032*tilt,.04*tilt,-.07*tilt+.036*kick)
  weapon.rotation=Vector3(.047,.08,-.052)*(1.-shoulder)+Vector3(.042*kick,-.28*tilt,-.66*tilt)
  weapon.rotation.x+=.23*tilt
  animate_gun(weapon,cycle,kick)
  var reach=smoothstep(.025,.19,cycle)*(1.-smoothstep(.73,.94,cycle))
  var wrist=Vector3(.009,-.144,.239)*reach+weapon.get_node("k_mag").position
  for hand in hands:
   hand.set_instance_shader_parameter("reload_offset",wrist)
   hand.set_instance_shader_parameter("reload_roll",tilt)
  muzzle.visible=age>=0. and age<.04
  muzzle.rotation.z=p.shots*1.77
 var interp=1-exp(-32*dt)
 for q in s.players:
  var i=q.id
  var a=actors[i]
  var root=a[0]
  var pos=q.pos
  # The drone and the copied object are independent of the body.
  root.visible=q.alive and q.car<0 and q.copy<0 and !(s.stage==1 and !q.pig) and absf(pos.z-eye.z)<1800.
  if root.visible:
   var local=(i==me and !preview and !p.drone) or (q.pig==p.pig and eye.distance_to(pos+Vector3.UP)<(2.25 if s.stage==0 else 1.48))
   var layer=4 if local else 1
   if root.get_meta("layer",0)!=layer:
    layers(root,layer)
    root.set_meta("layer",layer)
   root.position=root.position.lerp(pos,interp) if root.position.distance_to(pos)<3 else pos
   root.rotation.y=q.yaw
   # Hips lower with articulated knees. Keep the face and equipment rigid.
   var duck=move_toward(float(root.get_meta("duck",0.)),float(q.crouch),dt*6.7)
   root.set_meta("duck",duck)
   var gait=move_toward(float(root.get_meta("walk",0.)),float(q.move),dt*9.)
   root.set_meta("walk",gait)
   var rhythm=s.t*(7.6 if q.crouch else 11.7)+i
   var half_bend=.105+duck*1.075
   var rise=.08+.837*cos(half_bend)-.021*gait*absf(sin(rhythm))
   a[2].position.y=rise+.005*sin(s.t*3+i)
   a[2].rotation.x=-duck*.19-.05*gait
   for j in 2:
    var phase=rhythm+j*PI
    var stride=sin(phase)*gait*(.49-.28*duck)
    var lift=maxf(0.,-cos(phase))*gait*(.92-.62*duck)
    a[1][j].position.y=rise
    a[1][j].rotation.x=half_bend+stride+lift*.33
    a[5][j].rotation.x=-2*half_bend-lift
    a[6][j].rotation.x=half_bend-stride*.72+lift*.39
   a[3].rotation.x=q.pitch*.46+.015*sin(s.t*2.9+i)
   a[3].rotation.y=.047*sin(s.t*1.33+i*2.71)
   a[3].rotation.z=.036*sin(s.t*1.74+i*.79)
   var mag_cycle=clampf(1.-(q.reload-s.t)/s.RELOAD_TIME,0.,1.) if q.reload>0. else 0.
   a[4].rotation.x=q.pitch*.34+.058*maxf(0.,1.-(s.t-q.pulse)*8)-.41*sin(PI*mag_cycle)
   animate_gun(a[4].get_node("Kestrel"),mag_cycle,exp(-maxf(0.,s.t-q.pulse)*24.))
   a[4].position.y=.43
   a[2].rotation.z=.042*sin(s.t*12)*float(q.move)
   a[2].rotation.y=.062*sin(s.t*12)*float(q.move)
  var craft=flyers[i]
  craft.visible=q.drone and i!=me
  if craft.visible:
   craft.position=craft.position.lerp(q.air,interp) if craft.position.distance_to(q.air)<3. else q.air
   craft.rotation=Vector3(q.tilt+q.elevation*.32,q.heading,q.bank)
   for j in 4:
    var rotor=craft.get_child(j+1)
    rotor.rotation.y+=dt*(239.+551.*q.load_factor)*(1 if j in [0,3] else -1)
    rotor.transparency=.26+q.load_factor*.39
  if copies[i][1]!=q.copy:
   if copies[i][0]:copies[i][0].queue_free()
   copies[i]=[district_view.mimic(self,s.city,q.copy,q.pos) if q.copy>=0 else null,q.copy]
  if q.copy>=0:
   var object=copies[i][0]
   object.position=object.position.lerp(q.pos,interp) if object.position.distance_to(q.pos)<1.5 else q.pos
   object.visible=(show_copy or p.drone or preview>0) if i==me else true
   object.rotation.z=lerpf(object.rotation.z,.037*sin(s.t*11.+i) if q.move else 0.,interp)
 for i in 2:
  var b=s.cars[i]
  var g=cars[i]
  if absf(b.pos.z-eye.z)>1800.:
   if g[0].visible:
    g[0].hide()
    road_surface.set_shader_parameter("scout_a" if i==0 else "scout_b",Vector4(0.,-9999.,0.,0.))
   continue
  g[0].show()
  road_surface.set_shader_parameter("scout_a" if i==0 else "scout_b",Vector4(b.pos.x,b.pos.z,cos(b.yaw),sin(b.yaw)))
  g[0].position=b.pos
  g[0].rotation.y=b.yaw
  var chassis=g[0].get_child(0)
  chassis.rotation=Vector3(b.pitch,0,b.roll)
  chassis.position.y=b.heave
  g[1].position.y=2.65+b.heave
  var shooter=b.seats[1]
  g[1].visible=!(p.car==i and p.seat==1)
  g[1].rotation=Vector3(s.players[shooter].pitch,s.players[shooter].yaw-b.yaw,0) if shooter>=0 else Z
  for w in g[2]:
   w.rotation.x=-b.spin
   if w.position.z<0:w.rotation.y=-b.wheel_angle
 wheel_fx.update(s,eye)
 mine_display.sync(s.roads,eye,s.spent)
 for j in tracers.size():
  tracers[j].visible=j<s.bolts.size()
  if tracers[j].visible:
   tracers[j].position=s.bolts[j][0]
   tracers[j].look_at(s.bolts[j][0]+s.bolts[j][1])
func animate_gun(model,cycle,kick):
 var pull=smoothstep(.19,.42,cycle)*(1.-smoothstep(.51,.74,cycle))
 var mag=model.get_node("k_mag")
 mag.position=Vector3(-.036,-.39,-.08)*pull+Vector3(-.05,-.38,.04)*pow(pull,4.)
 mag.rotation.z=.28*pull
 model.get_node("k_slide").position.z=.083*maxf(kick,smoothstep(.73,.81,cycle)*(1.-smoothstep(.81,.85,cycle)))

func flash(item):
 var a=item[1]
 if item[0]=="shot":
  var n=beam(self,a,item[2],.016,glow("ffc53a","ffa825",2.))
  get_tree().create_timer(.048).timeout.connect(n.queue_free)
 elif item[0] in ["heavy","rifle","boom","pop"]:
  var big=item[0]=="boom"
  var n=OmniLight3D.new()
  n.position=a+Vector3.UP*.42
  n.light_color=Color("ff963b")
  n.light_energy=15 if big else 2.2
  n.omni_range=8 if big else 3
  add_child(n)
  var tween=create_tween()
  tween.tween_property(n,"light_energy",0.,.43 if big else .085)
  tween.tween_callback(n.queue_free)
  if big or item[0]=="pop":
   for j in (20 if big else 6):
    var piece=part(self,a+Vector3.UP*.25,Vector3.ONE*.16,glow("fd9038","ff621c",3.),"dot")
    var anim=create_tween()
    anim.tween_property(piece,"position",a+Vector3(randf_range(-2,2),randf_range(.45,3),randf_range(-2,2)),.4)
    anim.parallel().tween_property(piece,"scale",Vector3.ONE*.004,.4)
    anim.tween_callback(piece.queue_free)



func signboard(content,pos,angle):
 var l=Label3D.new()
 l.text=content
 l.font_size=64
 l.pixel_size=.005
 l.outline_size=5
 l.position=pos
 l.modulate=Color("f6dfab")
 l.rotation.y=angle
 add_child(l)




# Follow the same centre line used by driving, bots and the drone camera.
func ribbon(sim):
 var surface=ground(0,0,1,1,"road/dirt",4.8)
 surface.transform=Transform3D.IDENTITY
 var mat=surface.material_override
 road_surface=mat
 mat.set_shader_parameter("road",true)
 mat.set_shader_parameter("asphalt",load("res://road/asphalt_Diffuse.jpg"))
 mat.set_shader_parameter("asphalt_normal",load("res://road/asphalt_nor_gl.jpg"))
 mat.set_shader_parameter("asphalt_rough",load("res://road/asphalt_Rough.jpg"))
 mat.set_shader_parameter("verge",preload("res://art/leaves_Diffuse.jpg"))
 mat.set_shader_parameter("verge_normal",preload("res://art/leaves_nor_gl.jpg"))
 mat.set_shader_parameter("station_zero",sim.BASE)
 mat.set_shader_parameter("sod",preload("res://art/mud_Diffuse.jpg"))
 mat.set_shader_parameter("sod_normal",preload("res://art/mud_nor_gl.jpg"))
 var mesh=SurfaceTool.new()
 mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
 for j in range(0,int(sim.BASE)+460):
  var z=preload("res://rim.gd").SOUTH+j
  var a=sim.roads.centers(z)
  var link=sim.roads.connector(z)
  for w in [-540.,540.]:
   mesh.set_normal(Vector3.UP)
   mesh.set_color(Color(float(sim.roads.side_paved(z)),float(sim.roads.east_paved(z)),link.y/16.))
   mesh.set_uv(Vector2(w-a.y,link.x-a.y))
   mesh.set_uv2(Vector2(a.x-a.y,a.z-a.y))
   mesh.add_vertex(Vector3(w,0,z))
  if j>0:
   var a0=(j-1)*2
   for i in [0,1,2,1,3,2]:mesh.add_index(a0+i)
 mesh.generate_tangents()
 surface.mesh=mesh.commit()

func rushes():
 var mesh=SurfaceTool.new()
 mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
 for k in 9:
  var a=k*2.4
  var axis=Vector3(cos(a),0,sin(a))
  var root=axis*(.045+.018*k)
  var tip=root+axis*(.06+.045*k)+Vector3.UP*(1.-.059*k)
  var w=axis.cross(Vector3.UP)*(.022+.003*k)
  var ridge=root+axis*.025
  for v in [root-w,ridge,tip,ridge,root+w,tip,ridge,root-w,tip,root+w,ridge,tip]:
   mesh.add_vertex(v)
 mesh.generate_normals()
 return mesh.commit()

# Broken strata give the rock cuts a distinct silhouette. The largest ring
# fits inside the old hill footprint so even tight bends have a clear verge.
func outcrop():
 var mesh=SurfaceTool.new()
 mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
 var rings=[]
 for level in 6:
  var row=[]
  for j in 18:
   var a=TAU*j/18.
   var radius=[.5,.43,.405,.317,.279,.121][level]*(.89+.11*sin(5.*j+level*.63))
   var y=[-.07,.095,.129,.319,.358,.436][level]+.037*sin(3.*j+level*.4)
   row.append(Vector3(radius*cos(a),y,radius*sin(a)))
  rings.append(row)
 for j in 18:
  var k=(j+1)%18
  for level in 5:
   var lower=rings[level]
   var upper=rings[level+1]
   for v in [lower[j],lower[k],upper[j],upper[j],lower[k],upper[k]]:
    mesh.add_vertex(v)
  for v in [rings[5][j],rings[5][k],Vector3.UP*.46]:mesh.add_vertex(v)
 mesh.generate_normals()
 return mesh.commit()


var mine_display=preload("res://mine_display.gd").new()
var wheel_fx
func road_sign(g,p,caption,tint="314843",wide=4.,angle=0.,letter=.0051):
 var rot=Vector3(0,angle,0)
 for side in [-1,1]:
  part(g,p+Vector3(side*wide*.36,1.39,0).rotated(Vector3.UP,angle),Vector3(.074,2.78,.074),steel_post(),"b",rot)
 part(g,p+Vector3.UP*2.32,Vector3(wide,1.21,.085),concrete,"b",rot)
 part(g,p+Vector3.UP*2.32+Vector3.BACK.rotated(Vector3.UP,angle)*.055,Vector3(wide-.084,1.114,.054),tint,"b",rot)
 signboard(caption,p+Vector3.UP*2.32+Vector3.BACK.rotated(Vector3.UP,angle)*.096,angle)
 var label=get_child(-1)
 label.pixel_size=letter
 label.double_sided=false
 label.visibility_range_end=134.
func steel_post():return paint("777e7c")
func property_model(g,spec):
 var p=spec[0]
 var e=spec[1]
 var type=spec[2]
 var h=e.y
 if type=="wall":
  part(g,p+Vector3.UP*h*.5,Vector3(e.x*2,h,e.z*2),concrete)
  var axis=Vector3.RIGHT if e.x>e.z else Vector3.BACK
  var n=ceili(maxf(e.x,e.z)*.5)
  for j in n+1:
   part(g,p+axis*maxf(e.x,e.z)*(2.*j/n-1.)+Vector3.UP*h*.53,Vector3(.94,h*1.06,.92),plate)
  return
 if type=="tower":
  for a in [-1,1]:
   for b in [-1,1]:
    var bottom=p+Vector3(a*2.4,0,b*2.4)
    part(g,bottom+Vector3.UP*3,Vector3(.46,6,.46),concrete)
    beam(g,bottom+Vector3.UP*.3,bottom+Vector3(-a*4.8,5.8,0),.18,IRON)
    beam(g,bottom+Vector3.UP*.3,bottom+Vector3(0,5.8,-b*4.8),.18,IRON)
  part(g,p+Vector3.UP*6,Vector3(6.81,.56,6.81),concrete)
  part(g,p+Vector3.UP*6.91,Vector3(5.9,1.38,5.9),plate)
  part(g,p+Vector3.UP*8.14,Vector3(5.77,1.08,5.77),"293a40")
  for i in range(-2,3):
   for side in [-1,1]:
    part(g,p+Vector3(i*1.44,8.17,side*2.9),Vector3(.12,1.18,.15),IRON)
    part(g,p+Vector3(side*2.9,8.17,i*1.44),Vector3(.15,1.18,.12),IRON)
  part(g,p+Vector3.UP*8.8,Vector3(6.6,.32,6.6),IRON)
  beam(g,p+Vector3.UP*9,p+Vector3.UP*13,.085,IRON)
  part(g,p+Vector3.UP*13,Vector3.ONE*.24,glow("e45635","e83b28",2.),"tube")
  part(g,p+Vector3(0,8.6,3.41),Vector3(1.6,.46,.25),lampmat)
  light(p+Vector3(0,8.15,3.45),6.,17.)
  return
 var cladding=pbr("wood",3.8,"816350") if type=="barn" else pbr("metal",3.2,"828777")
 part(g,p+Vector3.UP*h*.5,Vector3(e.x*2,h,e.z*2),cladding)
 part(g,p+Vector3.UP*.51,Vector3(e.x*2+.16,1.02,e.z*2+.16),concrete)
 for side in [-1,1]:
  part(g,p+Vector3(side*e.x*.5,h+1.03,0),Vector3(e.x+.88,.25,2*e.z+.89),pbr("roof",3.5,"636860"),"b",Vector3(0,0,-side*atan(2.21/e.x)))
  for j in 11:
   part(g,p+Vector3(0,h+j*.196,side*e.z),Vector3(e.x*2.-j*e.x*.18,.219,.28),cladding)
  for j in 3:
   var z=(j-1)*e.z*.63
   var door=p+Vector3(side*(e.x+.14),h*.38,z)
   part(g,door,Vector3(.28,h*.76,e.z*.49),IRON)
   for k in 11:part(g,door+Vector3(side*.15,(k-5)*h*.063,0),Vector3(.1,h*.055,e.z*.46),plate)
   part(g,door+Vector3(side*.27,h*.426,0),Vector3(.28,.16,1.55),lampmat)
  for k in 5:
   var pos=p+Vector3((k-2)*e.x*.36,h*.59,side*(e.z+.19))
   part(g,pos,Vector3(e.x*.29,1.64,.15),IRON)
   part(g,pos+Vector3(0,0,side*.092),Vector3(e.x*.25,1.43,.08),"354147")
   part(g,pos+Vector3(0,0,side*.15),Vector3(.081,1.49,.09),WEB)
func headquarters(g,s):
 var p=Vector3(0,0,s.BASE)
 for k in [-1,1]:
  var foot=p+Vector3(9.61*k,0,-31.95)
  part(g,foot+Vector3.UP*3.34,Vector3(.81,6.68,.85),concrete)
  for j in 9:part(g,foot+Vector3(0,.47+j*.58,.45),Vector3(.76,.39,.08),GOLD if j%2 else MATTE)
  for j in 4:
   var q=p+Vector3(k*11.,0,2.-j*7.)
   part(g,q+Vector3.UP*.48,Vector3(1.01,.97,3.95),concrete)
   part(g,q+Vector3.UP*.95,Vector3(.66,.12,3.95),OLIVE)
  for xx in [-1,1]:
   var x=k*4+xx*1.85
   part(g,p+Vector3(x,.016,0),Vector3(.095,.019,7.45),"bdaf81")
  for j in 6:
   var boxpos=p+Vector3(13.6*k,1.23,22+j*1.8)
   part(g,boxpos,Vector3(3.41,2.46,1.74),timber)
   for dx in [-1,1]:part(g,boxpos+Vector3(dx,0,0),Vector3(.14,2.51,1.79),IRON)
  var polepos=p+Vector3(k*8.1,0,-28)
  beam(g,polepos,polepos+Vector3.UP*11.7,.105,steel_post())
  for j in 18:
   var x=(j+.5)*.225
   part(g,polepos+Vector3(k*x,10.21,.21*sin(x*2.)),Vector3(.254,2.53,.086),pbr("wall",3.,"665d33") if j<13 else OLIVE,"b",Vector3(0,-k*.4*cos(x*2.),0))
  light(p+Vector3(k*11.,5.,7),3.,16.)
 part(g,p+Vector3(0,6.2,-32),Vector3(20.,1.65,.48),IRON)
 part(g,p+Vector3(0,6.2,-31.74),Vector3(19.82,1.48,.064),"374436")
 signboard("COLDWATER    /    ORC MOTOR POOL",p+Vector3(0,6.2,-32.32),PI)
 get_child(-1).pixel_size=.014
 get_child(-1).double_sided=false
 signboard("COLDWATER    /    ORC MOTOR POOL",p+Vector3(0,6.2,-31.68),0)
 get_child(-1).double_sided=false
 get_child(-1).pixel_size=.014
 for x in [-8,-4,0,4,8]:
  part(g,p+Vector3(x,7.11,-31.56),Vector3(.84,.12,.34),lampmat)
 for i in 7:part(g,p+Vector3((i-3)*1.53,.015,-24.5),Vector3(.83,.021,1.94),"a49e7e")
func warning_area(g,center):
 for side in [-1,1]:
  for dx in [-1,1]:
   var q=center+Vector3(18.5*dx,0,35.*side)
   road_sign(g,q,"MINES","922c20",2.17,0. if side>0 else PI,.007)
  for j in range(-4,5):
   var p=center+Vector3(side*19,0,j*8.5)
   part(g,p+Vector3.UP*.82,Vector3(.11,1.66,.11),timber)
   part(g,p+Vector3.UP*1.43,Vector3(.12,.36,.12),"b5442c")
   if j%4==0:road_sign(g,p,"MINES","922c20",2.14,side*PI/2,.0067)
func build_road(sim):
 shapes["rushes"]=rushes()
 shapes["outcrop"]=outcrop()
 ribbon(sim)
 hillside()
 var blade_mesh=straw()
 var roads=sim.roads
 var marker=glow("d6b182","ffbd82",.29)
 var rock=pbr("cement",9.,"53524a")
 var brown=pbr("leaves",5.5,"958356")
 for n in 24:
  var g=node(self)
  var sparse={}
  static_geo=g
  var start=sim.BASE-n*395.
  sections.append([g,start-197.5])
  if n==0:
   headquarters(g,sim)
   for i in 202:
    var x=random.randf_range(-202,202)
    var z=sim.BASE+random.randf_range(54,135)
    forest.collect(sparse,forest.ROAD_TILE,Vector3(x,0,z),random.randf_range(8.,24.),i%3==0,random.randi())
   for j in 11:part(g,Vector3(j*70-350,-6,sim.BASE+177),Vector3(158,random.randf_range(71,125),142),stone,"outcrop")
  for spec in roads.structures:
   if clampi(floori((sim.BASE-spec[0].z)/395.),0,23)==n:property_model(g,spec)
  for field in roads.fields:
   if floori((sim.BASE-field.z)/395.)==n:warning_area(g,field)
  for f in roads.FORKS:
   if floori(f[0]/395.)!=n:continue
   var z=sim.BASE-f[0]+26.
   var pos=Vector3(sim.lane(z)-f[1]*6.89,0,z)
   road_sign(g,pos,("←  " if f[1]<0 else "")+f[2].to_upper()+("  →" if f[1]>0 else ""),"304a42",4.52,atan((sim.lane(z+1)-sim.lane(z-1))*.5),.0067)
  # Far woodland around the outer field margins softens the valley silhouette.
  for j in 52:
   var z=start-random.randf_range(0,395)
   var x=(1 if j%2 else -1)*random.randf_range(283,305)
   forest.collect(sparse,forest.ROAD_TILE,Vector3(x,0,z),random.randf_range(7.,20.),j%2==1,random.randi())
  for item in roads.trees[n]:
   if !item[4]:forest.collect(sparse,forest.ROAD_TILE,item[0],item[1],item[2],item[3])
  for spec in roads.structures:
   if spec[2]!="barn" or int((sim.BASE-spec[0].z)/395.)!=n:continue
   var hub=spec[0]
   for side in [-1,1]:
    var left=hub+Vector3(side*10.6,0,13.)
    for j in 16:
     var pos=left+Vector3(0,0,j*3.1)
     if roads.clearance(pos)<3.:continue
     part(g,pos+Vector3.UP*.66,Vector3(.154,1.32,.156),timber)
     for y in [.43,1.04]:part(g,pos+Vector3(0,y,1.55),Vector3(.12,.14,3.18),timber)
   for x in [-5,4]:
    var pos=hub+Vector3(x,0,21.)
    part(g,pos+Vector3.UP*4.62,Vector3(7.,9.23,7.),plate,"tube")
    part(g,pos+Vector3.UP*10.16,Vector3(7.39,1.96,7.39),IRON,"cone")
    for y in [1.,5.5,8.86]:part(g,pos+Vector3.UP*y,Vector3(7.19,.22,7.19),IRON,"tube")
  if n%2==0 and n>0:
   var place=Vector3(sim.lane(start)+7.65,0,start)
   # Keep the full sign and barrier beyond converging side lanes.
   for dz in [0.,3.3,6.6,8.]:
    var edges=roads.centers(start+dz)
    if edges.z-edges.y<24.:place.x=maxf(place.x,edges.z+7.65)
   road_sign(g,place,"%02d   "%(n/2+1)+sim.DISTRICTS[n>>1].to_upper(),"3d4947",4.21,0.,.006)
   for j in 3:part(g,place+Vector3(2,.43,j*3.3),Vector3(.7,.86,3.15),concrete)
  for side in [-1,1]:
   for j in 9:
    var z=start-j*45.
    var x=side*random.randf_range(395.,436.)
    part(g,Vector3(x,-8,z),Vector3(142.,random.randf_range(58,149),random.randf_range(98.,156.)),stone if n%5 else rock,"outcrop",Vector3(0,z,0))
   for i in 48:
    var z=start-i*8.22
    if z<150 or z>sim.BASE-42:continue
    var r=roads.centers(z)
    var xx=r.y+side*6.12
    var p=Vector3(xx,0,z)
    if roads.clearance(p)<.94:continue
    if i%4==0 and n%4!=3:
     part(g,p+Vector3.UP*.45,Vector3(.092,.92,.133),concrete)
     part(g,p+Vector3.UP*.76,Vector3(.117,.18,.164),MATTE)
     part(g,p+Vector3.UP*.76,Vector3(.075,.063,.176),marker)
    for j in 6:
     var depth=side*random.randf_range(0.,4.45)
     var q=p+Vector3(depth,-.015,random.randf_range(-3.8,3.8))
     if roads.clearance(q)<1.:continue
     var width=random.randf_range(.34,1.16)
     part(g,q,Vector3(width,random.randf_range(.18,.52),width),brown if j%3 else OLIVE,"rushes",Vector3(0,q.x,0))
    if side==(-1 if n<9 or n>16 else 1) and i%6==0 and n not in [4,5,6,13,14,17,18,23]:
     var foot=p+Vector3(4*side,0,0)
     if roads.clearance(foot)<2.:continue
     beam(g,foot,foot+Vector3.UP*8.67,.204,timber)
     part(g,foot+Vector3.UP*8.25,Vector3(2.64,.165,.15),timber)
     for off in [-1.,0.,1.]:
      var a=foot+Vector3(off,8.51,0)
      part(g,a,Vector3(.15,.41,.15),concrete,"tube")
      var end_z=start-(i+6)*8.22
      var dest=Vector3(sim.lane(end_z)+side*10.12+off,8.51,end_z)
      if i<42 and roads.clearance(dest-Vector3(off,8.51,0))>=2. and roads.clearance(Vector3(sim.lane(end_z)+side*6.12,0,end_z))>=.94:
       var mid=(a+dest)*.5-Vector3.UP*1.8
       beam(g,a,mid,.032,MATTE)
       beam(g,mid,dest,.032,MATTE)
  batch(g)
  forest.draw_tiles(g,sparse,forest.ROAD_TILE,217.,0.)
  forest.stand(g,roads.trees[n])
  meadow(g,roads,start,blade_mesh)
 add_child(mine_display)


func hillside():
 var m=SurfaceTool.new()
 m.begin(Mesh.PRIMITIVE_TRIANGLES)
 var r=FastNoiseLite.new()
 r.seed=515
 r.frequency=.0064
 r.fractal_octaves=5
 r.fractal_gain=.44
 var n=0
 for side in [-1,1]:
  for j in 1248:
   var z=preload("res://rim.gd").SOUTH+j*8.
   for i in 32:
    var x=side*(276.+i*7.)
    var v=r.get_noise_2d(x,z)
    var y=(55.+v*77.+11.*sin(z*.013))*smoothstep(0.,18.,float(i))-1.3
    y=lerpf(-1.3,y,smoothstep(30.,102.,z))
    m.set_uv(Vector2(x,z)/10.)
    m.add_vertex(Vector3(x,y,z))
    if i>0 and j>0:
     var order=[-33,-32,-1,-1,-32,0] if side>0 else [-33,-1,-32,-1,0,-32]
     for k in order:m.add_index(n+k)
    n+=1
 m.generate_normals()
 var ridges=MeshInstance3D.new()
 ridges.mesh=m.commit()
 ridges.material_override=pbr("leaves",15.,"49513b")
 ridges.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(ridges)
func straw():
 var m=SurfaceTool.new()
 m.begin(Mesh.PRIMITIVE_TRIANGLES)
 var r=RandomNumberGenerator.new()
 r.seed=944
 for n in 37:
  var a=r.randf()*TAU
  var stem=Vector3(sin(a),0,cos(a))
  var root=stem*r.randf_range(.04,1.02)
  var tip=root+stem*r.randf_range(.05,.29)+Vector3.UP*r.randf_range(.44,1.04)
  var edge=stem.cross(Vector3.UP)*r.randf_range(.013,.038)
  var color=Color("89824c").lerp(Color("646a3b"),r.randf())
  for v in [root-edge,tip,root+edge]:
   m.set_color(color.lightened(.12) if v==tip else color.darkened(.57))
   m.set_normal(Vector3.UP)
   m.add_vertex(v)
 var mesh=m.commit()
 var mat=StandardMaterial3D.new()
 mat.vertex_color_use_as_albedo=true
 mat.vertex_color_is_srgb=true
 mat.roughness=.88
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 mesh.surface_set_material(0,mat)
 return mesh
func meadow(g,roads,start,blade_mesh):
 var patches=[]
 for j in 3600:
  var z=start-random.randf_range(0.,395.)
  if z>roads.BASE-38 or z<153:continue
  var a=roads.centers(z)
  var x=a[j%3]+(-1. if j%2 else 1.)*random.randf_range(5.7,17.8) if j<2000 else random.randf_range(-255,255)
  var pos=Vector3(x,-.014,z)
  if roads.clearance(pos)<1.56:continue
  var h=(.25+.12*sin(x*.43+z*.19)+.13*sin(z*.24-x*.079))*random.randf_range(.65,1.6)
  var width=random.randf_range(.7,1.45) if j<2000 else random.randf_range(1.35,2.7)
  # Don't bury the visible markers under grass or reveal hidden mine locations.
  if roads.mine_at(pos,width+.49)>=roads.hidden_count:continue
  patches.append(Transform3D(Basis(Vector3.UP,x)*Basis.from_scale(Vector3(width,h,width)),pos))
 var mm=MultiMesh.new()
 mm.transform_format=MultiMesh.TRANSFORM_3D
 mm.mesh=blade_mesh
 mm.instance_count=patches.size()
 for j in patches.size():mm.set_instance_transform(j,patches[j])
 var field=MultiMeshInstance3D.new()
 field.multimesh=mm
 field.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 g.add_child(field)


