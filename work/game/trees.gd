extends RefCounted

# Each prototype has two indexed meshes. Store transforms directly so the
# entire drive can load without constructing a node for every trunk and crown.
var prototypes={}
var bark=StandardMaterial3D.new()
var foliage=ShaderMaterial.new()
var random=RandomNumberGenerator.new()
var wood=SurfaceTool.new()
var crown=SurfaceTool.new()
var wood_index=0
var crown_index=0

func mip(path):
 var texture:Texture2D=load(path)
 var img=texture.get_image()
 if img.has_mipmaps():return texture
 if img.is_compressed():img.decompress()
 img.generate_mipmaps()
 return ImageTexture.create_from_image(img)

func _init():
 bark.albedo_texture=mip("res://forest/furrow.jpg")
 bark.normal_enabled=true
 bark.normal_texture=mip("res://forest/furrow_normal.jpg")
 bark.normal_scale=.84
 bark.roughness_texture=mip("res://forest/furrow_rough.jpg")
 bark.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
 foliage.shader=preload("res://forest/leaves.gdshader")
 foliage.set_shader_parameter("sprays",mip("res://forest/sprays.png"))

func plant(parent:Node3D,pos:Vector3,height:float,evergreen:bool,seed_value:int):
 var variant=posmod(seed_value,2)+(2 if evergreen else 0)
 if !prototypes.has(variant):prototypes[variant]=grow(variant)
 var placement=transform_for(pos,height,seed_value)
 for i in 2:
  var obj=MeshInstance3D.new()
  obj.mesh=prototypes[variant][i]
  obj.material_override=bark if i==0 else foliage
  obj.transform=placement
  parent.add_child(obj)

func transform_for(pos,height,seed_value):
 var rot=float(posmod(seed_value,7919))/7919.*TAU
 var width=height*(.82+.37*float(posmod(seed_value,101))/100.)
 return Transform3D(Basis(Vector3.UP,rot)*Basis.from_scale(Vector3(width,height,width)),pos)

const ROAD_TILE=128.
func collect(tiles,width,pos,height,evergreen,seed_value):
 var variant=posmod(seed_value,2)+(2 if evergreen else 0)
 var key=Vector3i(floori(pos.x/width),variant,floori(pos.z/width))
 if !tiles.has(key):tiles[key]=[]
 tiles[key].append(transform_for(pos,height,seed_value))

func stand(parent,items):
 var tiles={}
 for item in items:
  if !item[4]:continue
  collect(tiles,80.,item[0],item[1],item[2],item[3])
 draw_tiles(parent,tiles,80.,158.,396.)

# Keep the original view distance for the sparse trees outside dense stands.
# Both halves of each tree use the same bounds and switch at the same time.
func draw_tiles(parent,tiles,width,split,limit):
 for key in tiles:
  var placement=tiles[key]
  for distant in [false,true]:
   var variant=key.y+(4 if distant else 0)
   if !prototypes.has(variant):prototypes[variant]=grow(variant)
   for i in 2:
    var mm=MultiMesh.new()
    mm.transform_format=MultiMesh.TRANSFORM_3D
    mm.mesh=prototypes[variant][i]
    mm.instance_count=placement.size()
    for j in placement.size():mm.set_instance_transform(j,placement[j])
    var obj=MultiMeshInstance3D.new()
    obj.multimesh=mm
    obj.material_override=bark if i==0 else foliage
    obj.custom_aabb=AABB(Vector3(key.x*width-14.,-2.,key.z*width-14.),Vector3(width+28.,32.,width+28.))
    if distant:
     obj.visibility_range_begin=split
     obj.visibility_range_end=limit
     obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    else:obj.visibility_range_end=split
    parent.add_child(obj)

func pick(a,b):return random.randf_range(a,b)
func radial(angle):return Vector3(cos(angle),0,sin(angle))

func grow(variant):
 var distant=variant>=4
 variant%=4
 random.seed=6215+variant
 wood.begin(Mesh.PRIMITIVE_TRIANGLES)
 crown.begin(Mesh.PRIMITIVE_TRIANGLES)
 wood_index=0
 crown_index=0
 var evergreen=variant>=2
 var centers=[Vector3.DOWN*.02]
 var radii=[.032 if evergreen else .045]
 var lean=radial(pick(0,TAU))*(.017 if evergreen else .065)
 for i in 11:
  var f=i*.1
  var point=Vector3.UP*(.045+f*(.925 if evergreen else .82))
  point+=lean*f+radial(f*9.)*sin(f*PI)*(.004 if evergreen else .021)
  centers.append(point)
  radii.append(lerpf(.018 if evergreen else .024,.0014,f))
 if distant:
  tube([centers[0],centers[3],centers[9]],[radii[0],radii[3],radii[9]],5)
  for i in 19:
   var t=i/18.
   var start=at(centers,lerpf(.2 if evergreen else .29,.96,t))
   var radius=(.225*(1.-t)+.025) if evergreen else (.26-.115*t)
   var tip=radial(i*2.4)*radius+Vector3.UP*(.07 if evergreen else .173)
   spray(start,tip,.196 if evergreen else .29,variant^2,.72+.31*t)
 else:
  tube(centers,radii,9)
  for i in 5:
   var outward=radial(i*TAU/5+pick(-.25,.25))
   tube([centers[1],outward*.036+Vector3.UP*.008,outward*pick(.06,.10)-Vector3.UP*.006],[.014,.011,.001],4)
  if evergreen:spruce(centers,variant-2)
  else:oak(centers,variant)
 wood.generate_tangents()
 var result=[wood.commit(),crown.commit()]
 wood.clear()
 crown.clear()
 return result

func at(centers,f):
 var n=clampi(int(f*10),0,9)
 return centers[n+1].lerp(centers[n+2],f*10.-n)

# Smooth, swept bark rings. Carry the same frame over each limb's bends.
func tube(points,radii,sides):
 var offset=pick(0.,1.)
 var u_span=clampf(radii[0]*TAU*7.,.12,1.)
 var along=0.
 var right=Vector3.RIGHT
 for i in points.size():
  var axis=(points[mini(i+1,points.size()-1)]-points[maxi(0,i-1)]).normalized()
  if absf(right.dot(axis))>.99:right=Vector3.FORWARD
  var front=axis.cross(right).normalized()
  right=front.cross(axis)
  if i>0:along+=points[i].distance_to(points[i-1])*7.
  for j in sides+1:
   var angle=TAU*j/sides
   var direction=right*cos(angle)+front*sin(angle)
   wood.set_normal(direction)
   wood.set_uv(Vector2(j*u_span/sides,offset-along))
   wood.add_vertex(points[i]+direction*radii[i])
   if i>0 and j>0:
    var previous=wood_index-sides-1
    for idx in [previous-1,wood_index-1,previous,previous,wood_index-1,wood_index]:
     wood.add_index(idx)
   wood_index+=1

# Two differently angled sprays share a twig, with a recessed, darker base.
func spray(start,reach,width,tile,light):
 var axis=reach.normalized()
 var side=axis.cross(Vector3.UP).normalized()
 if side.length_squared()<.5:side=Vector3.RIGHT
 var normal=(Vector3.UP*.8+axis).normalized()
 var shift=Vector2(tile%2,floori(tile*.5))*.5
 for k in 2:
  var extent=side.rotated(axis,k*1.32+pick(-.32,.32))*width*.5
  var end=start+reach+side*pick(-.13,.13)*width
  for j in 4:
   var sign_x=-1 if j%2==0 else 1
   var power=light*(.49 if j<2 else 1.24)
   crown.set_color(Color(power,power,power,0. if j<2 else 1.))
   crown.set_normal((normal+side*.46*sign_x).normalized())
   crown.set_uv(shift+Vector2(.002+.496*(j%2),.498 if j<2 else .002))
   crown.add_vertex((start if j<2 else end)+extent*sign_x)
  for idx in [0,2,1,1,2,3]:crown.add_index(crown_index+idx)
  crown_index+=4

func spruce(centers,tile):
 var angle=pick(0.,TAU)
 var base=.18 if tile==0 else .27
 for i in 60:
  angle+=2.4+pick(-.36,.36)
  var f=(i+pick(-.35,.35))/60.
  var p=at(centers,lerpf(base,.98,f))
  var r=radial(angle)
  var length=(.033+.181*pow(1.-f,.78))*pick(.75,1.17)
  var tip=p+(r+Vector3.UP*(pick(-.27,.11)+.64*f*f))*length
  var elbow=p.lerp(tip,.38)-Vector3.UP*length*pick(.05,.15)
  if i<32:tube([p,elbow,p.lerp(tip,.70)],[.0041,.0026,.0006],3)
  var start=p.lerp(elbow,.55) if i<32 else p
  spray(start,tip-start,length*pick(.54,.75),tile,pick(.7,1.)+.22*f)
  if i<47:
   var off=r.cross(Vector3.UP)
   for k in [-1.,1.]:
    var joint=start.lerp(tip,pick(.16,.51))
    var tuft=r*pick(.22,.41)+off*k*pick(.21,.39)-Vector3.UP*pick(.04,.31)
    spray(joint,tuft*length,length*pick(.32,.45),tile,pick(.64,.92)+.1*f)
 for i in 4:
  var p=at(centers,.92)
  spray(p,Vector3.UP*pick(.079,.127)+radial(i*1.57)*.03,.068,tile,1.)

func oak(centers,tile):
 var angle=pick(0.,TAU)
 for i in 12:
  var f=i/11.
  angle+=2.4+pick(-.47,.47)
  var p=at(centers,.26+.68*f)
  var r=radial(angle)
  var elbow=p+r*pick(.043,.09)*(1.-.65*f)+Vector3.UP*pick(.046,.113)*(1.-.65*f)
  var fork=elbow+r*pick(.084,.154)*(1.-.8*f)+Vector3.UP*pick(.038,.086)*(1.-.65*f)
  tube([p,elbow,fork],[.011-.006*f,.007-.004*f,.003],5)
  for j in 3:
   var direction=radial(angle+(j-1)*pick(.65,1.55))
   var joint=elbow.lerp(fork,1. if j==1 else pick(.15,.89))
   var twig=joint+direction*pick(.035,.089)+Vector3.UP*pick(.018,.081)
   var reach=(direction*pick(.46,1.06)+Vector3.UP*pick(.55,1.28)).normalized()
   var length=pick(.135,.215)*(1.-.26*f)
   tube([joint,twig,twig+reach*length*.49],[.0036,.0019,.0005],3)
   spray(twig,reach*length,length*pick(1.24,1.55),tile+2,pick(.68,1.06)+.19*f)
 spray(centers[-1],Vector3.UP*.15,.21,tile+2,1.)
