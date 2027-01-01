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
 root.msaa_3d=Viewport.MSAA_4X
 for q in s.players:q.alive=false
 w.sync(s,0,0.,0.,false,.1)
 w.cam.near=.009
 w.rain.visible=false
 var air=w.flyers[3]
 air.visible=true
 air.position=Vector3(1,1.43,s.BASE-6)
 air.rotation=Vector3(.02,.14,-.075)
 var attr=CameraAttributesPractical.new()
 attr.dof_blur_far_enabled=true
 attr.dof_blur_far_distance=.64
 attr.dof_blur_far_transition=.76
 attr.dof_blur_amount=.28
 w.cam.attributes=attr
 var soft=OmniLight3D.new()
 w.add_child(soft)
 soft.position=air.position+Vector3(.41,.43,-.33)
 soft.light_color=Color("ffecd7")
 soft.light_energy=.29
 soft.omni_range=1.1
 for j in 4:air.get_child(j+1).rotation.y=j*.93
 await photo("micro",air.position+Vector3(.307,.165,-.334),air.position+Vector3.UP*.018,29.)
 await photo("body",air.position+Vector3(-.21,.12,-.31),air.position+Vector3.UP*.018,36.)
 w.cam.attributes=null
 air.visible=false
 soft.visible=false
 root.msaa_3d=Viewport.MSAA_DISABLED
 var z=s.BASE-457
 var x=s.lane(z)
 w.env.fog_density=.0034
 await photo("stand",Vector3(x-33,78,z+72),Vector3(x-72,0,z-16),57.)
 w.env.fog_density=.0069
 await photo("timberline",Vector3(x-2,2.1,z),Vector3(s.lane(z-29)-8.,1.65,z-29),64.)
 var index=s.roads.hidden_count
 var near=Vector3.ZERO
 for j in range(index,s.roads.mines.size()):
  var m=s.roads.mines[j]
  if absf(m.z-z)<225 and absf(m.x-s.lane(m.z))<27 and m.x>s.lane(m.z):
   near=m
   break
 w.mine_display.sync(s.roads,near,{})
 await photo("scatter",near+Vector3(1.43,.72,2.2),near+Vector3.UP*.32,52.)
 quit()
func photo(id,pos,goal,angle):
 for c in w.sections:c[0].visible=absf(c[1]-pos.z)<594
 w.cam.position=pos
 w.cam.look_at(goal)
 w.cam.fov=angle
 w.reflect.fov=angle
 w.reflect.position=pos*Vector3(1,-1,1)
 w.reflect.look_at(goal*Vector3(1,-1,1))
 for i in 12:await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../"+id+".png"))
 print("Rendered ",id)
