extends SceneTree
# Offline bake after running ../quad.py. Only quad/*.res is needed in game.
const TARGET="res://quad/"
var source=ProjectSettings.globalize_path("res://")+"../quad_bake/"
var maps={}
var materials=[]

func _init():
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TARGET))
 for id in ["a0","a1","a2","r0","r1","r2","n0","n1","n2","label"]:
  var raw=FileAccess.get_file_as_bytes(source+id+".rgb")
  if raw.size()!=1024*1024*3:
   push_error("Run quad.py before baking")
   quit(1)
   return
  var img=Image.create_from_data(1024,1024,false,Image.FORMAT_RGB8,raw)
  img.generate_mipmaps()
  var path=TARGET+id+".res"
  var result=ResourceSaver.save(ImageTexture.create_from_image(img),path,ResourceSaver.FLAG_COMPRESS)
  assert(result==OK)
  maps[id]=load(path)
 for i in 6:
  var mat=StandardMaterial3D.new()
  mat.vertex_color_use_as_albedo=true
  mat.vertex_color_is_srgb=true
  mat.metallic=[.28,.62,.04,.05,.46,.08][i]
  mat.roughness=[.77,.72,1.,.37,.085,.18][i]
  if i<3:
   mat.albedo_texture=maps["a"+str(i)]
   mat.normal_enabled=true
   mat.normal_texture=maps["n"+str(i)]
   mat.roughness_texture=maps["r"+str(i)]
   mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
  if i==3:mat.albedo_texture=maps.label
  if i in [0,4]:
   mat.clearcoat_enabled=true
   mat.clearcoat=.85
   mat.clearcoat_roughness=.09
  if i==5:
   mat.emission_enabled=true
   mat.emission=Color("5affef")
   mat.emission_energy_multiplier=2.1
  materials.append(mat)
 for id in ["midge","rotor1","rotor-1"]:bake(id)
 quit()

func bake(id):
 var file=FileAccess.open(source+id+".buff",FileAccess.READ)
 var mesh=ArrayMesh.new()
 while file.get_position()<file.get_length():
  var slot=file.get_32()
  var count=file.get_32()
  var index_count=file.get_32()
  var data=file.get_buffer(count*44).to_float32_array()
  var surf=SurfaceTool.new()
  surf.begin(Mesh.PRIMITIVE_TRIANGLES)
  surf.set_material(materials[slot])
  for i in range(0,data.size(),11):
   surf.set_normal(Vector3(data[i+3],data[i+4],data[i+5]))
   surf.set_color(Color(data[i+6],data[i+7],data[i+8]))
   surf.set_uv(Vector2(data[i+9],data[i+10]))
   surf.add_vertex(Vector3(data[i],data[i+1],data[i+2]))
  for ix in file.get_buffer(index_count*4).to_int32_array():surf.add_index(ix)
  surf.generate_tangents()
  surf.commit(mesh)
 var result=ResourceSaver.save(mesh,TARGET+id+".res",ResourceSaver.FLAG_COMPRESS)
 assert(result==OK)
 var model=load(TARGET+id+".res")
 print(id,"  ",model.get_surface_count()," surfaces   ",model.get_aabb())
