extends SceneTree
func _init():
 var sim=preload("res://match.gd").new()
 for n in [1,2]:
  sim.start(n)
  var road=true
  for i in 60*1800:
   sim.step(1./60.,{})
   if road and sim.stage>0:
    print("DRAIN ",n," ",sim.t," deaths ",sim.players.map(func(q):return q.deaths))
    road=false
   if i%1800==0:print("run ",n," ",sim.t," phase ",sim.stage," ",sim.progress)
   if sim.done:break
  if !sim.done or sim.phase<300:
   quit(1)
   return
  print("RESULT ",sim.t," ",sim.events)
  for p in sim.players:print(p.id," ",p.pos," ",p.deaths," ",p.kills," ",p.planted)
 quit()

