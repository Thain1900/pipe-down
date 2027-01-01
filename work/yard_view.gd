extends SceneTree
var sim=preload("res://match.gd").new()
var w=preload("res://scene.gd").new()
var folder=ProjectSettings.globalize_path("res://../yard_bake/")
func _init():go.call_deferred()
func shoot(key,eye,target,fov):
 var p=sim.players[0]
 p.pos=eye-Vector3.UP*1.56
 sim.aim(p,eye,target)
 for j in 6:
  w.sync(sim,0,p.yaw,p.pitch,false,.016)
  w.weapon.visible=false
  w.cam.fov=fov
  w.reflect.fov=fov
  await process_frame
 await RenderingServer.frame_post_draw
 var frame=root.get_texture().get_image()
 frame.save_png(folder+key+".png")
 print("Scene ",key," at ",eye," looking at ",target," calls ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))

func go():
 sim.start()
 sim.enter_pipe()
 sim.town()
 root.add_child(w)
 w.setup(sim)
 w.quality(true)
 var city=sim.city
 var counts=[]
 for id in 10:
  var n=0
  var dims=city.COURT_SIZE[id]
  for obj in city.courtyards:
   if obj[0]!=id:continue
   var front=Vector3.FORWARD.rotated(Vector3.UP,obj[2])
   var span=maxf(dims.y,dims.x*.72)
   var dist=span*1.64+dims.z*.42
   if id==1:dist+=.62
   var angle=[-.26,.99,-.49,-.35,.37,.29,-.44,.42,-.5,-.35][id]
   var look=obj[1]+Vector3.UP*(dims.y*.51)
   var eye=obj[1]+front.rotated(Vector3.UP,angle)*dist+Vector3.UP*(dims.y*.68+.61)
   if sim.contact.volume(eye,.26,.12) or city.inside(eye):continue
   if sim.contact.trace(eye,look)<dist-dims.length()*.49:continue
   if n>0 and city.ward(obj[1])<5:continue
   await shoot("part%d_%d"%[id,n],eye,look,40.)
   if id==6 and n==1:
    await shoot("street",obj[1]+front.rotated(Vector3.UP,1.02)*6.+Vector3.UP*1.75,look,62.)
   n+=1
   if n==2:break
  counts.append(n)
 for i in [0,3,5,6]:
  var b=city.sites[i*12+5]
  await shoot("ward%d"%i,b.pos+Vector3(22.,7.,34.),b.pos+Vector3(6.,0.,15.),59.)
 print("Samples ",counts)
 quit()
