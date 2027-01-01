extends SceneTree
func _initialize():
 var w=preload("res://models.gd").new()
 root.add_child(w)
 for g in [w.actor(w,false)[0],w.actor(w,true)[0],w.carmodel(w)[0],w.drone(w)]:
  var count=0
  for mesh in g.find_children("*","MeshInstance3D",true,false):
   for k in mesh.mesh.get_surface_count():count+=mesh.mesh.surface_get_arrays(k)[Mesh.ARRAY_INDEX].size()/3
  print("Base triangles: ",count)
 quit()


