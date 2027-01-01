extends Node3D
const PORT=27481
const GOLD=Color("ffca54")
const INK=Color("10191e")
const WHITE=Color("eef4f1")
const PALE=Color("adcccd")
var sim=preload("res://match.gd").new()
var world
var lab=preload("res://debug_tools.gd").new()
var force_map=false
var page="menu"
var host=true
var online=false
var peer
var slots={}
const SEAT_ORDER=[0,3,1,4,2,5,6,7]
# A seat's fallback only applies while nobody is sitting there.
var no_bot=[]
var my=0
var choice=0
var ready_ids={}
var commands={}
var last_input={}
var queue={}
var status=""
var input_box
var screen=CanvasLayer.new()
var ui
var hud
var big
var bold
var hi=true
var mix=preload("res://mixer.gd").new()
var mouse=Vector2.ZERO
var turret_zoom=4
var preview_aim=false
var key=0
var sel=-1
var clicked=false
var escape=false
var args=OS.get_cmdline_user_args()
var sounds={}
var loops=[]
var engines=[]
var motors=[]
var movement={}
var next_drip=0.
var preview_player
var receiver
var footsteps=0.
var interp_t=0
var last_camera=Vector3.ZERO
var clock=0.
var prev=-1
var seen=-1
var last_seat=-1
var test=false
var headless=false
var test_started=false
var auto_mode=""
var autopause=0.
var score_age=0.
var spectate=0
var net_tick=0
var prior_drone=false
var mouse_grace=0.
var laststate=""
var ip="127.0.0.1"
var timeout=0.
var parts={}
var load_stamp=0.

func _ready():
 headless=DisplayServer.get_name()=="headless"
 add_child(screen)
 big=SystemFont.new()
 big.font_names=["Impact","Arial Black","Arial"]
 bold=SystemFont.new()
 bold.font_names=["Segoe UI","Arial"]
 bold.font_weight=700
 multiplayer.peer_connected.connect(arrival)
 multiplayer.peer_disconnected.connect(depart)
 multiplayer.connection_failed.connect(func():leave("Could not reach host. Check the LAN address."))
 multiplayer.server_disconnected.connect(func():leave("Host left the match."))
 if "--server-test" in args:auto_mode="server"
 if "--client-test" in args:auto_mode="client"
 test=auto_mode!=""
 if test:
  print("NET TEST ",auto_mode)
  if auto_mode=="server":lobby()
  else:join_game()
  return
 if !headless:
  get_tree().auto_accept_quit=false
  if "--screens" in args:mix.setup("user://preview12.cfg")
  else:mix.setup()
  hi=mix.high
  if mix.fullscreen:get_window().mode=Window.MODE_FULLSCREEN
 get_window().min_size=Vector2i(900,506)
 menu()
 if "--screens" in args:capture_test()

var quitting=false
func _notification(what):
 if what==NOTIFICATION_WM_CLOSE_REQUEST:quit_game()
func quit_game():
 if quitting:return
 quitting=true
 if !headless and "--screens" not in args:mix.save()
 set_process(false)
 set_physics_process(false)
 if is_instance_valid(ui):ui.suspend()
 for node in find_children("*","AudioStreamPlayer",true,false):node.stop()
 for node in find_children("*","AudioStreamPlayer3D",true,false):node.stop()
 # Let the audio driver release active playbacks before unloading samples.
 await get_tree().create_timer(.18).timeout
 get_tree().quit()

var ui_clips=[]
func ui_sound(click):
 if mix.muted:return null
 if ui_clips.is_empty():
  var r=RandomNumberGenerator.new()
  r.seed=712
  for kind in 2:
   var clip=AudioStreamWAV.new()
   clip.mix_rate=22050
   clip.format=AudioStreamWAV.FORMAT_16_BITS
   var data=PackedByteArray()
   data.resize(4600)
   for j in 2300:
    var sec=j/22050.
    var signal_value=(r.randf_range(-.58,.58)+.61*sin(sec*(4440. if kind else 9010.)))*exp(-sec*(97. if kind else 180.))
    if kind and sec>.017:signal_value+=.8*(sin(sec*1372.)+.64*sin(sec*3075.))*exp(-(sec-.017)*84.)
    data.encode_s16(j*2,int(clampf(signal_value,-1.,1.)*16700.))
   clip.data=data
   ui_clips.append(clip)
 var sound=AudioStreamPlayer.new()
 sound.bus="Interface"
 add_child(sound)
 sound.stream=ui_clips[int(click)]
 sound.volume_db=-14 if click else -23
 sound.finished.connect(sound.queue_free)
 sound.play()
 return sound
func toggle_screen():
 get_window().mode=Window.MODE_FULLSCREEN if get_window().mode!=Window.MODE_FULLSCREEN else Window.MODE_WINDOWED
 mix.fullscreen=get_window().mode==Window.MODE_FULLSCREEN
 mix.save()
func menu():
 page="menu"
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 if test or headless:return
 if !is_instance_valid(ui):
  ui=preload("res://front.gd").new()
  screen.add_child(ui)
  ui.setup(self)
 ui.open("menu")
func join_form():
 page="join"
 ui.open("join")
func pause_toggle():
 escape=!escape
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if escape else Input.MOUSE_MODE_CAPTURED
 if escape:ui.open("pause")
 else:
  ui.suspend()
  mouse_grace=clock+.1
  clicked=false
func flip_graphics():
 hi=!hi
 mix.high=hi
 mix.save()
 if is_instance_valid(world):world.quality(hi)
 ui.open(ui.view)
func flip_sound():
 mix.toggle()
 ui.open(ui.view)
func next_run():
 if !host or !sim.done or page!="play":return
 if lab.active():
  lab.restore(self)
  return
 var n=2 if sim.round_no==1 else 1
 if online:prepare.rpc(n)
 else:prepare(n)
func join_game():
 if !test:
  ip=input_box.text.strip_edges()
  if !ip.is_valid_ip_address() or ip.count(".")!=3:
   ui.message.text="Enter a valid IPv4 address."
   return
 host=false
 online=true
 peer=ENetMultiplayerPeer.new()
 if peer.create_client(ip,PORT)!=OK:
  leave("Invalid host.")
  return
 multiplayer.multiplayer_peer=peer
 page="waiting"
 timeout=0
 if !test:
  ui.open("waiting")
func solo():
 host=true
 online=false
 no_bot.clear()
 slots={1:choice}
 my=choice
 prepare(1)
func lobby():
 online=true
 host=true
 no_bot.clear()
 my=choice
 slots={1:choice}
 peer=ENetMultiplayerPeer.new()
 if peer.create_server(PORT,7)!=OK:
  leave("Could not open the LAN host.")
  return
 multiplayer.multiplayer_peer=peer
 page="lobby"
 lobby_screen()
func lobby_screen():
 if !test:ui.open("lobby")
func vacant():
 var humans=slots.values()
 return no_bot.filter(func(i):return i not in humans)
func publish_roster():
 roster_sync.rpc(slots,no_bot)
 lobby_screen()
func set_bot(i:int,enabled:bool):
 if !host or page!="lobby" or i not in SEAT_ORDER or i in slots.values():return
 if enabled:no_bot.erase(i)
 elif i not in no_bot:no_bot.append(i)
 publish_roster()
func set_all_bots(enabled:bool):
 if !host or page!="lobby":return
 no_bot=[] if enabled else SEAT_ORDER.duplicate()
 publish_roster()
func take_seat(i:int):
 if page!="lobby":return
 if host:move_player(1,i)
 else:request_seat.rpc_id(1,i)
@rpc("any_peer","call_remote","reliable")
func request_seat(i:int):
 move_player(multiplayer.get_remote_sender_id(),i)
func move_player(id:int,i:int):
 if !host or page!="lobby" or !slots.has(id) or i not in SEAT_ORDER or i in slots.values():return
 slots[id]=i
 my=slots[1]
 publish_roster()
func missing_attackers():
 var empty=vacant()
 for run in [1,2]:
  if !SEAT_ORDER.any(func(i):return i not in empty and !sim.is_pig(i,run)):return run
 return 0
func start_match():
 if host and page=="lobby" and !missing_attackers():prepare.rpc(1)
func arrival(id):
 if !host:return
 if page!="lobby":
  peer.disconnect_peer(id)
  return
 var humans=slots.values()
 # Replace a bot first. Even a lobby with all bots off accepts new friends.
 for empty in [false,true]:
  for i in SEAT_ORDER:
   if i not in humans and no_bot.has(i)==empty:
    slots[id]=i
    publish_roster()
    return
 peer.disconnect_peer(id)
@rpc("authority","call_remote","reliable")
func roster_sync(ids,disabled_seats):
 slots=ids
 no_bot=disabled_seats
 my=slots.get(multiplayer.get_unique_id(),0)
 # A disconnect can change the roster in the middle of a drive.
 if page in ["play","loading"]:return
 page="lobby"
 lobby_screen()
func depart(id):
 if !host:return
 if slots.has(id):
  var j=slots[id]
  commands.erase(j)
  queue.erase(j)
  slots.erase(id)
  ready_ids.erase(id)
  last_input.erase(j)
  roster_sync.rpc(slots,no_bot)
  if page=="lobby":
   lobby_screen()
  elif page=="loading":check_start()
  elif page=="play":sim.announce("P%d left   /   bot took over"%(j+1))
func leave(message):
 lab.reset(sim)
 if test:
  if message:print("NET END ",message)
  get_tree().quit()
  return
 if online:
  multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new()
  if peer:peer.close()
 peer=null
 online=false
 host=true
 escape=false
 if is_instance_valid(world):
  world.queue_free()
  world=null
 if is_instance_valid(hud):hud.queue_free()
 loops.clear()
 engines.clear()
 motors.clear()
 if is_instance_valid(receiver):receiver.queue_free()
 status=message
 menu()

@rpc("authority","call_local","reliable")
func prepare(n):
 lab.reset(sim)
 page="loading"
 ready_ids.clear()
 parts.clear()
 load_stamp=clock
 commands.clear()
 last_input.clear()
 queue.clear()
 footsteps=0.
 movement.clear()
 next_drip=0.
 net_tick=0
 # Lock the vacant seats for both runs. Dropped players still get bot cover.
 no_bot=vacant()
 sim.start(n,no_bot)
 if test:
  sim.players[1].pos.x=-2.
  if "--server-test" in args and "--town-test" not in args:sim.players[6].reserve=20
 score_age=0.
 escape=false
 prior_drone=false
 mouse_grace=clock+.28
 key=0
 sel=-1
 clicked=false
 seen=-1
 prev=-1
 spectate=my
 mouse=Vector2(sim.players[my].yaw,0)
 if !headless:
  if !is_instance_valid(world):
   ui.open("loading")
   await RenderingServer.frame_post_draw
   if page!="loading":return
   ui.suspend()
   world=preload("res://scene.gd").new()
   add_child(world)
   world.setup(sim)
   world.quality(hi)
   audio_setup()
   receiver=ColorRect.new()
   receiver.mouse_filter=Control.MOUSE_FILTER_IGNORE
   receiver.material=ShaderMaterial.new()
   receiver.material.shader=preload("res://receiver.gdshader")
   screen.add_child(receiver)
   receiver.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
   receiver.hide()
   hud=preload("res://hud.gd").new()
   screen.add_child(hud)
   hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
   hud.game=self
  else:
   ui.suspend()
   world.rebuild(sim)
  if online:ui.open("loading")
  Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
 if !online:go()
 elif host:
  ready_ids[1]=true
  check_start()
 else:loaded.rpc_id(1)
@rpc("any_peer","call_remote","reliable")
func loaded():
 if host and page=="loading" and slots.has(multiplayer.get_remote_sender_id()):
  ready_ids[multiplayer.get_remote_sender_id()]=true
  check_start()
func check_start():
 if ready_ids.size()==slots.size():go.rpc()
@rpc("authority","call_local","reliable")
func go():
 if !headless:ui.suspend()
 page="play"
 print("Match live ",my," participants ",slots.size()," round ",sim.round_no)
@rpc("any_peer","call_remote","unreliable_ordered",1)
func control(x:float,z:float,y:float,yaw:float,pitch:float,bits:int):
 var id=multiplayer.get_remote_sender_id()
 if !host or !slots.has(id) or page!="play":return
 if !is_finite(x+z+y+yaw+pitch):return
 var c=sim.basecmd()
 c.x=clampf(x,-1,1)
 c.z=clampf(z,-1,1)
 c.y=clampf(y,-1,1)
 c.yaw=wrapf(yaw,-PI,PI)
 c.pitch=clampf(pitch,-1.44,1.44)
 c.down=bool(bits&1)
 c.fast=bool(bits&2)
 c.use=bool(bits&4)
 c.fire=bool(bits&8)
 c.aim=bool(bits&32)
 c.brake=bool(bits&16)
 commands[slots[id]]=c
 last_input[slots[id]]=sim.t
@rpc("any_peer","call_remote","reliable",2)
func act(k:int,s:int):
 var id=multiplayer.get_remote_sender_id()
 if host and page=="play" and !sim.done and slots.has(id) and k>=0 and k<=6 and s>=-1 and s<=2:
  queue[slots[id]]=[k,s]
func send_snapshot():
 var raw=var_to_bytes(sim.state())
 var packed=raw.compress(FileAccess.COMPRESSION_ZSTD)
 var count=ceili(packed.size()/1100.)
 for n in count:
  piece.rpc(sim.round_no,sim.tick,n,count,raw.size(),packed.slice(n*1100,(n+1)*1100))
@rpc("authority","call_remote","unreliable",3)
func piece(run:int,seq:int,idx:int,num:int,length:int,chunk:PackedByteArray):
 if page!="play" or sim.done or run!=sim.round_no or seq<=sim.tick:return
 if length>262144 or length<=0 or num>64 or idx<0 or idx>=num:return
 for old in parts.keys():
  if old<seq-12:parts.erase(old)
 if !parts.has(seq):parts[seq]={}
 var bag=parts[seq]
 bag[idx]=chunk
 if bag.size()!=num:return
 var compressed=PackedByteArray()
 for k in num:compressed.append_array(bag[k])
 parts.erase(seq)
 var data=bytes_to_var(compressed.decompress(length,FileAccess.COMPRESSION_ZSTD))
 if data is Array:
  sim.tick=seq
  snapshot(data)
func snapshot(data:Array):
 if page!="play" or sim.done or data[2]!=sim.round_no or data[0]<sim.t:return
 sim.apply(data)
 effects()
@rpc("authority","call_remote","reliable")
func finish(data:Array):
 sim.apply(data)
 effects()

func _input(e):
 if "--screens" in args:return
 if e is InputEventKey and e.pressed and !e.echo and e.keycode==KEY_F11:
  toggle_screen()
  if is_instance_valid(ui) and ui.visible and ui.view=="settings":ui.open("settings")
  return
 if e is InputEventKey and e.pressed and !e.echo and is_instance_valid(ui) and ui.visible and ui.view=="settings":
  if e.keycode==KEY_ESCAPE:
   ui.exit_settings()
   get_viewport().set_input_as_handled()
  return
 if page!="play":
  if e is InputEventKey and e.pressed and !e.echo and e.keycode==KEY_ESCAPE:
   if page in ["lobby","waiting"]:leave("")
   elif page in ["menu","join"]:menu()
  return
 if e is InputEventKey and e.pressed and !e.echo:
  if lab.handle(self,e.keycode):
   get_viewport().set_input_as_handled()
   return
  if sim.done:
   if lab.active() and e.keycode==KEY_ESCAPE:
    lab.restore(self)
    return
   if host and e.keycode==KEY_ENTER and get_viewport().gui_get_focus_owner()==null and score_age>.45:
    get_viewport().set_input_as_handled()
    next_run()
   elif e.keycode==KEY_ESCAPE:leave("")
   return
  if e.keycode==KEY_ESCAPE:
   pause_toggle()
   return
  elif escape:
   if e.keycode==KEY_M and !lab.active():leave("")
   if e.keycode==KEY_G:flip_graphics()
   if e.keycode==KEY_S:flip_sound()
  else:
   match e.keycode:
    KEY_BRACKETLEFT:key=4
    KEY_BRACKETRIGHT:key=5
    KEY_R:key=6
    KEY_E:key=1
    KEY_Q:key=2
    KEY_F:key=3
    KEY_1:sel=0
    KEY_2:sel=1
    KEY_3:sel=2
    KEY_TAB:spectate=(spectate+1)%8
 if !escape and !sim.done:
  if e is InputEventMouseMotion and clock>mouse_grace and e.relative.length()<340:
   var speed=.00114 if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) else .00214
   if sim.players[my].seat==1:speed=.00214*tan(deg_to_rad(world.cam.fov)*.5)/tan(deg_to_rad(34.))
   speed*=mix.sensitivity*.01
   mouse.x=wrapf(mouse.x-e.relative.x*speed,-PI,PI)
   mouse.y=clampf(mouse.y-e.relative.y*speed,-1.44,1.44)
   if sim.stage==1 and !sim.players[my].pig:mouse=mouse.clamp(Vector2(-.72,-.64),Vector2(.72,.44))
  if e is InputEventMouseButton and e.pressed:
   if e.button_index==MOUSE_BUTTON_LEFT:clicked=true
   if sim.players[my].seat==1 and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
    turret_zoom=clampi(turret_zoom+(2 if e.button_index==MOUSE_BUTTON_WHEEL_UP else -2),2,6)
    return
   if e.button_index==MOUSE_BUTTON_WHEEL_UP:key=5
   if e.button_index==MOUSE_BUTTON_WHEEL_DOWN:key=4
func command():
 var c=sim.basecmd()
 var p=sim.players[my]
 if prev!=sim.stage or seen!=p.car or last_seat!=p.seat or prior_drone!=p.drone:
  mouse=Vector2(p.yaw,p.pitch)
  prev=sim.stage
  seen=p.car
  last_seat=p.seat
  prior_drone=p.drone
 c.yaw=mouse.x
 c.pitch=mouse.y
 if escape:return c
 c.x=float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A))
 c.z=float(Input.is_key_pressed(KEY_W))-float(Input.is_key_pressed(KEY_S))
 c.down=Input.is_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_C)
 c.brake=Input.is_key_pressed(KEY_SPACE)
 c.y=float(c.brake)-float(c.down)
 c.fast=Input.is_key_pressed(KEY_SHIFT)
 c.use=Input.is_key_pressed(KEY_E)
 c.fire=Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or clicked
 c.aim=Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
 c.key=key
 c.sel=sel
 clicked=false
 key=0
 sel=-1
 return c
func _physics_process(dt):
 if page!="play" or sim.done or (escape and !online) or "--screens" in args:return
 net_tick+=1
 var c=command()
 if test:
  c=sim.basecmd()
  if my in [0,1,2] and net_tick==6:
   c.sel=my
  if my==0:c.z=1.
  if my==1:c.fire=true
  if my==6:
   c.aim=true
   c.fire=net_tick>=14 and net_tick<32
   if net_tick==44:c.key=6
  if my in [0,1,2] and net_tick==210:c.key=1
  if my==4 and net_tick==6:c.key=5
  if my in [3,4,5] and net_tick==12:c.key=2
  if my in [3,4,5]:c.y=1.
  if "--town-test" in args:
   c=sim.basecmd()
   if my not in [3,4,5]:c.use=net_tick>85
   if my in [3,4,5] and sim.stage==2:
    if net_tick==39:c.key=3
    if net_tick>=48 and net_tick<66:c.z=-1.
 if host:
  commands[my]=c
  for i in slots.values():
   # Stop stale throttle or held fire if a controller goes silent.
   if !commands.has(i) or (i!=my and sim.t-last_input.get(i,-1.)>.45):
    commands[i]=sim.basecmd()
    commands[i].yaw=sim.players[i].yaw
    commands[i].pitch=sim.players[i].pitch
   if queue.has(i):
    commands[i].key=queue[i][0]
    commands[i].sel=queue[i][1]
  queue.clear()
  if test and "--town-test" in args:
   if net_tick==18:
    sim.enter_pipe()
    sim.town()
   if net_tick==82:
    for i in 5:sim.players[[0,1,2,6,7][i]].pos=sim.FLAGS[i]+Vector3.BACK
  sim.step(dt*.25 if !online and lab.active() and lab.slow else dt,commands)
  for i in commands:
   commands[i].key=0
   commands[i].sel=-1
  if sim.tick%3==0 or sim.done:
   if online:
    for i in range(sim.fx.size()-1,-1,-1):
     if sim.fx[i][0]=="oink":
      var origin=sim.fx[i][1]
      pig_call.rpc(sim.round_no,origin)
      if !headless:play_sound("oink",origin)
      sim.fx.remove_at(i)
    if sim.done:finish.rpc(sim.state())
    else:send_snapshot()
   effects()
 else:
  var bits=int(c.down)+2*int(c.fast)+4*int(c.use)+8*int(c.fire)+16*int(c.brake)+32*int(c.aim)
  control.rpc_id(1,c.x,c.z,c.y,c.yaw,c.pitch,bits)
  if c.key or c.sel>=0:act.rpc_id(1,c.key,c.sel)
func _process(dt):
 clock+=dt
 if test:
  if page=="lobby" and host and slots.size()==8:start_match()
  if "--town-test" in args:
   if page=="play" and sim.t>1.25 and !test_started:
    test_started=true
    var hidden=sim.stage==2 and sim.remaining()==3 and sim.players[3].copy>=0 and sim.players[4].copy>=0 and sim.players[5].copy>=0
    print("TOWN ", "PASS" if hidden else "FAIL", " slot ",my," props ",sim.players[3].copy," ",sim.players[4].copy," ",sim.players[5].copy)
   if page=="play" and sim.done and status!="done":
    status="done"
    var order_ok=sim.times.size()==5 and sim.times[2]-sim.times[1]>=sim.CAPTURE-.001 and sim.times[4]-sim.times[3]>=sim.CAPTURE-.001
    print("FLAGS ", "PASS" if sim.remaining()==3 and order_ok and sim.progress.min()==sim.CAPTURE and sim.first==sim.t else "FAIL", " slot ",my," time ",sim.t," captures ",sim.times)
    get_tree().create_timer(.45 if host else 1.35).timeout.connect(get_tree().quit)
   if clock>3*sim.CAPTURE+42:get_tree().quit(1)
   return
  if page=="play" and sim.t>2 and !test_started:
   print("NET PASS slot ",my," time ",sim.t," peers ",slots.size()," drone ",sim.players[3].drone," projectiles ",sim.bolts.size()," car ",sim.cars[0].seats)
   var fpv_ok=sim.players[3].drone and sim.players[4].drone and sim.players[5].drone and sim.players[4].sortie==2 and sim.players[3].sortie==1 and sim.players[3].velocity.y>12.
   print("FPV ", "PASS" if fpv_ok else "FAIL"," slot ",my," pads ",sim.players[3].sortie," ",sim.players[4].sortie," velocity ",sim.players[3].velocity)
   var unit=sim.players[6]
   print("RELOAD ", "PASS" if unit.aimed and unit.shots>0 and unit.reload>sim.t and unit.ammo+unit.shots==20 else "FAIL"," slot ",my)
   test_started=true
  if test_started and sim.t>3.85 and status=="":
   status="checked"
   var ok=sim.cars[0].seats==[-1,-1,-1] and sim.cars[0].speed>12.
   for i in 3:ok=ok and sim.players[i].car==-1 and sim.players[i].alive
   print("MOVING EXIT ", "PASS" if ok else "FAIL"," slot ",my," speed ",sim.cars[0].speed)
   var unit=sim.players[6]
   print("MAGAZINE ", "PASS" if unit.ammo==20 and unit.reserve+unit.shots==20 and unit.reload==0. else "FAIL"," slot ",my)
  if test_started and my==7 and sim.t>4.1:
   peer.close()
   get_tree().quit()
   return
  if test_started and sim.t>5.2 and status=="checked":
   status="roster"
   var roster_ok=page=="play" and slots.size()==7 and !slots.values().has(7)
   print("ROSTER ", "PASS" if roster_ok else "FAIL"," slot ",my)
  if clock>40 or (test_started and sim.t>5.8 and host):get_tree().quit()
  return
 if page=="waiting":
  timeout+=dt
  if timeout>12:leave("No response from host.")
 if page not in ["play","loading"]:return
 if is_instance_valid(hud):hud.queue_redraw()
 if page=="loading" and clock-load_stamp>75:
  leave("Loading timed out. Please reconnect.")
  return
 if page!="play":return
 if !escape and !sim.done:lab.sample(dt)
 if sim.done:
  if score_age==0.:
   escape=false
   Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
   ui.open("results")
  score_age+=dt
 var p=sim.players[my]
 var who=my
 if !p.alive and p.pig:
  for j in 8:
   var q=sim.players[(spectate+j)%8]
   if q.alive and q.pig:
    who=q.id
    spectate=q.id
    break
 var follow=sim.players[who]
 var view=mouse if who==my else Vector2(follow.yaw,follow.pitch)
 world.turret_zoom=turret_zoom
 world.sync(sim,who,view.x,view.y,preview_aim or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT),dt)
 receiver.visible=follow.drone
 if follow.drone:
  receiver.material.set_shader_parameter("strength",clampf(.13+follow.load_factor*.42+absf(follow.bank)*.38,0.,1.))
 if online and !host and !follow.drone and world.cam.position.distance_to(last_camera)<2.2:
  world.cam.position=last_camera.lerp(world.cam.position,1.-exp(-dt*29))
  world.reflect.position=world.cam.position*Vector3(1,-1,1)
 last_camera=world.cam.position
 hear(follow)
func preview_audio(channel):
 if is_instance_valid(preview_player):preview_player.queue_free()
 if channel=="Interface":
  preview_player=ui_sound(true)
  return
 var example={"Master":["flag",-14],"Weather":["weather",-19],"Footsteps":["boot0",-20],"Drones":["rotors",-18],"Vehicles":["door",-13],"Combat":["rifle",-13],"Signals":["oink",-9]}[channel]
 var a=AudioStreamPlayer.new()
 add_child(a)
 preview_player=a
 a.stream=load("res://sfx/"+example[0]+".wav")
 a.bus=channel
 a.volume_db=example[1]
 a.play()
 var fade=a.create_tween()
 fade.tween_interval(1.35)
 fade.tween_property(a,"volume_db",-70.,.26)
 fade.tween_callback(a.queue_free)

func audio_setup():
 for id in ["heavy","rifle","pop","boom","flag","oink","hit","rotors","airflow","diesel","weather","launch","spray","rumble","crunch","door","latch","drip","canvas","mag_in","mag_out"]:
  sounds[id]=load("res://sfx/"+id+".wav")
 for id in ["boot","grit","wet","crawl"]:
  sounds[id]=[]
  for i in (2 if id=="crawl" else 4):
   sounds[id].append(load("res://sfx/%s%d.wav"%[id,i]))
 for id in ["weather","airflow","spray","rumble"]:
  var a=AudioStreamPlayer.new()
  a.bus=mix.bus(id)
  a.stream=mix.looped(sounds[id])
  a.volume_db=-60
  world.add_child(a)
  a.play()
  loops.append(a)
 var diesel=mix.looped(sounds.diesel)
 for i in 2:
  var motor=AudioStreamPlayer3D.new()
  motor.bus="Vehicles"
  motor.stream=diesel
  motor.unit_size=4.
  motor.max_db=-10.
  motor.max_distance=85.
  world.add_child(motor)
  motors.append(motor)
 var rotors=mix.looped(sounds.rotors)
 for i in 8:
  var a=AudioStreamPlayer3D.new()
  a.bus="Drones"
  a.stream=rotors
  a.unit_size=6.8
  a.max_distance=120.
  a.max_db=-5.
  world.add_child(a)
  engines.append(a)
func hear(p):
 var point=world.cam.position
 var airspeed=0.
 for q in sim.players:
  var rotor=engines[q.id]
  if !q.drone or point.distance_to(q.air)>120.:
   if rotor.playing:rotor.stop()
   continue
  var onboard=point.distance_to(q.air)<6. and world.flying==q.id
  rotor.position=point if onboard else world.flyers[q.id].position
  var passing=0. if onboard else clampf(q.velocity.dot(q.air.direction_to(point))*.0026,-.14,.14)
  rotor.pitch_scale=clampf(.72+q.load_factor*1.16+passing+.013*sin(25.*sim.t+q.id),.5,2.2)
  rotor.volume_db=(-21. if onboard else -8.)+q.load_factor*4.
  if !rotor.playing:rotor.play()
  if onboard:airspeed=q.velocity.length()
 var v=0.
 var wet=0.
 var gravel=0.
 for i in sim.cars.size():
  var c=sim.cars[i]
  var motor=motors[i]
  var distance=point.distance_to(c.pos)
  if sim.stage!=0 or distance>85. or (c.seats[0]<0 and absf(c.speed)<.4):
   if motor.playing:motor.stop()
   continue
  motor.position=c.pos+Vector3.UP
  var rpm=clampf(absf(c.speed)/30.,0.,1.)
  motor.pitch_scale=.84+rpm*.82
  motor.volume_db=-22.+rpm*8.
  if !motor.playing:motor.play(.7*i)
  var speed=absf(c.speed)/(1+distance*.12)
  v=maxf(v,speed)
  wet=maxf(wet,speed*minf(1.,c.splash+c.wet*.75))
  gravel=maxf(gravel,speed*(.13+.43*(2-c.surface)+c.slip*.6))
 loops[2].volume_db=linear_to_db(maxf(.0001,wet*.047))
 loops[3].volume_db=linear_to_db(maxf(.0001,gravel*.024))
 loops[3].pitch_scale=.68+v*.039
 var tube=sim.stage==1 and !p.pig
 var inside=!p.drone and (p.pig or sim.stage==2) and sim.city.inside(p.pos)
 var weather=-34. if tube or (inside and p.pos.y<-.5) else (-26. if inside or p.car>=0 else -19.)
 loops[0].volume_db=move_toward(loops[0].volume_db,weather,42.*get_process_delta_time())
 loops[1].volume_db=linear_to_db(maxf(.0001,airspeed*.0038))
 loops[1].pitch_scale=.72+airspeed*.011
 if tube and sim.t>next_drip:
  play_sound("drip",point+Vector3(randf_range(-2.,2.),.3,-2.))
  next_drip=sim.t+randf_range(2.6,6.4)
 foot_audio(p,tube)

func foot_audio(p,tube):
 if !p.alive or p.drone or p.car>=0 or p.copy>=0 or sim.done:
  movement.clear()
  return
 if movement.is_empty() or movement.id!=p.id or movement.stage!=sim.stage or sim.t<movement.time:
  movement={"id":p.id,"stage":sim.stage,"pos":p.pos,"travel":0.,"last":-1,"time":sim.t,"vy":0.}
  footsteps=sim.t
 if sim.t==movement.time:return
 movement.time=sim.t
 var dist=p.pos.distance_to(movement.pos)
 movement.pos=p.pos
 var landed=movement.vy< -3. and p.vy==0.
 movement.vy=p.vy
 if absf(p.vy)>.01 or dist>3. or (!p.move and !landed):
  movement.travel=0.
  return
 movement.travel+=dist
 if !landed and (sim.t<footsteps or movement.travel<(.74 if tube else (1.05 if p.crouch else 1.4))):return
 var id="boot"
 if tube:id="crawl"
 elif !p.pig and sim.stage==0:
  var ground=sim.roads.sample(p.pos)
  if ground.y>.2:id="wet"
  elif ground.x<2.:id="grit"
 var clips=sounds[id]
 var take=randi_range(0,clips.size()-1)
 if take==movement.last:take=(take+1)%clips.size()
 movement.last=take
 movement.travel=0.
 footsteps=sim.t+(.69 if tube else .15)
 var a=AudioStreamPlayer.new()
 world.add_child(a)
 a.bus="Footsteps"
 a.stream=clips[take]
 a.volume_db=-17. if landed else (-24. if p.crouch else -20.)
 a.pitch_scale=randf_range(.96,1.04)
 a.finished.connect(a.queue_free)
 a.play()
func play_sound(id,pos):
 if mix.muted:return
 var a=AudioStreamPlayer3D.new()
 a.bus=mix.bus(id)
 a.stream=sounds[id]
 world.add_child(a)
 a.position=pos
 a.volume_db={"door":-18.,"latch":-17.,"drip":-24.,"canvas":-17.}.get(id,-11.)
 if id in ["door","latch","drip","canvas"]:a.max_db=a.volume_db
 a.unit_size=6.
 a.max_distance=92
 if id in ["mag_in","mag_out"]:
  a.max_distance=15.
  a.max_db=-15.
  a.volume_db=-17.
 if id=="oink":
  a.unit_size=12.
  a.volume_db=-2.
  a.max_distance=115.
 a.pitch_scale=randf_range(.91,1.12)
 a.finished.connect(a.queue_free)
 a.play()
@rpc("authority","call_remote","reliable")
func pig_call(run:int,where:Vector3):
 if !headless and page=="play" and run==sim.round_no and !sim.done:play_sound("oink",where)

func effects():
 if !headless:
  for e in sim.fx:
   world.flash(e)
   if e[0]!="shot":play_sound(e[0],e[1])
   if e[0]=="flag":play_sound("canvas",e[1])
 sim.fx.clear()
func capture_test():
 if "--optics" in args:
  solo()
  await get_tree().create_timer(.75).timeout
  while page!="play":await get_tree().process_frame
  var hero=sim.players[0]
  await shot("rifle")
  preview_aim=true
  await get_tree().create_timer(.7).timeout
  await shot("ads")
  preview_aim=false
  hero.ammo=9
  hero.reserve=20
  sim.start_reload(hero)
  sim.t=.65
  await get_tree().create_timer(.6).timeout
  await shot("reload")
  sim.t=1.04
  await get_tree().create_timer(.28).timeout
  await shot("exchange")
  hero.pos=sim.START[0]
  sim.board(hero,1)
  sim.players[1].pos=hero.pos
  sim.board(sim.players[1],0)
  sim.players[3].drone=true
  sim.players[3].air=sim.eye(hero)+Vector3(-1.3,10.,-45.)
  sim.players[3].velocity=Vector3(11.,0.,6.)
  mouse=Vector2(0,.225)
  await get_tree().create_timer(.5).timeout
  await shot("gunner")
  preview_aim=true
  for zoom in [2,4,6]:
   turret_zoom=zoom
   await get_tree().create_timer(.55).timeout
   await shot("optic%d"%zoom)
  quit_game()
  return
 await get_tree().create_timer(1.4).timeout
 await shot("menu")
 ui.select_side(3)
 await get_tree().create_timer(.55).timeout
 await shot("faction")
 for item in ["settings","guide","join","lobby","loading"]:
  if item=="lobby":
   slots={1:3,2:1,3:4}
   my=3
   no_bot=[2,6]
  if item=="loading":sim.start(1)
  ui.open(item)
  await get_tree().create_timer(.42).timeout
  await shot(item)
 choice=0
 if "--front-only" in args:
  quit_game()
  return
 solo()
 for j in 40:await get_tree().process_frame
 await shot("start")
 lab.open(self)
 await get_tree().create_timer(.43).timeout
 await shot("debug")
 lab.district=6
 lab.scenario(self,0)
 lab.toggle(self,"shield")
 lab.toggle(self,"idle")
 for j in 108:
  var cmd=sim.basecmd()
  cmd.z=1.
  cmd.x=.045
  sim.step(1./60.,{my:cmd})
  await get_tree().process_frame
 await shot("stats")
 lab.restore(self)
 lab.until=0.
 pause_toggle()
 await get_tree().create_timer(.45).timeout
 await shot("pause")
 pause_toggle()
 sim.board(sim.players[0],0)
 sim.players[1].pos=sim.START[0]
 sim.board(sim.players[1],1)
 sim.players[2].pos=sim.START[0]
 sim.board(sim.players[2],2)
 for j in 12:await get_tree().process_frame
 await shot("driver")
 sim.cars[0].pos=Vector3(sim.lane(4689.),0,4689.)
 sim.cars[0].yaw=atan((sim.lane(4690.)-sim.lane(4688.))*.5)
 sim.players[0].pos=sim.cars[0].pos
 sim.depot=sim.district(4689.)
 for j in 10:await get_tree().process_frame
 await shot("bend")
 force_map=true
 for i in 3:await get_tree().process_frame
 await shot("map")
 force_map=false
 sim.cars[0].pos=sim.START[0]
 sim.cars[0].yaw=0.
 sim.depot=0
 sim.board(sim.players[1])
 sim.board(sim.players[0],1)
 for j in 20:await get_tree().process_frame
 await shot("gunner")
 sim.enter_pipe()
 for j in 12:await get_tree().process_frame
 await shot("pipe")
 sim.players[my].move=true
 sim.players[my].pos.z=29.
 sim.t=7.6
 for j in 12:await get_tree().process_frame
 await shot("crawl")
 sim.town()
 sim.players[my].pos=sim.FLAGS[1]+Vector3(0,0,6.)
 sim.progress[1]=3.4
 sim.progress[0]=sim.CAPTURE
 sim.times.append(sim.t)
 sim.players[my].move=false
 for j in 18:await get_tree().process_frame
 await shot("town")
 force_map=true
 for j in 3:await get_tree().process_frame
 await shot("townmap")
 force_map=false
 sim.players[my].pos=sim.city.spawn(7)
 for j in 14:await get_tree().process_frame
 await shot("bus")
 prepare(2)
 for j in 15:await get_tree().process_frame
 await shot("pig")
 await shot("pads")
 sim.launch(sim.players[my])
 mouse=Vector2(sim.players[my].yaw,sim.players[my].pitch)
 for j in 14:await get_tree().process_frame
 await shot("fpv")
 var pilot=sim.players[my]
 for j in 2:
  var driver=sim.players[3+j]
  driver.pos=sim.START[j]
  sim.board(driver,0)
  var truck=sim.cars[j]
  truck.pos=Vector3((j*2-1)*2.5,0,sim.BASE-69.-j*8.)
  driver.pos=truck.pos
 pilot.air=Vector3(sim.lane(sim.BASE-128),8.4,sim.BASE-128)
 pilot.velocity=Vector3(-2.,-2.,44.)
 pilot.load_factor=.71
 pilot.bank=-.16
 sim.aim(pilot,pilot.air,sim.cars[0].pos+Vector3.UP*1.6)
 mouse=Vector2(pilot.yaw,pilot.pitch)
 for j in 9:await get_tree().process_frame
 await shot("flyby")
 sim.enter_pipe()
 sim.town()
 lab.ward=5
 mouse=Vector2(0,0)
 lab.pose_prop(sim,pilot)
 pilot.move=true
 sim.t=11.
 for j in 16:await get_tree().process_frame
 await shot("disguise")
 sim.first=451.36
 sim.t=432.79
 sim.done=true
 await get_tree().create_timer(.56).timeout
 await shot("results")
 leave("")
 for j in 10:await get_tree().process_frame
 quit_game()
func shot(id):
 await RenderingServer.frame_post_draw
 get_viewport().get_texture().get_image().save_png((OS.get_executable_path().get_base_dir()+"/../check_"+id+".png" if OS.has_feature("template") else ProjectSettings.globalize_path("res://../check_"+id+".png")))
 print("Scene ",id," rendered at ",Engine.get_frames_per_second()," FPS")



