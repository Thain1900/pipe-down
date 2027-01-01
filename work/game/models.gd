extends Node3D

const Z=Vector3.ZERO
const IRON="273133"
const MATTE="151b1c"
const BRASS="c78d41"
const OLIVE="525941"
const RUBBER="191c1b"
const PAINT="556056"
const WEB="514638"
const GOLD="ffbd3c"
var mats={}
var shapes={}
var detail=true

func node(pa,pos=Z):
 var n=Node3D.new()
 pa.add_child(n)
 n.position=pos
 return n
func paint(id):
 if id is Material:return id
 if !mats.has(id):
  var m=StandardMaterial3D.new()
  m.albedo_color=Color(id)
  m.roughness=.58
  if id in [IRON,MATTE,BRASS,PAINT,"92999a","616969"]:
   m.metallic=.6
   m.roughness=.32
  if id in [OLIVE,WEB,"353e34","414a4d"]:
   m.normal_enabled=true
   m.normal_texture=load("res://art/wood_nor_gl.jpg")
   m.normal_scale=.82
   m.albedo_texture=load("res://art/cement_Diffuse.jpg")
   m.albedo_color=Color(id).lightened(.22)
   m.roughness=.75
   m.uv1_scale=Vector3(2,2,2)
  if id in [PAINT,IRON,"465143","616969","883e28"]:
   m.albedo_texture=load("res://art/wall_Diffuse.jpg")
   m.albedo_color=Color(id).lightened(.14)
   m.normal_enabled=true
   m.normal_texture=load("res://art/cement_nor_gl.jpg")
   m.normal_scale=.56
   m.roughness_texture=load("res://art/cement_Rough.jpg")
  mats[id]=m
 return mats[id]
func glow(id,col,en):
 var m=paint(id)
 m.emission_enabled=true
 m.emission=Color(col)
 m.emission_energy_multiplier=en
 return m
func pbr(id,scale,tint="ffffff",rough=.78):
 var key=id+str(scale)+tint
 if !mats.has(key):
  var m=StandardMaterial3D.new()
  m.albedo_color=Color(tint)
  m.albedo_texture=load("res://art/"+id+"_Diffuse.jpg")
  m.normal_enabled=true
  m.normal_texture=load("res://art/"+id+"_nor_gl.jpg")
  m.normal_scale=1.13
  m.roughness_texture=load("res://art/"+id+"_Rough.jpg")
  m.roughness=rough
  m.uv1_triplanar=true
  m.uv1_world_triplanar=true
  m.uv1_scale=Vector3.ONE/scale
  m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
  mats[key]=m
 return mats[key]
func part(pa,pos,size,material,key="b",rot=Z):
 if !shapes.has(key):
  var mesh
  match key:
   "b":mesh=BoxMesh.new()
   "s","face","dot":
    mesh=SphereMesh.new()
    mesh.radial_segments=64 if key=="face" else (16 if key=="dot" else 32)
    mesh.rings=32 if key=="face" else (8 if key=="dot" else 16)
   "tube","cone","stick","taper":
    mesh=CylinderMesh.new()
    mesh.height=1.
    mesh.rings=0
    mesh.radial_segments=6 if key in ["stick","cone"] else 36
    if key=="cone":mesh.top_radius=.003
    if key=="taper":mesh.top_radius=.38
   "ring":
    mesh=TorusMesh.new()
    mesh.inner_radius=.34
    mesh.outer_radius=.5
    mesh.rings=40
    mesh.ring_segments=16
  shapes[key]=mesh
 var n=MeshInstance3D.new()
 n.mesh=shapes[key]
 n.material_override=paint(material)
 pa.add_child(n)
 n.position=pos
 n.rotation=rot
 n.scale=size
 return n
func ball(pa,pos,size,mat,rot=Z):
 return part(pa,pos,size,mat,"s",rot)
func beam(pa,a,b,r,mat,s="stick"):
 var n=part(pa,(a+b)*.5,Vector3(r,a.distance_to(b),r),mat,s)
 n.quaternion=Quaternion(Vector3.UP,a.direction_to(b))
 return n
func gun(pa,big=false):
 var g=node(pa)
 var pieces=["station"] if big else ["kestrel","k_mag","k_slide"]
 for id in pieces:
  var piece=MeshInstance3D.new()
  piece.mesh=load("res://vehicle/"+id+".res")
  piece.name=id
  g.add_child(piece)
 return g

func actor(pa,pig):
 var root=node(pa)
 var id="pig" if pig else "orc"
 var legs=[]
 var knees=[]
 var feet=[]
 for side in [-1,1]:
  var leg=node(root,Vector3(side*.109,.917,0))
  var knee=node(leg,Vector3(0,-.418,0))
  var foot=node(knee,Vector3(0,-.419,0))
  foot.rotation.y=-side*.105
  legs.append(leg)
  knees.append(knee)
  feet.append(foot)
  cast_part(leg,id+("_leg_l" if side<0 else "_leg_r"))
  cast_part(knee,id+"_shin")
  cast_part(foot,id+"_boot")
 var body=node(root,Vector3(0,.917,0))
 cast_part(body,id+"_body")
 var arms=node(body,Vector3(0,.43,0))
 cast_part(arms,id+"_sleeves").position.y=-.43
 var rifle=gun(arms)
 rifle.name="Kestrel"
 rifle.position=Vector3(.145,-.07,-.27)
 rifle.rotation=Vector3(0,1.03,0)
 rifle.scale=Vector3.ONE*.78
 cast_part(rifle,id+"_grip")
 var head=node(body,Vector3(0,.748,-.046))
 head.scale=Vector3.ONE*(.498 if pig else .518)
 cast_part(head,id+"_head")
 return [root,legs,body,head,arms,knees,feet]
func carmodel(pa):
 var g=node(pa)
 var second=pa.has_node("Scout_A")
 g.name="Scout_B" if second else "Scout_A"
 var hull=MeshInstance3D.new()
 hull.mesh=preload("res://vehicle/scout2.res") if second else preload("res://vehicle/scout1.res")
 g.add_child(hull)
 var wheels=[]
 for s in [-1,1]:
  for z in [-1.36,1.36]:
   var axle=node(g,Vector3(s*1.024,.508,z))
   var wheel=MeshInstance3D.new()
   wheel.mesh=preload("res://vehicle/wheel.res")
   axle.add_child(wheel)
   if s<0:wheel.rotation.y=PI
   wheels.append(axle)
 var turret=MeshInstance3D.new()
 turret.mesh=preload("res://vehicle/mount.res")
 g.add_child(turret)
 turret.position=Vector3(0,2.65,0)
 return [g,turret,wheels]
func drone(pa):
 var g=node(pa)
 var body=MeshInstance3D.new()
 body.mesh=preload("res://quad/midge.res")
 g.add_child(body)
 for x in [-1,1]:
  for z in [-1,1]:
   var rotor=MeshInstance3D.new()
   rotor.mesh=preload("res://quad/rotor1.res") if x*z>0 else preload("res://quad/rotor-1.res")
   rotor.position=Vector3(x*.076,.027,z*.073)
   g.add_child(rotor)
 return g
func finish(id,extent,tint,metallic):
 var key="copy"+id+tint
 if !mats.has(key):
  var m=pbr(id,extent,tint).duplicate()
  m.uv1_world_triplanar=false
  m.metallic=metallic
  mats[key]=m
 return mats[key]
func prop(pa,k,pos):
 var g=node(pa,pos)
 if k==0:
  part(g,Vector3.UP*.48,Vector3(.85,.957,.85),finish("metal",1.7,"a3a7a4",.66),"tube")
  for j in 22:
   var a=j*TAU/22
   part(g,Vector3(sin(a)*.42,.47,cos(a)*.42),Vector3(.034,.76,.034),"92999a","stick")
  for h in [.056,.899,1.001]:part(g,Vector3.UP*h,Vector3(.9,.055,.9),IRON,"tube")
  part(g,Vector3.UP*1.04,Vector3(.887,.083,.887),"92999a","taper")
  part(g,Vector3.UP*1.11,Vector3(.234,.081,.069),IRON)
 elif k==1:
  part(g,Vector3.UP*.495,Vector3(.96,.99,.96),finish("wood",1.5,"c8a372",.05))
  for s in [-1,1]:
   for v in [-1,1]:part(g,Vector3(.441*s,.5,.441*v),Vector3(.123,1.013,.123),WEB)
   part(g,Vector3(0,.501,s*.484),Vector3(1.164,.114,.058),WEB,"b",Vector3(0,0,.77))
 elif k==2:
  part(g,Vector3.UP*.54,Vector3(.832,1.06,.832),finish("metal",1.5,"d0542e",.48),"tube")
  for h in [.038,.356,.706,1.06]:part(g,Vector3.UP*h,Vector3(.858,.044,.858),IRON,"tube")
  part(g,Vector3.UP*.536,Vector3(.84,.17,.84),"d0b380","tube")
 else:
  for j in 4:
   var x=.02*sin(j)
   part(g,Vector3(x,.139+.274*j,0),Vector3(.978,1.78,.978),finish("cement",1.2,"353538",.06),"ring")
   for h in [.095,.178]:part(g,Vector3(x,h+.274*j,0),Vector3(.983,.19,.983),IRON,"ring")
 return g



var cast_shaders={}
func cast_part(parent,id):
 var m=MeshInstance3D.new()
 m.mesh=load("res://cast/"+id+".res")
 parent.add_child(m)
 for i in m.mesh.get_surface_count():
  var kind=int(m.mesh.surface_get_name(i))
  if !cast_shaders.has(kind):
   var mat=ShaderMaterial.new()
   mat.shader=preload("res://cast.gdshader")
   mat.set_shader_parameter("kind",kind)
   var tile="dermis" if kind==0 else ("canvas" if kind in [1,11] else "patina")
   mat.set_shader_parameter("detail_map",load("res://cast/"+tile+".res"))
   cast_shaders[kind]=mat
  m.set_surface_override_material(i,cast_shaders[kind])
 return m
