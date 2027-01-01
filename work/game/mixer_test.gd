extends SceneTree
var errors=0
class Stage:
 extends Node3D
 var cam=Camera3D.new()
 var flying=-1
 func _ready():add_child(cam)

func check(ok,what):
 print("PASS " if ok else "FAIL ",what)
 if !ok:errors+=1
func _init():
 run.call_deferred()
func run():
 var game=preload("res://main.gd").new()
 root.add_child(game)
 game.set_process(false)
 game.set_physics_process(false)
 var mix=game.mix
 var path="user://test-audio.cfg"
 mix.setup(path)
 mix.reset()
 var idx=AudioServer.get_bus_index("Footsteps")
 check(is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(idx)),.25),"walking gain is one quarter")
 mix.level("Vehicles",33)
 mix.level("Combat",0)
 mix.sensitivity=165
 mix.toggle()
 var readback=preload("res://mixer.gd").new()
 readback.setup(path)
 check(readback.levels.Vehicles==33 and readback.sensitivity==165 and AudioServer.is_bus_mute(0),"saved mix, mouse sensitivity and master mute")
 mix.toggle()
 check(!AudioServer.is_bus_mute(0) and AudioServer.is_bus_mute(AudioServer.get_bus_index("Combat")),"master toggle retains muted channel")
 mix.reset()
 game.world=Stage.new()
 game.add_child(game.world)
 game.sim.start()
 game.audio_setup()
 for channel in mix.CHANNELS:
  game.preview_audio(channel)
  check(game.preview_player.bus==channel and game.preview_player.stream!=null,"test cue "+channel)
 for id in ["diesel","weather","rotors","airflow","spray","rumble"]:
  var track=game.sounds[id]
  check(track.loop_end>0 and track.loop_end==roundi(track.get_length()*track.mix_rate),"full loop "+id)
 check(game.sounds.weather.loop_end==372000 and game.sounds.diesel.loop_end==132000,"stereo rain and diesel use all source frames")
 var p=game.sim.players[0]
 game.world.cam.position=p.pos
 game.hear(p)
 p.move=true
 game.sim.t=.4
 p.pos.x+=1.6
 game.hear(p)
 var step=game.world.get_child(-1)
 check(step.bus=="Footsteps" and step.volume_db==-20.,"walking routed correctly")
 var count=game.world.get_child_count()
 game.sim.t=.9
 p.vy=3.
 p.pos.x+=1.7
 game.hear(p)
 check(game.world.get_child_count()==count,"no steps in the air")
 p.pos=game.sim.cars[0].pos
 game.sim.board(p,0)
 game.hear(p)
 check(game.motors[0].playing and game.sim.fx[-1][0]=="door","driver starts engine and closes door")
 game.sim.jump_out(p)
 check(game.sim.fx[-1][0]=="latch","vehicle exit")
 game.sim.enter_pipe()
 game.hear(p)
 game.sim.t+=1.
 p.pos.z-=.8
 p.move=true
 game.hear(p)
 check(!game.motors[0].playing and game.world.get_child(-1).stream in game.sounds.crawl,"pipe uses fabric movement")
 game.ui=preload("res://front.gd").new()
 game.screen.add_child(game.ui)
 game.ui.setup(game)
 game.ui.open("settings")
 game.ui.panel.get_node("Footsteps").value=42
 game.ui.panel.get_node("Sensitivity").value=135
 game.ui.exit_settings()
 readback.setup(path)
 check(game.ui.view=="menu" and readback.levels.Footsteps==42 and readback.sensitivity==135,"sliders update and persist")
 game.page="play"
 game.escape=true
 game.ui.open("settings")
 game.ui.exit_settings()
 check(game.ui.view=="pause" and game.escape,"in-game settings return to pause")
 game.queue_free()
 await create_timer(.3).timeout
 DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
 print("TOTAL ERRORS ",errors)
 quit(errors)
