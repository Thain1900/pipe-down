extends SceneTree
# Collect the actual render transforms before static batching. Used by headless hosts too.
class Collector:
 extends "res://scene.gd"
 var data=preload("res://surfaces.gd").new()
 func batch(parent):
  if parent==propgeo:return
  for obj in parent.get_children():
   if !(obj is MeshInstance3D):continue
   var m=obj.mesh
   var v=obj.position
   var scale3=obj.scale
   if obj.material_override==forest.bark:
    if v.z<145 and absf(v.x)<45:
     var r=scale3.y*.035
     data.blocks.append(AABB(v-Vector3(r,0,r),Vector3(2*r,scale3.y*.76,2*r)))
    continue
   if obj.material_override==forest.foliage or m==shapes.get("rushes") or m==shapes.get("outcrop") or m==shapes.get("dot"):continue
   if m==shapes.get("stick") and scale3.y>1. and scale3.x<.04:
    data.wires.append(v-obj.transform.basis.y*.5)
    data.wires.append(v+obj.transform.basis.y*.5)
    continue
   var b=obj.transform*obj.get_aabb()
   if b.end.y<.175 or b.position.y>34 or absf(v.x)>310.:continue
   if b.size.y<.62 and b.size.x<.08 and b.size.z<.08:continue
   if m==shapes.get("s") and v.y<0:continue
   data.blocks.append(b)
  for obj in parent.get_children():obj.free()
func _initialize():call_deferred("run")
func run():
 var sim=preload("res://match.gd").new()
 sim.start()
 var w=Collector.new()
 root.add_child(w)
 w.setup(sim)
 print("Baked ",w.data.blocks.size()," solids, ",w.data.wires.size()/2," cables")
 var result=ResourceSaver.save(w.data,"res://map_volumes.res",ResourceSaver.FLAG_COMPRESS)
 quit(result)
