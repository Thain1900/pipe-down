extends SceneTree
# Offline bake after running ../kestrel.py. Only vehicle/*.res is needed in game.
const TARGET="res://vehicle/"
var source=ProjectSettings.globalize_path("res://")+"../vehicle_bake/"
var maps={}
var materials=[]

func _init():
 for slot in 3:
  var mat=StandardMaterial3D.new()
  mat.vertex_color_use_as_albedo=true
  mat.vertex_color_is_srgb=true
  mat.metallic=.51 if slot==0 else .04
  mat.roughness=.65 if slot==0 else .89
  mat.normal_enabled=true
  mat.normal_texture=load(TARGET+"etch.res")
  mat.normal_scale=.48
  mat.albedo_texture=load(TARGET+"enamel.res")
  mat.roughness_texture=load(TARGET+"roughness.res")
  mat.uv1_scale=Vector3(4.8,4.8,4.8)
  mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
  if slot==2:
   mat.emission_enabled=true
   mat.emission=Color("ff6a22")
   mat.emission_energy_multiplier=2.1
  materials.append(mat)
 for id in ["kestrel","k_mag","k_slide","station"]:bake(id)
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

