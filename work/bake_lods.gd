extends SceneTree
# Offline only. Preserve the existing vertex attributes, indices and material order.
# Let each viewport select a cheaper index buffer based on projected error.
func _init():
 for side in ["orc","pig"]:
  for piece in ["head","boot","leg_l","leg_r","body","shin","sleeves","grip"]:
   bake("res://cast/"+side+"_"+piece+".res")
 quit()

func bake(path):
 var original: ArrayMesh=load(path)
 var importer=ImporterMesh.new()
 var result=ArrayMesh.new()
 for i in original.get_surface_count():
  importer.add_surface(Mesh.PRIMITIVE_TRIANGLES,original.surface_get_arrays(i),[],{},null,original.surface_get_name(i))
 importer.generate_lods(60.,25.,[])
 var levels=0
 for i in original.get_surface_count():
  var source=original.surface_get_arrays(i)
  var generated=importer.get_surface_arrays(i)
  var lods={}
  # Some simplifications split vertices at hard edges. Only reuse indices
  # when they reference the original, unchanged vertex stream.
  if source[Mesh.ARRAY_VERTEX]==generated[Mesh.ARRAY_VERTEX]:
   for j in importer.get_surface_lod_count(i):
    var error=importer.get_surface_lod_size(i,j)
    if error>.055:continue
    var reduced=importer.get_surface_lod_indices(i,j)
    if reduced.size()>=source[Mesh.ARRAY_INDEX].size():continue
    lods[error]=reduced
  result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,source,[],lods)
  result.surface_set_name(i,original.surface_get_name(i))
  result.surface_set_material(i,original.surface_get_material(i))
  levels+=lods.size()
 if levels>0:
  var err=ResourceSaver.save(result,path,ResourceSaver.FLAG_COMPRESS)
  assert(err==OK)
 print(path,"   LOD index buffers ",levels)
