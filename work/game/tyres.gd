extends Node3D
# World space spray, road dust and thrown grit use two pooled draws.
var points=[]
var packs=[]
var rng=RandomNumberGenerator.new()
var previous=[Vector3.ZERO,Vector3.ZERO]
var last=-1.
const LIMIT=800
func _ready():
 rng.seed=142
 for mist in [false,true]:
  var obj=MultiMeshInstance3D.new()
  add_child(obj)
  var mm=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.use_colors=true
  if mist:mm.mesh=QuadMesh.new()
  else:
   var droplet=SphereMesh.new()
   droplet.radial_segments=6
   droplet.rings=3
   mm.mesh=droplet
  mm.instance_count=LIMIT
  mm.visible_instance_count=0
  obj.multimesh=mm
  obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  var m=StandardMaterial3D.new()
  m.vertex_color_use_as_albedo=true
  m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
  m.roughness=.46
  if mist:
   m.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
   m.billboard_keep_scale=true
   m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
   var image=Image.create(64,64,false,Image.FORMAT_RGBA8)
   for y in 64:
    for x in 64:
     var d=Vector2(x-31.5,y-31.5).length()/32.
     image.set_pixel(x,y,Color(1,1,1,pow(maxf(0.,1.-d*d),2.15)*rng.randf_range(.82,1.)))
   var tex=ImageTexture.create_from_image(image)
   m.albedo_texture=tex
  obj.material_override=m
  packs.append(mm)

func update(s,eye):
 if last==s.t:return
 var delta=s.t-last
 if delta<0. or delta>.25 or s.stage!=0:points.clear()
 last=s.t
 var dt=clampf(delta,.0,.08)
 for k in 2:
  var v=s.cars[k]
  var old=previous[k]
  previous[k]=v.pos
  var speed=absf(v.speed)
  if s.stage!=0 or v.pos.distance_to(eye)>99 or speed<1.6:continue
  if old.distance_to(v.pos)>5.:old=v.pos
  var pace=speed/25.
  var side=Vector3.RIGHT.rotated(Vector3.UP,v.yaw)
  var back=Vector3.BACK.rotated(Vector3.UP,v.yaw)
  for wheel in 4:
   var sign_x=1 if wheel>=2 else -1
   var r=side*sign_x
   var contact=r*1.058+back*(1.36 if wheel%2 else -1.36)
   var pos=v.pos+contact
   var ground=s.roads.sample(pos)
   var water=ground.y
   var loose=ground.x!=2.
   var flow=clampf(water+v.splash*.51,0.,1.)
   var strength=pace*(water*1.91+flow*.59+(.56 if loose else .0)+.77*v.slip)
   if strength<=.01:continue
   var count=floori(strength*219.*dt+rng.randf())
   for i in count:
    if points.size()>=LIMIT:break
    var spray=flow>.12
    var haze=rng.randf()<(.23 if spray else .51)
    var start=old.lerp(v.pos,rng.randf())+contact+Vector3.UP*.145+r*rng.randf_range(-.095,.18)
    var vel=r*rng.randf_range(.85,6.65)*(flow+.25)*pace+Vector3.UP*rng.randf_range(.6,5.7)*(.27+.98*flow)*pace+back*rng.randf_range(-.25,.16)*v.speed
    var life=rng.randf_range(.35,.89) if haze else rng.randf_range(.27,.62)
    var color=Color(.68,.78,.84,.49 if haze else .82) if spray else Color(.35,.264,.172,.52)
    if ground.x==2. and !spray:color=Color(.46,.48,.52,.22)
    var radius=rng.randf_range(.26,.73) if haze else rng.randf_range(.012,.038)
    points.append([start,vel,life,life,color,radius,int(haze)])
 var n=[0,0]
 for j in range(points.size()-1,-1,-1):
  var f=points[j]
  f[2]-=dt
  if f[2]<=0 or f[0].y<.015:
   points[j]=points.back()
   points.pop_back()
   continue
  var mist=f[6]
  var alpha=f[2]/f[3]
  f[0]+=f[1]*dt
  if mist:f[1]*=exp(-dt*4.7)
  else:f[1].y-=dt*13.8
  var basis=Basis.IDENTITY
  if mist:basis=basis.scaled(Vector3.ONE*f[5]*(2.3-1.71*alpha))
  else:basis=Basis(Quaternion(Vector3.UP,f[1].normalized()))*Basis.from_scale(Vector3(1.,2.67,1.)*f[5])
  packs[mist].set_instance_transform(n[mist],Transform3D(basis,f[0]))
  var color=f[4]
  color.a*=alpha
  packs[mist].set_instance_color(n[mist],color)
  n[mist]+=1
 for i in 2:packs[i].visible_instance_count=n[i]

