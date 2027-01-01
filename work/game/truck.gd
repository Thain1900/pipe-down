extends SceneTree
# Offline bake after running ../truck.py. Only vehicle/*.res is needed in game.
const TARGET="res://vehicle/"
var source=ProjectSettings.globalize_path("res://")+"../vehicle_bake/"
var maps={}
var materials=[]

func _init():
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TARGET))
 for id in ["enamel","etch","roughness","glass"]:
  var raw=FileAccess.get_file_as_bytes(source+id+".rgb")
  if raw.size()!=1024*1024*3:
   push_error("Run truck.py before baking")
   quit(1)
   return
  var img=Image.create_from_data(1024,1024,false,Image.FORMAT_RGB8,raw)
  img.generate_mipmaps()
  var path=TARGET+id+".res"
  var result=ResourceSaver.save(ImageTexture.create_from_image(img),path,ResourceSaver.FLAG_COMPRESS)
  assert(result==OK)
  maps[id]=load(path)
 for i in 5:
  var mat=StandardMaterial3D.new()
  mat.vertex_color_use_as_albedo=true
  mat.vertex_color_is_srgb=true
  mat.metallic=[.44,.04,.27,.01,.04][i]
  mat.roughness=[.81,1.,.105,.21,.18][i]
  if i<2:
   mat.albedo_texture=maps.enamel
   mat.roughness_texture=maps.roughness
   mat.normal_enabled=true
   mat.normal_texture=maps.etch
   mat.normal_scale=.86
   mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
  elif i==2:
   mat.albedo_texture=maps.glass
   mat.clearcoat_enabled=true
   mat.clearcoat=.95
   mat.clearcoat_roughness=.1
   mat.metallic_specular=.89
  elif i==3:
   mat.emission_enabled=true
   mat.emission=Color.WHITE
   mat.emission_operator=BaseMaterial3D.EMISSION_OP_MULTIPLY
   mat.emission_energy_multiplier=3.
  else:
   mat.emission_enabled=true
   mat.emission=Color("ffd99b")
   mat.emission_energy_multiplier=4.75
  materials.append(mat)
 for id in ["scout1","scout2","mount","wheel"]:bake(id)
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
