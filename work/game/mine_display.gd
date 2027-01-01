extends MultiMeshInstance3D

# Only nearby exposed hazards enter this draw. Buried ones are never sent
# to the renderer, even when a drone or spectator is looking straight down.
const RANGE=4
var last_cell=Vector2i(-999,-999)
var cleared={}
var visible_ids=PackedInt32Array()

func _init():
 multimesh=MultiMesh.new()
 multimesh.transform_format=MultiMesh.TRANSFORM_3D
 multimesh.mesh=marker()
 multimesh.instance_count=512
 multimesh.visible_instance_count=0
 cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func sync(roads,eye,spent):
 var centre=roads.cell(eye)
 if centre==last_cell and cleared==spent:return
 last_cell=centre
 cleared=spent.duplicate()
 visible_ids.clear()
 for z in range(centre.y-RANGE,centre.y+RANGE+1):
  for x in range(centre.x-RANGE,centre.x+RANGE+1):
   for id in roads.mine_bins.get(Vector2i(x,z),[]):
    if id>=roads.hidden_count and !spent.has(id):visible_ids.append(id)
 if visible_ids.size()>multimesh.instance_count:
  multimesh.instance_count=visible_ids.size()+128
 for j in visible_ids.size():
  var pos=roads.mines[visible_ids[j]]
  multimesh.set_instance_transform(j,Transform3D(Basis(Vector3.UP,float(visible_ids[j])*.77),pos))
 multimesh.visible_instance_count=visible_ids.size()
 var start=Vector3(centre.x-RANGE,0,centre.y-RANGE)*roads.CELL
 var span=(2*RANGE+1)*roads.CELL
 custom_aabb=AABB(start-Vector3.ONE,Vector3(span+2.,2.,span+2.))

# A broad band of alternating amber and black, dark bevels and a luminous
# red centre keep the silhouette readable in the rain and field grass.
func marker():
 var shape=SurfaceTool.new()
 shape.begin(Mesh.PRIMITIVE_TRIANGLES)
 var rings=[Vector2(.47,-.01),Vector2(.47,.09),Vector2(.43,.12),Vector2(.42,.19),Vector2(.34,.24),Vector2(.23,.24),Vector2(.18,.28),Vector2(.16,.29),Vector2(0.,.29)]
 var colors=["232827","524f43","e84d27","efb531","323837","656354","7c2b1b","ff3e14"]
 for i in 16:
  var a=Vector3(cos(i*TAU/16.),0,sin(i*TAU/16.))
  var b=Vector3(cos((i+1)*TAU/16.),0,sin((i+1)*TAU/16.))
  for j in colors.size():
   var tint=Color("131714" if j==3 and i%2 else colors[j])
   tint.a=1. if j==7 else (.32 if j in [2,3] else 0.)
   shape.set_color(tint)
   var lower=rings[j]
   var upper=rings[j+1]
   var p=a*lower.x+Vector3.UP*lower.y
   var q=b*lower.x+Vector3.UP*lower.y
   var r=a*upper.x+Vector3.UP*upper.y
   var s=b*upper.x+Vector3.UP*upper.y
   for point in [p,q,r]:shape.add_vertex(point)
   if upper.x>0.:
    for point in [r,q,s]:shape.add_vertex(point)
 shape.generate_normals()
 var mesh=shape.commit()
 var mat=ShaderMaterial.new()
 mat.shader=Shader.new()
 mat.shader.code="""shader_type spatial;
void fragment() {
 ALBEDO = COLOR.rgb * COLOR.rgb;
 METALLIC = 0.45;
 ROUGHNESS = 0.51;
 EMISSION = ALBEDO * COLOR.a * 2.15;
}"""
 mesh.surface_set_material(0,mat)
 return mesh
