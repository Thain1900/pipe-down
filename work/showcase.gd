extends SceneTree
var s
var w
func _initialize():call_deferred("shoot")
func shoot():
 s=preload("res://match.gd").new()
 s.start()
 w=preload("res://scene.gd").new()
 root.add_child(w)
 w.setup(s)
 w.quality(true)
 for i in 8:s.players[i].alive=i in [0,3]
 var z=3.86
 var p=s.players[0]
 var pig=s.players[3]
 p.pos=Vector3(-.59,0,z)
 pig.pos=Vector3(.59,0,z)
 p.yaw=PI+.44
 pig.yaw=PI-.32
 await frame("pair",Vector3(0,1.34,7.91),Vector3(0,.99,z),31.)
 await frame("portrait",Vector3(0,1.51,6.49),Vector3(0,1.456,z),30.)
 await frame("grip",Vector3(.005,1.445,5.48),Vector3(-.611,1.24,4.15),23.)
 await frame("rucksacks",Vector3(1.,1.41,.05),Vector3(0,1.05,z),32.)
 pig.crouch=true
 p.crouch=true
 for i in 11:w.sync(s,2,0.,0.,false,.04,3)
 await frame("crouch",Vector3(1.82,1.12,6.71),Vector3(.09,.76,z),33.)
 p.alive=false
 pig.alive=false
 var a=s.cars[0]
 var b=s.cars[1]
 z=7482.
 var x=s.lane(z)
 a.pos=Vector3(x-1,0,z)
 b.pos=Vector3(x+3.22,0,z+1.31)
 a.yaw=.43
 b.yaw=-.45
 await frame("fleet",Vector3(x+2.22,2.13,z-11.75),Vector3(x+1.14,1.3,z),32.)
 z=6800.
 x=s.lane(z)
 a.pos=Vector3(x+1,0,z)
 a.yaw=-.31
 await frame("dirt",Vector3(x-4,1.64,z-7.),Vector3(x+1,1.29,z),37.)
 await frame("track",Vector3(x-2,1.27,z+6.7),Vector3(x+1,1.61,z-9),58.)
 z=6690.
 x=s.lane(z)
 await frame("forest",Vector3(x+8,1.32,z),Vector3(x+17,3.95,z-22),62.)
 quit()
func frame(id,pos,target,fov):
 w.sync(s,2,0.,0.,false,.06,3)
 for c in w.sections:c[0].visible=absf(c[1]-pos.z)<471.
 for a in w.actors:w.layers(a[0],1)
 w.cam.fov=fov
 w.reflect.fov=fov
 w.rain.visible=false
 w.cam.position=pos
 w.cam.look_at(target)
 w.reflect.position=pos*Vector3(1,-1,1)
 w.reflect.look_at(target*Vector3(1,-1,1))
 for j in 7:await process_frame
 var pic=root.get_texture().get_image()
 pic.save_png(ProjectSettings.globalize_path("res://../"+id+".png"))
 print("Rendered ",id)
