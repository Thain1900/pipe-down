extends SceneTree
func _init():
 var dir=ProjectSettings.globalize_path("res://")+"../uniforms/"
 for name in DirAccess.get_files_at(dir):
  if name.ends_with(".buff"):
   var file=FileAccess.open(dir+name,FileAccess.READ)
   var mesh=ArrayMesh.new()
   while file.get_position()<file.get_length():
    var slot=file.get_32()
    var n=file.get_32()
    var count=file.get_32()
    var arrays=[]
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX]=vectors(file.get_buffer(n*12).to_float32_array(),n)
    arrays[Mesh.ARRAY_NORMAL]=vectors(file.get_buffer(n*12).to_float32_array(),n)
    var colors=PackedColorArray()
    var buf=file.get_buffer(n*4)
    colors.resize(n)
    for i in n:colors[i]=Color8(buf[i*4],buf[i*4+1],buf[i*4+2])
    arrays[Mesh.ARRAY_COLOR]=colors
    arrays[Mesh.ARRAY_INDEX]=file.get_buffer(count*4).to_int32_array()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
    mesh.surface_set_name(mesh.get_surface_count()-1,str(slot))
   print("saved ",name," ",ResourceSaver.save(mesh,"res://cast/"+name.get_basename()+".res",ResourceSaver.FLAG_COMPRESS))
  if name.ends_with(".rgba") and !FileAccess.file_exists("res://cast/"+name.get_basename()+".res"):
   var img=Image.create_from_data(2048,2048,false,Image.FORMAT_RGBA8,FileAccess.get_file_as_bytes(dir+name))
   img.generate_mipmaps()
   print("saved ",name," ",ResourceSaver.save(ImageTexture.create_from_image(img),"res://cast/"+name.get_basename()+".res",ResourceSaver.FLAG_COMPRESS))
 quit()


func vectors(a,n):
 var data=PackedVector3Array()
 data.resize(n)
 for j in n:data[j]=Vector3(a[j*3],a[j*3+1],a[j*3+2])
 return data
