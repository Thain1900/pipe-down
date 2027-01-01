extends SceneTree
const DST="res://courts/"
var source=ProjectSettings.globalize_path("res://../yard_bake/")
func _init():
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DST))
 var atlas=Image.create_from_data(2048,2048,false,Image.FORMAT_RGB8,FileAccess.get_file_as_bytes(source+"signs.rgb"))
 atlas.generate_mipmaps()
 var result=ResourceSaver.save(ImageTexture.create_from_image(atlas),DST+"signs.res",ResourceSaver.FLAG_COMPRESS)
 assert(result==OK)
 for i in 10:
  bake("yard%d"%i)
  bake("yard%d_far"%i)
 quit()
func bake(id):
 var file=FileAccess.open(source+id+".bin",FileAccess.READ)
 var count=file.get_32()
 var indices=file.get_32()
 var rows=file.get_buffer(count*48).to_float32_array()
 var mesh=ArrayMesh.new()
 var data=[]
 data.resize(Mesh.ARRAY_MAX)
 var pos=PackedVector3Array()
 var norms=PackedVector3Array()
 var uv=PackedVector2Array()
 var ids=PackedVector2Array()
 var colors=PackedColorArray()
 pos.resize(count)
 norms.resize(count)
 uv.resize(count)
 ids.resize(count)
 colors.resize(count)
 for j in count:
  var i=j*12
  pos[j]=Vector3(rows[i],rows[i+1],rows[i+2])
  norms[j]=Vector3(rows[i+3],rows[i+4],rows[i+5])
  colors[j]=Color(rows[i+6],rows[i+7],rows[i+8])
  ids[j]=Vector2(rows[i+9],0.)
  uv[j]=Vector2(rows[i+10],rows[i+11])
 data[Mesh.ARRAY_VERTEX]=pos
 data[Mesh.ARRAY_NORMAL]=norms
 data[Mesh.ARRAY_COLOR]=colors
 data[Mesh.ARRAY_TEX_UV]=uv
 data[Mesh.ARRAY_TEX_UV2]=ids
 data[Mesh.ARRAY_INDEX]=file.get_buffer(indices*4).to_int32_array()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
 var result=ResourceSaver.save(mesh,DST+id+".res",ResourceSaver.FLAG_COMPRESS)
 assert(result==OK)
 print(id," ",indices/3," faces ",mesh.get_aabb().size)
