extends Node3D
var sails=[]
var last_stage=-1
var last_progress=[]
var cloth=ShaderMaterial.new()
func setup(w,s):
 cloth.shader=preload("res://standard.gdshader")
 var shape=SurfaceTool.new()
 shape.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in 24:
  for v in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(0,1)]:
   var u=(i+v.x)/24.
   shape.set_uv(Vector2(u,v.y))
   shape.set_normal(Vector3.BACK)
   shape.add_vertex(Vector3(1.87*u,1.15*(1.-v.y),0))
 var fabric=shape.commit()
 for i in s.FLAGS.size():
  var p=s.FLAGS[i]
  var root=w.node(self,p)
  w.part(root,Vector3.UP*.104,Vector3(.78,.089,.78),"363a35","tube")
  w.part(root,Vector3.UP*.177,Vector3(.41,.12,.41),w.plate,"tube")
  w.part(root,Vector3.UP*2.54,Vector3(.084,5.,.084),w.plate,"tube")
  w.part(root,Vector3.UP*5.09,Vector3(.166,.166,.166),w.BRASS,"dot")
  for j in 4:
   w.part(root,Vector3.UP*(.38+.21*j),Vector3(.109,.11,.109),w.GOLD,"tube")
  var ring=w.part(root,Vector3.UP*.084,Vector3(4.4,.24,4.4),w.GOLD,"ring")
  var sail=MeshInstance3D.new()
  sail.mesh=fabric
  sail.material_override=cloth
  root.add_child(sail)
  sail.position.x=.04
  sail.extra_cull_margin=.38
  var id=Label3D.new()
  id.text="ABCDE"[i]
  id.font_size=56
  id.pixel_size=.012
  id.outline_size=12
  id.position.y=5.75
  id.billboard=BaseMaterial3D.BILLBOARD_ENABLED
  id.visibility_range_end=110.
  root.add_child(id)
  sails.append([sail,ring,id])
func sync(s):
 visible=s.stage>0
 if !visible:return
 if last_stage==s.stage and last_progress==s.progress:return
 last_stage=s.stage
 last_progress=s.progress.duplicate()
 for i in sails.size():
  var item=sails[i]
  var f=s.progress[i]/s.CAPTURE
  item[0].visible=f>0.
  item[0].position.y=.54+3.29*f
  var active=s.flag_active(i)
  item[1].visible=active
  item[2].text="ABCDE"[i]+("   LOCKED" if !active and f<1. else "")
  item[2].modulate=Color("85edba" if f>=1. else ("ffcf68" if active else "899496"))
