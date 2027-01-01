extends Node3D
var lamps=[]
var materials={}
var outdoor=[]
var street_meshes=[]
var street_mat=ShaderMaterial.new()
var last_lod=Vector3.INF
const TILE=40.
var yards_by_tile={}
var nearby_yards=[]
var lamp_state=Vector4.INF

func street_model(kind,yaw,id,close):
 var prop=MeshInstance3D.new()
 prop.mesh=street_meshes[kind][int(close)]
 prop.material_override=street_mat
 prop.rotation.y=yaw
 prop.set_instance_shader_parameter("variation",float((id*37)%101)*.01)
 return prop

func install_courtyards(city):
 street_mat.shader=preload("res://courtyard.gdshader")
 street_mat.set_shader_parameter("patina",preload("res://cast/patina.res"))
 street_mat.set_shader_parameter("markings",preload("res://courts/signs.res"))
 street_mat.set_shader_parameter("wood_normal",preload("res://art/wood_nor_gl.jpg"))
 street_mat.set_shader_parameter("rock_normal",preload("res://art/cement_nor_gl.jpg"))
 for key in ["wood","bark","metal","cement"]:
  street_mat.set_shader_parameter(key,load("res://art/"+key+"_Diffuse.jpg"))
 for k in city.COURT_SIZE.size():
  street_meshes.append([load("res://courts/yard%d_far.res"%k),load("res://courts/yard%d.res"%k)])
 for item in city.courtyards:
  var prop=street_model(item[0],item[2],item[3],false)
  prop.position=item[1]
  prop.visibility_range_end=215.
  add_child(prop)
  outdoor.append([prop,item[0],false])
  var key=Vector2i(floori(prop.position.x/TILE),floori(prop.position.z/TILE))
  if !yards_by_tile.has(key):yards_by_tile[key]=[]
  yards_by_tile[key].append(outdoor.back())

func update_courtyards(eye):
 if !visible or last_lod.distance_squared_to(eye)<4.:return
 last_lod=eye
 # Retire previous close-ups first, even when spectating teleports the camera.
 for i in range(nearby_yards.size()-1,-1,-1):
  var item=nearby_yards[i]
  if item[0].position.distance_squared_to(eye)<1600.:continue
  nearby_yards.remove_at(i)
  item[2]=false
  item[0].mesh=street_meshes[item[1]][0]
 for z in range(floori((eye.z-34.)/TILE),floori((eye.z+34.)/TILE)+1):
  for x in range(floori((eye.x-34.)/TILE),floori((eye.x+34.)/TILE)+1):
   for item in yards_by_tile.get(Vector2i(x,z),[]):
    if item[2] or item[0].position.distance_squared_to(eye)>=1156.:continue
    item[2]=true
    item[0].mesh=street_meshes[item[1]][1]
    nearby_yards.append(item)

func illuminate(city,eye):
 update_courtyards(eye)
 var nearby=visible and eye.y<11. and eye.z<31.
 var b=city.site(eye)
 var dark=eye.y<-.08
 var corridor=dark and !city.inside(eye)
 var lit=nearby and (dark or city.inside(eye) or eye.distance_to(b.pos)<b.hd+10)
 var state=Vector4.ZERO
 if lit:
  state=Vector4(b.ward*12+b.index+1,int(dark),0,0)
  if corridor:state=Vector4(state.x,2,roundf(eye.x/6),roundf(eye.z/6))
 if state==lamp_state:return
 lamp_state=state
 for i in lamps.size():
  var lamp=lamps[i]
  lamp.visible=lit and (!corridor or i==0)
  if !lamp.visible:continue
  if corridor:
   lamp.position=Vector3(state.z*6,-1.,state.w*6)
  else:
   lamp.position=b.pos+Vector3((1 if i%2==0 else -1)*b.hw*.37,-1.02 if dark else (4.22 if b.hero else 2.85),(-1 if i<2 else 1)*b.hd*.49)
  lamp.omni_range=8.8 if dark else 11.5
  lamp.light_energy=(2.35 if dark else 4.35)
  lamp.light_color=Color("fdd7a1") if i%3==0 else Color("cee7fb" if b.ward in [3,5,7] else "ffe7bf")

var shapes={}
var font=SystemFont.new()
func material(world,kind):
 if materials.has(kind):return materials[kind]
 var mat
 if kind in ["wet","asphalt","river"]:
  var plane=world.ground(0,0,1,1,"road/asphalt" if kind=="asphalt" else "art/street",4.8)
  mat=plane.material_override
  if kind=="river":mat.set_shader_parameter("river",true)
  plane.free()
 else:
  if kind in ["glow","flat"]:
   mat=StandardMaterial3D.new()
   if kind=="glow":
    mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    mat.albedo_color=Color(1.65,1.65,1.65)
  else:
   mat=world.pbr("metal" if kind=="steel" else kind,3.5).duplicate() if kind!="dirt" else world.pbr("mud",5.).duplicate()
   if kind=="metal":mat.metallic=.47
  mat.vertex_color_use_as_albedo=true
  mat.vertex_color_is_srgb=true
 materials[kind]=mat
 return mat
func shape(world,key):
 if !shapes.has(key):
  if !world.shapes.has(key):
   var sample=world.part(world,Vector3.ZERO,Vector3.ONE,"ffffff",key)
   sample.free()
  var mesh=world.shapes[key]
  if key=="tube":
   mesh=mesh.duplicate()
   mesh.radial_segments=14
  shapes[key]=mesh
 return shapes[key]
func group(world,parent,kind,key,near,transforms,colors):
 var obj=MultiMeshInstance3D.new()
 var multi=MultiMesh.new()
 multi.transform_format=MultiMesh.TRANSFORM_3D
 multi.use_colors=true
 multi.mesh=shape(world,key)
 multi.instance_count=transforms.size()
 for j in transforms.size():
  multi.set_instance_transform(j,transforms[j])
  multi.set_instance_color(j,colors[j])
 obj.multimesh=multi
 obj.material_override=material(world,kind)
 if kind in ["wet","asphalt","river"]:
  obj.layers=2
  obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 elif near:
  obj.visibility_range_end=146.
  if key=="rushes":obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 else:obj.visibility_range_end=440.
 parent.add_child(obj)
func install(world,city):
 install_courtyards(city)
 for i in 4:
  var light=OmniLight3D.new()
  light.omni_attenuation=1.16
  light.visible=false
  lamps.append(light)
  add_child(light)
 font.font_names=["Bahnschrift","Arial"]
 font.font_weight=700
 for data in city.batches.values():group(world,self,data[0],data[1],data[2],data[3],data[4])
 preload("res://rim.gd").new().install(self,world)
 world.forest.stand(self,city.trees)
 for item in city.signs:
  var tag=Label3D.new()
  tag.font=font
  tag.text=item[0]
  tag.font_size=54
  tag.outline_size=6
  tag.pixel_size=item[3]
  tag.position=item[1]
  tag.rotation.y=item[2]
  tag.modulate=Color("fff0ca")
  tag.double_sided=false
  tag.visibility_range_end=48.
  tag.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  add_child(tag)
func mimic(world,city,type,pos):
 var root=world.node(world,pos)
 var grouped={}
 var catalog=city.copies
 if type>=catalog.BASE.size() and catalog.entries[type].has("yard"):
  var item=catalog.entries[type].yard
  var prop=street_model(item[0],item[1],type,true)
  prop.scale=Vector3.ONE*catalog.ratio(type)
  root.add_child(prop)
  return root
 if type>=catalog.BASE.size() and catalog.entries[type].tree!=null:
  var tree=catalog.entries[type].tree
  world.forest.plant(root,Vector3.ZERO,1.7,tree[2],tree[3])
  return root
 var pieces=city.decor.model(type) if type<catalog.BASE.size() else catalog.model(type)
 for d in pieces:
  var tokens=d[2].split(":")
  var mat=tokens[0] if tokens.size()>1 else "flat"
  var key=mat+"|"+d[4]
  if !grouped.has(key):grouped[key]=[mat,d[4],[],[]]
  grouped[key][2].append(Transform3D(Basis.from_euler(d[3])*Basis.from_scale(d[1]),d[0]))
  grouped[key][3].append(Color(tokens[-1]))
 for arr in grouped.values():group(world,root,arr[0],arr[1],false,arr[2],arr[3])
 return root
