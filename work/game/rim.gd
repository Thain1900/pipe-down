extends RefCounted
# The town and the valley share the south edge at z=30. The rest of the
# boundary rolls up into the hills. No distance switch on this backing mesh.
const SOUTH=30.
const NORTH=-450.
const EDGE=320.
const REACH=1040.
const RIVER=-210.
const GRID=8.
var noise=FastNoiseLite.new()
func _init():
 noise.seed=64154
 noise.frequency=.0069
 noise.fractal_octaves=4
 noise.fractal_gain=.48

func bend(x:float,z:float)->float:
 # Bend the entire valley floor to keep the banks and bed joined.
 var distance=absf(x)-EDGE
 var offset=(27.*sin(distance*.019)+13.*sin(distance*.041))*smoothstep(0.,153.,distance)
 return z+offset*(1.-smoothstep(26.,160.,absf(z-RIVER)))

func height(x:float,z:float)->float:
 var dx=absf(x)-EDGE
 var dz=NORTH-z
 var distance=maxf(dx,dz)
 var bank=absf(z-RIVER)
 var roll=noise.get_noise_2d(x,z)
 var far_hills=(65.+61.*roll+9.*sin(x*.023-z*.011))*smoothstep(85.,367.,distance)
 var hills=(9.+14.*roll+4.*cos(x*.018+z*.035))*smoothstep(32.,103.,distance)+far_hills
 # Sides of the river descend into its bed. The water plane overlaps them.
 hills*=smoothstep(14.,185.,bank)
 hills-=2.5*(1.-smoothstep(9.9,14.,bank))
 # The existing approach has its own higher-detail mesh. Sink underneath
 # it gradually on either side of the south seam.
 return lerpf(hills,-1.8,smoothstep(SOUTH,100.,z)*(1.-smoothstep(140.,218.,dx)))

func land():
 var surface=SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 var sections=[[-1170.,NORTH,90],[NORTH,-232.,28],[-232.,-224.,2],[-224.,-220.,2],[-220.,-200.,4],[-200.,-196.,2],[-196.,-188.,2],[-188.,SOUTH,28],[SOUTH,750.,90]]
 var width=int(REACH*2./GRID)+1
 var idx=0
 for band in sections:
  for j in range(0 if idx==0 else 1,band[2]+1):
   var z=lerpf(band[0],band[1],float(j)/band[2])
   for i in width:
    var x=i*GRID-REACH
    var y=height(x,z)
    surface.set_uv(Vector2(x,z)*.12)
    surface.add_vertex(Vector3(x,y,bend(x,z)))
    if i>0 and idx>=width and (z<=NORTH or x<=-EDGE or x>EDGE):
     for off in [-width-1,-width,-1,-1,-width,0]:surface.add_index(idx+off)
    idx+=1
 surface.generate_normals()
 surface.generate_tangents()
 return surface.commit()

func install(parent,world):
 var mat=ShaderMaterial.new()
 mat.shader=preload("res://rim.gdshader")
 mat.set_shader_parameter("grass",preload("res://art/leaves_Diffuse.jpg"))
 mat.set_shader_parameter("grass_n",preload("res://art/leaves_nor_gl.jpg"))
 mat.set_shader_parameter("earth",preload("res://art/mud_Diffuse.jpg"))
 mat.set_shader_parameter("earth_n",preload("res://art/mud_nor_gl.jpg"))
 mat.set_shader_parameter("grit",preload("res://road/dirt_Diffuse.jpg"))
 for mesh in [land(),embankment()]:
  var obj=MeshInstance3D.new()
  obj.mesh=mesh
  obj.material_override=mat
  obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  parent.add_child(obj)
 # The original bank trees have level roots on the first 32 metres.
 # Add small groves on the rising slope, well outside the playable area.
 var rng=RandomNumberGenerator.new()
 rng.seed=4602
 var plants=[]
 for k in 3:
  for j in range(32):
   var along=rng.randf_range(-360.,360.) if k==0 else rng.randf_range(-462.,-8.)
   if k>0 and absf(along-RIVER)<34.:continue
   var d=rng.randf_range(39.,106.)
   for n in rng.randi_range(3,8):
    var x=along if k==0 else (EDGE+d)*(1 if k==1 else -1)
    var z=NORTH-d if k==0 else along
    x+=rng.randf_range(-13.,13.)
    z+=rng.randf_range(-13.,13.)
    if z>0. or absf(z-RIVER)<16.:continue
    plants.append([Vector3(x,height(x,z)-.86,bend(x,z)),rng.randf_range(10.,22.),n%3==0,rng.randi(),true])
 for side in [-1.,1.]:
  for i in 45:
   var x=side*(72.+i*5.6+rng.randf_range(-2.,2.))
   var z=rng.randf_range(34.,62.)
   plants.append([Vector3(x,-.12,z),rng.randf_range(8.,16.),i%3==0,rng.randi(),true])
 world.forest.stand(parent,plants)

func embankment():
 # A sloping earth cap over the concrete culvert, tapering into the fields.
 var mesh=SurfaceTool.new()
 mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
 var width=153
 var idx=0
 for j in 21:
  var z=29.5+j*.75
  for i in width:
   var x=float(i)-76.
   var u=absf(x)
   var ridge=(4.78+.77*sin(x*.114)+noise.get_noise_2d(x*4.,z*2.)*1.8)*(1.-smoothstep(39.,75.,u))
   var h=ridge*smoothstep(29.5,35.,z)*(1.-smoothstep(35.,40.4,z))
   h*=1.-smoothstep(36.,40.4,z)*(1.-smoothstep(4.,10.,u))
   mesh.set_uv(Vector2(x,z)*.12)
   mesh.add_vertex(Vector3(x,h-.08,z))
   if i>0 and j>0:
    for off in [-width-1,-width,-1,-1,-width,0]:mesh.add_index(idx+off)
   idx+=1
 mesh.generate_normals()
 mesh.generate_tangents()
 return mesh.commit()
