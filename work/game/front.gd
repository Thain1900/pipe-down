extends Control
const Keyplate=preload("res://keyplate.gd")
const STEEL=preload("res://art/metal_Diffuse.jpg")
const CHALK=Color("f4f0df")
const AMBER=Color("ffc350")
const MUTED=Color("c3ccc5")
const INK=Color("0c1213f4")
var game
var fabric
var panel
var message
var choices=[]
var wing
var ship
var renderer
var shade=0.
var side=0.
var view=""
var age=0.
var chassis
var rain
var mix_hint
var save_timer=Timer.new()
var mono=SystemFont.new()
var level=0.
func setup(root):
 game=root
 add_child(save_timer)
 save_timer.one_shot=true
 save_timer.timeout.connect(game.mix.save)
 mono.font_names=["Consolas","Courier New"]
 mono.font_weight=700
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 fabric=ColorRect.new()
 add_child(fabric)
 fabric.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 fabric.mouse_filter=Control.MOUSE_FILTER_IGNORE
 fabric.material=ShaderMaterial.new()
 fabric.material.shader=preload("res://weather.gdshader")
 fabric.material.set_shader_parameter("poster",preload("res://art/title.png"))
 fabric.material.set_shader_parameter("steel",STEEL)
 chassis=Control.new()
 add_child(chassis)
 chassis.mouse_filter=Control.MOUSE_FILTER_IGNORE
 chassis.set_anchors_preset(Control.PRESET_CENTER)
 chassis.position=(size-Vector2(1440,810))*.5
 chassis.size=Vector2(1440,810)
 resized.connect(func():chassis.position=(size-Vector2(1440,810))*.5)
 rain=AudioStreamPlayer.new()
 rain.stream=game.mix.looped(preload("res://sfx/weather.wav"))
 rain.bus="Weather"
 rain.volume_db=-22.
 add_child(rain)
 flyby()
func flyby():
 renderer=SubViewport.new()
 renderer.own_world_3d=true
 renderer.transparent_bg=true
 renderer.size=Vector2i(380,230)
 renderer.msaa_3d=Viewport.MSAA_2X
 add_child(renderer)
 var model=preload("res://models.gd").new()
 renderer.add_child(model)
 ship=model.drone(model)
 var camera=Camera3D.new()
 renderer.add_child(camera)
 camera.fov=30.
 camera.position=Vector3(.1,.114,-.486)
 camera.look_at(Vector3.UP*.02)
 var light=DirectionalLight3D.new()
 renderer.add_child(light)
 light.rotation=Vector3(-1.15,-2.42,.22)
 light.light_energy=2.35
 var fill=OmniLight3D.new()
 renderer.add_child(fill)
 fill.position=Vector3(-.27,.3,-.28)
 fill.light_color=Color("b9d8f0")
 fill.light_energy=.47
 wing=TextureRect.new()
 chassis.add_child(wing)
 wing.mouse_filter=Control.MOUSE_FILTER_IGNORE
 wing.texture=renderer.get_texture()
 wing.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
func _process(dt):
 if !visible:return
 age+=dt
 var overlay=view in ["pause","results","debug"] or (view=="settings" and game.page=="play")
 var pulse=1.-exp(-dt*5.)
 side=lerpf(side,1. if game.choice==3 else 0.,pulse)
 shade=lerpf(shade,.69 if view!="menu" else .0,pulse)
 fabric.material.set_shader_parameter("cursor",get_local_mouse_position()/size-.5*Vector2.ONE)
 fabric.material.set_shader_parameter("faction",side)
 fabric.material.set_shader_parameter("page_shade",shade)
 if !overlay:
  var phase=fposmod(game.clock+1.8,14.)
  wing.visible=phase<9.2
  if wing.visible:
   var x=1480.-minf(1.,phase*.74)*445.-32.*phase-520.*pow(maxf(phase-6.,0.),1.56)
   var y=99.+17.*sin(phase*2.5)+18.*cos(phase*1.3)+pow(maxf(phase-6.,0.),2.)*38.
   wing.size=Vector2(158,95)*(1.+.06*sin(phase*1.6)+.66*maxf(phase-6.,0.))
   wing.position=Vector2(x,y)-wing.size*.5
   ship.rotation=Vector3(.13+.105*sin(phase*4.),.61+.37*cos(phase*2.),.15*sin(phase*3.7)-.17)
   for j in 4:
    var blade=ship.get_child(j+1)
    blade.rotation.y+=dt*(391.+j*3.)*(1. if j in [0,3] else -1.)
    blade.transparency=.55
 renderer.render_target_update_mode=SubViewport.UPDATE_ALWAYS if wing.visible and !overlay else SubViewport.UPDATE_DISABLED
 if overlay:
  if rain.playing:rain.stop()
 elif !rain.playing:rain.play()

func suspend():
 if is_instance_valid(game.preview_player):game.preview_player.queue_free()
 hide()
 rain.stop()
 renderer.render_target_update_mode=SubViewport.UPDATE_DISABLED
func label(s,x,y,sz=16,tone=CHALK,heading=false,code=false):
 var n=Label.new()
 panel.add_child(n)
 n.mouse_filter=Control.MOUSE_FILTER_IGNORE
 n.text=s
 n.position=Vector2(x,y)
 n.add_theme_font_override("font",game.big if heading else (mono if code else game.bold))
 n.add_theme_font_size_override("font_size",sz)
 n.add_theme_color_override("font_color",tone)
 n.add_theme_color_override("font_shadow_color",Color("060906af"))
 n.add_theme_constant_override("shadow_offset_y",2)
 return n
func rect(x,y,w,h,c):
 var line=ColorRect.new()
 panel.add_child(line)
 line.position=Vector2(x,y)
 line.size=Vector2(w,h)
 line.color=c
 line.mouse_filter=Control.MOUSE_FILTER_IGNORE
 return line
func plate(x,y,w,h):
 rect(x-2,y-2,w+4,h+4,Color("020709bd"))
 rect(x,y,w,h,INK)
 var skin=TextureRect.new()
 panel.add_child(skin)
 skin.texture=STEEL
 skin.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 skin.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
 skin.position=Vector2(x,y)
 skin.size=Vector2(w,h)
 skin.modulate=Color(.5,.62,.62,.19)
 skin.mouse_filter=Control.MOUSE_FILTER_IGNORE
 rect(x,y,w,1,Color("ffffff51"))
 rect(x,y,64,4,AMBER)
 rect(x,y+h-1,w,1,Color("ffffff23"))
func key(s,x,y,w,h,icon,action,extra="",hot=false):
 var n=Keyplate.new()
 panel.add_child(n)
 n.position=Vector2(x,y)
 n.size=Vector2(w,h)
 n.configure(game,s,icon,extra,hot,action)
 if view=="menu":
  n.position.x-=21
  n.modulate.a=0.
  var tween=n.create_tween().set_parallel()
  var delay=.032*level
  tween.tween_property(n,"position:x",float(x),.31).set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
  tween.tween_property(n,"modulate:a",1.,.22).set_delay(delay)
  level+=1.
 return n
func logotype():
 var logo=label("PIPE",63,64,116,CHALK,true)
 var lower=label("DOWN!",63,166,116,AMBER,true)
 var wear=ShaderMaterial.new()
 wear.shader=preload("res://ink.gdshader")
 wear.set_shader_parameter("scuff",preload("res://art/cement_Diffuse.jpg"))
 for line in [logo,lower]:
  line.material=wear
  line.rotation=-.028
  line.pivot_offset=Vector2(0,65)
  line.scale=Vector2(1.,1.)
 rect(69,54,35,4,AMBER)
 label("DRIPTON    /    5 v 3",117,44,16,CHALK,false,true)
 label("TWO RUNS     /     RAISE ALL FIVE FLAGS",69,313,16,CHALK,false,true)
func prompt(s):label(s,69,676,16,MUTED)
func open(id):
 if view=="settings" and is_instance_valid(game.preview_player):game.preview_player.queue_free()
 view=id
 age=0.
 level=0.
 show()
 game.screen.move_child(self,-1)
 if is_instance_valid(panel):
  panel.hide()
  panel.queue_free()
 panel=Control.new()
 chassis.add_child(panel)
 panel.size=Vector2(1440,810)
 panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var overlay=id in ["pause","results","debug"] or (id=="settings" and game.page=="play")
 fabric.visible=!overlay
 wing.visible=!overlay
 choices.clear()
 if overlay:rect(-3000,-1800,7440,4410,Color("050a0db9"))
 if !overlay:
  if id=="menu":logotype()
  else:
   rect(69,65,40,4,AMBER)
   label("PIPE DOWN!    /    DRIPTON",120,55,17,CHALK,false,true)
  rect(68,751,1303,1,Color("ffffff48"))
  label("PD    /    0.16     +      WINDOWS",69,766,14,MUTED,false,true)
  label("F11   FULLSCREEN",1227,766,14,MUTED,false,true)
 match id:
  "menu":main_menu()
  "settings":settings()
  "guide":guide()
  "join":join()
  "lobby":roster()
  "waiting":
   label("CONNECTING",67,123,68,CHALK,true)
   label(game.ip,70,227,24,AMBER,false,true)
   key("CANCEL",69,333,395,52,"back",func():game.leave(""))
  "loading":loading()
  "debug":debug_panel()
  "pause":paused()
  "results":results()
 panel.modulate.a=0.
 var intro=panel.create_tween().set_parallel()
 intro.tween_property(panel,"modulate:a",1.,.21)
 panel.position.y=10
 intro.tween_property(panel,"position:y",0.,.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
 if id=="loading":
  intro.kill()
  panel.modulate.a=1.
  panel.position.y=0
 queue_redraw()
func main_menu():
 key("PLAY WITH BOTS",69,366,359,69,"play",game.solo,"",true)
 key("HOST LAN",69,450,359,52,"host",game.lobby)
 key("JOIN LAN",69,513,359,52,"join",game.join_form)
 key("FIELD GUIDE",69,576,359,52,"book",func():open("guide"))
 key("SETTINGS",69,639,235,52,"settings",func():open("settings"))
 key("QUIT",316,639,112,52,"power",game.quit_game)
 label("OPENING SIDE",850,591,17,CHALK,false,true)
 rect(985,601,387,1,Color("ffffff6c"))
 choices.append(key("ORCS",850,624,254,90,"orc",func():select_side(0),"5    /    Attack",game.choice==0))
 choices.append(key("PIGS",1117,624,254,90,"pig",func():select_side(3),"3    /    Defend",game.choice==3))
 if game.status!="":
  plate(457,666,372,60)
  var msg=label(game.status,470,673,16,AMBER)
  msg.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
  msg.size=Vector2(349,53)
func select_side(index):
 game.choice=index
 for i in 2:
  choices[i].picked=index==i*3
  choices[i].queue_redraw()
 var current=choices[index/3]
 current.pivot_offset=current.size*.5
 current.scale=Vector2(.96,.96)
 current.create_tween().tween_property(current,"scale",Vector2.ONE,.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
func exit_settings():
 game.mix.save()
 open("pause" if game.page=="play" else "menu")

func fader(name,x,y,w):
 var mouse=name=="Sensitivity"
 var n=HSlider.new()
 panel.add_child(n)
 n.name=name
 n.position=Vector2(x,y)
 n.size=Vector2(w,34)
 n.min_value=25 if mouse else 0
 n.max_value=200 if mouse else 100
 n.step=1
 n.value=game.mix.sensitivity if mouse else game.mix.levels[name]
 n.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
 for style in ["slider","grabber_area","grabber_area_highlight"]:
  var track=StyleBoxFlat.new()
  track.bg_color=Color("455154") if style=="slider" else (AMBER if style=="grabber_area" else CHALK)
  track.content_margin_top=3
  track.content_margin_bottom=3
  n.add_theme_stylebox_override(style,track)
 for icon in ["grabber","grabber_highlight"]:
  var handle=GradientTexture2D.new()
  handle.width=12
  handle.height=24
  handle.fill_to=Vector2(0,1)
  handle.gradient=Gradient.new()
  handle.gradient.colors=PackedColorArray([CHALK,AMBER if icon=="grabber_highlight" else Color("bdc4bc")])
  n.add_theme_icon_override(icon,handle)
 var value=label("%3d%%"%int(n.value),x+w+16,y+5,17,AMBER,false,true)
 n.value_changed.connect(func(v):
  value.text="%3d%%"%int(v)
  if mouse:game.mix.sensitivity=int(v)
  else:game.mix.level(name,v)
  if name=="Master":update_mix_hint()
  save_timer.start(.2))

func update_mix_hint():
 var muted=game.mix.muted or game.mix.levels.Master==0
 mix_hint.text="Master muted" if game.mix.muted else ("Master at zero" if muted else "TEST previews each channel. Changes save automatically.")
 mix_hint.add_theme_color_override("font_color",AMBER if muted else MUTED)

func settings():
 plate(68,117,462,580)
 plate(554,117,817,580)
 label("SETTINGS",102,147,52,CHALK,true)
 label("VIDEO",104,233,17,AMBER,false,true)
 key("GRAPHICS",104,271,390,52,"settings",game.flip_graphics,"HIGH" if game.hi else "LIGHT")
 label("Light reduces shadows and reflection resolution.",105,334,16,MUTED)
 key("DISPLAY",104,380,390,52,"settings",func():game.toggle_screen();open("settings"),"FULLSCREEN" if get_window().mode==Window.MODE_FULLSCREEN else "WINDOWED")
 label("MOUSE SENSITIVITY",104,467,17,AMBER,false,true)
 fader("Sensitivity",104,505,321)
 key("BACK",104,598,390,58,"back",exit_settings,"ESC")
 label("SOUND MIXER",590,150,43,CHALK,true)
 key("UNMUTE" if game.mix.muted else "MUTE ALL",1024,161,146,36,"seat",game.flip_sound)
 key("RESET MIX",1185,161,148,36,"seat",func():game.mix.reset();open("settings"))
 var titles=["Master","Footsteps","Combat","Vehicles","Drones","Weather","Pigs & flags","Interface"]
 for i in titles.size():
  var channel=game.mix.CHANNELS[i]
  var y=235+i*49
  rect(590,y-6,742,1,Color("ffffff1d"))
  label(titles[i],592,y+4,19,AMBER if i==0 else CHALK)
  fader(channel,760,y,395)
  key("TEST",1244,y+1,86,30,"seat",game.preview_audio.bind(channel))
 mix_hint=label("",592,640,16,MUTED)
 update_mix_hint()
func guide():
 plate(68,111,945,593)
 label("FIELD GUIDE",104,133,49,CHALK,true)
 label("Fastest capture wins. Three players per side swap roles after the first run. Two orcs attack twice.",105,207,18,MUTED)
 var notes=[
  ["01   /   ROAD","E   Board or jump out     •     1–3   Seats     •     Space   Brake     •     M   Map","Cross a depot on foot or by car to save it. Off-road mines are buried inside signed fields."],
  ["02   /   DRAIN","W   Crawl     •     S   Back up     •     Hold RMB   First person     •     1–3   Exit","The first orc through brings the crew into town. Choose west, center or east before then."],
  ["03   /   FLAGS","A + B   →   C + D   →   E     •     Hold E for 15s. Saves every 2s. Orcs respawn after 15s.","Pigs move twice as fast. Aim and press F to copy scenery. Firing locks copying for 30s."],
  ["04   /   FPV","Wheel   Select pad     •     Q   Launch or recall     •     Shift   Boost     •     R   Auto","Space rises and Ctrl dives. Drone cooldown is 4s on the road and 10s in town."]]
 for j in 4:
  var y=252+j*89
  label(notes[j][0],105,y,17,AMBER,false,true)
  label(notes[j][1],105,y+23,17,CHALK)
  label(notes[j][2],105,y+47,16,MUTED)
 key("BACK",105,621,282,50,"back",game.menu)
 label("Rifle    •    Hold RMB to aim. R reloads from reserve.",412,621,16,CHALK)
 label("Turret    •    Hold RMB and scroll for 2×, 4× or 6×.",412,647,16,MUTED)
func join():
 plate(68,133,530,476)
 label("JOIN LAN",103,162,55,CHALK,true)
 label("Enter the host’s local IPv4 address",106,250,19,MUTED)
 var edit=LineEdit.new()
 panel.add_child(edit)
 game.input_box=edit
 edit.position=Vector2(105,301)
 edit.size=Vector2(454,61)
 edit.add_theme_font_override("font",mono)
 edit.add_theme_font_size_override("font_size",25)
 edit.add_theme_color_override("caret_color",AMBER)
 for variant in ["normal","focus"]:
  var box=StyleBoxFlat.new()
  box.bg_color=Color("090e10")
  box.content_margin_left=17
  box.border_color=AMBER if variant=="focus" else MUTED
  box.border_width_bottom=2
  edit.add_theme_stylebox_override(variant,box)
 edit.placeholder_text="192.168.1.25"
 edit.grab_focus()
 edit.text_submitted.connect(func(_s):game.join_game())
 message=label("",105,372,16,AMBER)
 key("CONNECT",105,420,450,63,"join",game.join_game,"",true)
 key("BACK",105,505,450,52,"back",game.menu)
func roster():
 plate(68,123,728,569)
 label("LAN LOBBY",103,148,56,CHALK,true)
 var humans=game.slots.values()
 var empty=game.vacant()
 var bots=8-humans.size()-empty.size()
 label("%d / 8 ONLINE    •    %d %s"%[humans.size(),bots,"BOT" if bots==1 else "BOTS"],483,178,19,AMBER,false,true)
 var addresses=[]
 for addr in IP.get_local_addresses():
  if addr.count(".")==3 and !addr.begins_with("127.") and !addr.begins_with("169."):addresses.append(addr)
 var host_ip=", ".join(addresses) if game.host else game.ip
 if "--screens" in game.args:host_ip="192.168.1.25"
 var info=label("HOST    /    "+host_ip,106,237,17,MUTED,false,true)
 info.size.x=654
 info.clip_text=true
 info.tooltip_text=host_ip
 info.mouse_filter=Control.MOUSE_FILTER_PASS
 for side_id in 2:
  var x=105+side_id*339
  var color=Color("99e1c8") if !side_id else Color("ffa895")
  label("PIGS    /    DEFEND" if side_id else "ORCS    /    CAPTURE",x,290,19,color,false,true)
  var row=0
  for i in ([3,4,5] if side_id else [0,1,2,6,7]):
   var y=328+row*40
   rect(x,y,313,36,Color("303a37" if i==game.my else "0a1315ba"))
   var human=i in humans
   var vacant=i in empty
   label("P%d"%(i+1),x+12,y+7,16,color if human else MUTED,false,true)
   if human:
    label("YOU" if i==game.my else "PLAYER",x+54,y+6,16,AMBER if i==game.my else CHALK)
    if game.slots[1]==i:label("HOST",x+250,y+8,14,AMBER,false,true)
   else:
    label("EMPTY" if vacant else "BOT",x+54,y+6,16,MUTED if vacant else CHALK)
    if game.host:
     key("ADD BOT" if vacant else "REMOVE",x+133,y+2,93,30,"seat",game.set_bot.bind(i,vacant))
    key("TAKE",x+234,y+2,75,30,"seat",game.take_seat.bind(i))
   row+=1
 label("P7 and P8 attack in both runs.",446,454,16,MUTED)
 if game.host and humans.size()<8:
  key("CLEAR BOTS",445,490,151,32,"seat",game.set_all_bots.bind(false))
  key("FILL BOTS",605,490,151,32,"seat",game.set_all_bots.bind(true))
 var missing=game.missing_attackers()
 if missing:
  label("Run %d needs an attacker. Take a seat or add a bot in %s."%[missing,"P1–P3 or P7–P8" if missing==1 else "P4–P8"],105,546,16,AMBER)
 else:
  label("Friends replace bots first. Select TAKE to switch seats before the match.",105,546,16,MUTED)
 if game.host:
  var start=key("START MATCH",105,592,345,61,"play",game.start_match,"",true)
  if missing:
   start.disabled=true
   start.modulate.a=.4
 else:label("Waiting for host…",105,607,20,AMBER)
 key("LEAVE",474,592,283,61,"back",func():game.leave(""))
func loading():
 var pig=game.sim.players[game.my].pig
 plate(68,351,660,330)
 label("COLDWATER",102,374,60,CHALK,true)
 label("12 DISTRICTS     /     9.48 KM TO DRIPTON",104,466,17,AMBER,false,true)
 label("PIGS   /   Protect the five flag sites" if pig else "ORCS   /   Raise all five flags in Dripton",104,517,22)
 label("Wheel   Pick pad     •     Q   Launch FPV     •     Shift   Boost" if pig else "E   Board or exit     •     1–3   Seats     •     M   Map",104,561,18,MUTED)
 label("PREPARING MATCH",105,622,16,AMBER,false,true)
 rect(289,630,390,3,Color("ffffff38"))
 var light=rect(289,629,84,5,AMBER)
 var tw=light.create_tween().set_loops()
 tw.tween_property(light,"position:x",594.,1.)
 tw.tween_property(light,"position:x",289.,1.)
func paused():
 plate(458,97,524,615)
 label("MATCH MENU" if game.online else "PAUSED",496,128,53,CHALK,true)
 label("LAN match continues" if game.online else "Solo match suspended",498,206,17,MUTED)
 key("RESUME",497,265,445,65,"play",game.pause_toggle,"",true)
 key("GRAPHICS",497,350,445,52,"settings",game.flip_graphics,"G    /    "+("HIGH" if game.hi else "LIGHT"))
 key("SETTINGS",497,419,445,52,"settings",func():open("settings"),"S    /    "+("UNMUTE" if game.mix.muted else "MUTE"))
 key("RESTORE MATCH" if game.lab.active() else "MAIN MENU",497,488,445,52,"back",func():
  if game.lab.active():game.lab.restore(game)
  else:game.leave(""),"F8" if game.lab.active() else "M")
 key("DEBUG TOOLS",497,557,445,52,"book",func():game.lab.open(game),"F3")
 label("WASD   Move     •     M   Map     •     Q   Drone     •     F   Copy",498,635,16,MUTED)
func results():
 if game.lab.active():
  plate(420,191,600,429)
  label("DEBUG    /    "+game.lab.title,460,235,18,AMBER,false,true)
  label("TEST COMPLETE",457,273,56,CHALK,true)
  label("Your original solo match is still paused.",460,366,19,MUTED)
  key("RESTORE MATCH",461,422,511,63,"back",func():game.lab.restore(game),"F8",true)
  key("RETRY",461,504,511,51,"play",func():game.lab.repeat(game),"F6")
  return
 var s=game.sim
 var p=s.players[game.my]
 var winner="ASH WINS" if s.first<s.t else ("MOSS WINS" if s.t<s.first else "DRAW")
 plate(357,142,726,525)
 label("RUN    %02d / 02      +      DRIPTON"%s.round_no,394,173,17,AMBER,false,true)
 label("FIRST RUN COMPLETE" if s.round_no==1 else winner,392,213,59,CHALK,true)
 for i in 2:
  var x=395+334*i
  rect(x,316,316,93,Color("0c1515ce"))
  label("ASH" if !i else "MOSS",x+18,328,17,AMBER,false,true)
  var value=game.hud.duration(s.first if !i else s.t)
  label(value if !i or s.round_no==2 else "UP NEXT",x+17,351,35,CHALK,true)
 label("YOUR RUN     /     %s     •     %d ELIMINATIONS     •     %d DEATHS"%["PIG" if p.pig else "ORC",p.kills,p.deaths],396,447,17,MUTED,false,true)
 if game.host:key("SWAP SIDES" if s.round_no==1 else "REMATCH",395,513,371,66,"next",game.next_run,"",true)
 else:label("Waiting for host…",395,527,21,AMBER)
 key("MAIN MENU",791,513,252,66,"back",func():game.leave(""))
 label("ENTER   Continue" if game.host else "The host selects the next run.",397,609,16,MUTED,false,true)


func debug_panel():
 var tools=game.lab
 var testing=tools.active()
 var net=game.online
 plate(192,54,1056,702)
 label("DEBUG",231,78,54,CHALK,true)
 var state="LAN    /    READ ONLY" if net else ("TEST    /    "+tools.title if testing else "SOLO    /    PAUSED")
 label(state,403,106,19,AMBER,false,true)
 key("RESUME",980,88,225,56,"play",func():tools.resume(game),"",true)
 rect(232,165,972,1,Color("ffffff35"))
 label("MATCH DATA" if net else "TEST SCENES",232,184,18,AMBER,false,true)
 label("DIAGNOSTICS" if net else "TEST CONTROLS",752,184,18,AMBER,false,true)
 rect(719,188,1,483,Color("ffffff34"))
 if net:
  var rows=tools.info(game)
  for j in rows.size():label(rows[j],233,237+j*39,20,CHALK,false,true)
  label("LAN play continues while this panel is open.",233,517,18,MUTED)
  label("Start a solo match to use test scenes.",233,552,18,MUTED)
 else:
  var change=func(dir):tools.pick(game,dir)
  key("PREV",232,225,117,49,"back",change.bind(-1))
  rect(359,225,220,49,Color("0a1113ed"))
  var district="%02d   "%(tools.district+1)+game.sim.DISTRICTS[tools.district].to_upper()
  var district_label=label(district,359,236,20,CHALK,true)
  district_label.size.x=220
  district_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
  key("NEXT",589,225,111,49,"next",change.bind(1))
  var prompts=["ROAD   /   ORC","ROAD   /   PIG","NEXT DEPOT" if tools.district<11 else "DRAIN ENTRY","DRAIN   /   ORC","TOWN   /   ORC","TOWN   /   PIG"]
  for j in 6:
   var y=283+53*j+(66 if j>=4 else 0)
   key(tools.SCENES[j],232,y,468,45,"play",tools.scenario.bind(game,j),prompts[j])
  var change_ward=func(dir):tools.pick_ward(game,dir)
  key("PREV",232,501,117,49,"back",change_ward.bind(-1))
  rect(359,501,220,49,Color("0a1113ed"))
  var ward="%02d   "%(tools.ward+1)+game.sim.city.names[tools.ward].to_upper()
  var ward_label=label(ward,359,512,20,AMBER,true)
  ward_label.size.x=220
  ward_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
  key("NEXT",589,501,111,49,"next",change_ward.bind(1))
  label("Select a neighborhood to try either town scene.",232,667,16,MUTED)
 var toggle=func(field):tools.toggle(game,field)
 key("LIVE STATS",752,225,453,49,"settings",toggle.bind("metrics"),"F4    /    "+("ON" if tools.metrics else "OFF"))
 if !net:
  key("BOT INPUT",752,284,453,49,"settings",toggle.bind("idle"),"F9    /    "+("IDLE" if tools.idle else "ON"))
  key("SIMULATION",752,343,453,49,"settings",toggle.bind("slow"),"F7    /    "+("0.25x" if tools.slow else "1x"))
  key("PLAYER + CAR SHIELD",752,402,453,49,"settings",toggle.bind("shield"),"ON" if tools.shield else "OFF")
  key("AMMO + DRONE REFILL",752,461,453,49,"settings",toggle.bind("supplies"),"ON" if tools.supplies else "OFF")
  key("SAVE",752,530,216,49,"book",tools.mark.bind(game),"F5")
  if testing:
   key("RETRY",980,530,225,49,"back",tools.repeat.bind(game),"F6")
   key("RESTORE MATCH",752,592,453,53,"back",tools.restore.bind(game),"F8")
   label("F5   Save here      /      Saved at "+game.hud.duration(tools.retry.sim[0]),752,664,16,MUTED)
  else:
   label("F5   Save a retry point at your current position.",753,602,17,CHALK)
   label("F8   Return to this match after testing.",753,635,17,MUTED)
 else:
  label("F4 toggles local performance and player stats.",752,303,17,MUTED)
  label("No test controls are active on the network.",752,340,17,MUTED)
 var help="F3   Close    /    LAN diagnostics" if net else "Solo tests keep a separate copy of your current run."
 label(help,233,709,16,MUTED)
 var copy=key("COPY STATS",975,691,230,44,"book",func():pass)
 copy.pressed.connect(func():
  DisplayServer.clipboard_set(tools.report(game))
  copy.caption="COPIED"
  copy.queue_redraw())

