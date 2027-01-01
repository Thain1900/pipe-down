extends RefCounted

const PATH="user://preferences.cfg"
const CHANNELS=["Master","Footsteps","Combat","Vehicles","Drones","Weather","Signals","Interface"]
const DEFAULTS=[100,25,85,80,80,85,100,70]
var levels={}
var muted=false
var sensitivity=100
var high=true
var fullscreen=false
var path=PATH

func setup(file=PATH):
 path=file
 var cfg=ConfigFile.new()
 cfg.load(path)
 muted=cfg.get_value("sound","muted",false)==true
 high=cfg.get_value("video","high",true)==true
 fullscreen=cfg.get_value("video","fullscreen",false)==true
 sensitivity=clampi(int(cfg.get_value("input","sensitivity",100)),25,200)
 for i in CHANNELS.size():
  var channel=CHANNELS[i]
  if AudioServer.get_bus_index(channel)<0:
   AudioServer.add_bus()
   var idx=AudioServer.bus_count-1
   AudioServer.set_bus_name(idx,channel)
   AudioServer.set_bus_send(idx,"Master")
  level(channel,int(cfg.get_value("sound",channel,DEFAULTS[i])))

func level(channel,value):
 var idx=AudioServer.get_bus_index(channel)
 levels[channel]=clampi(roundi(value),0,100)
 AudioServer.set_bus_volume_db(idx,linear_to_db(maxf(.0001,levels[channel]*.01)))
 AudioServer.set_bus_mute(idx,levels[channel]==0 or (channel=="Master" and muted))

func toggle():
 muted=!muted
 level("Master",levels.Master)
 save()

func reset():
 muted=false
 for i in CHANNELS.size():level(CHANNELS[i],DEFAULTS[i])
 save()

func save():
 var cfg=ConfigFile.new()
 for channel in CHANNELS:cfg.set_value("sound",channel,levels[channel])
 cfg.set_value("sound","muted",muted)
 cfg.set_value("video","high",high)
 cfg.set_value("video","fullscreen",fullscreen)
 cfg.set_value("input","sensitivity",sensitivity)
 if cfg.save(path)!=OK:push_warning("Could not save preferences")

func bus(id):
 match id:
  "diesel","spray","rumble","crunch","door","latch":return "Vehicles"
  "rotors","airflow","launch":return "Drones"
  "weather","drip":return "Weather"
  "flag","oink","canvas":return "Signals"
  "step","crawl","grit","wet","boot":return "Footsteps"
  _:return "Combat"

func looped(stream):
 stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
 stream.loop_end=roundi(stream.get_length()*stream.mix_rate)
 return stream
