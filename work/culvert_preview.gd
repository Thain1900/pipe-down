extends SceneTree
func _initialize():call_deferred("preview")
func preview():
 var w=preload("res://scene.gd").new()
 root.add_child(w)
 w.mine_display.free()
 w.mirror.free()
 w.reflect.free()
 w.static_geo=w.node(w)
 w.concrete=w.pbr("cement",3.5,"b4b6b4")
 w.lampmat=w.glow("fac180","ff923d",2.15)
 w.plate=w.pbr("metal",3.)
 w.drain()
 var e=WorldEnvironment.new()
 w.add_child(e)
 e.environment=w.env
 var sky=Sky.new()
 var material=PanoramaSkyMaterial.new()
 material.panorama=load("res://art/cloud_hdri.hdr")
 sky.sky_material=material
 w.env.sky=sky
 w.env.background_mode=Environment.BG_SKY
 w.env.background_energy_multiplier=.48
 w.env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
 w.env.ambient_light_energy=.72
 w.env.tonemap_mode=Environment.TONE_MAPPER_ACES
 w.env.tonemap_exposure=.96
 w.env.tonemap_white=5.
 w.env.glow_enabled=true
 w.env.glow_intensity=.46
 w.env.fog_enabled=true
 w.env.fog_density=.0069
 w.env.fog_light_color=Color("859bad")
 w.env.fog_light_energy=.59
 w.env.ssao_enabled=true
 w.env.ssao_radius=1.15
 w.env.ssao_intensity=2.65
 w.env.ssao_light_affect=.36
 w.env.adjustment_enabled=true
 w.env.adjustment_saturation=.79
 w.env.adjustment_contrast=1.06
 w.add_child(w.sun)
 w.sun.rotation_degrees=Vector3(-39,-34,0)
 w.sun.light_color=Color("fff3d9")
 w.sun.light_energy=1.28
 w.sun.shadow_enabled=true
 w.add_child(w.cam)
 w.cam.current=true
 w.cam.near=.035
 w.tunnel.visible=true
 var p={"alive":true,"pos":Vector3(0,0,39.),"move":true}
 for i in 5:
  p.pos.z=[39.,38.79,38.37,24.8,15.2][i]
  var a=w.tunnel.follow(p,0,0,0,i in [2,3],1.)
  w.cam.position=a[0]
  w.cam.rotation=Vector3(a[2],a[1],a[3])
  w.cam.fov=a[4]
  for frame in 9:await process_frame
  var img=root.get_texture().get_image()
  img.save_png(ProjectSettings.globalize_path("res://../culvert_"+str(i)+".png"))
 quit()
