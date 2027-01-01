extends SceneTree

# Each subtree gets its own real ENet connection and the same relative RPC paths.
var errors=0
func check(ok,what):
 print("PASS " if ok else "FAIL ",what)
 if !ok:errors+=1
func endpoint(tag):
 var branch=Node.new()
 branch.name=tag
 root.add_child(branch)
 set_multiplayer(SceneMultiplayer.new(),branch.get_path())
 var game=preload("res://main.gd").new()
 game.name="Match"
 branch.add_child(game)
 game.test=true
 game.set_process(false)
 game.set_physics_process(false)
 return game
func _init():
 run.call_deferred()
func until(condition):
 var deadline=Time.get_ticks_msec()+3000
 while !condition.call() and Time.get_ticks_msec()<deadline:await process_frame
func run():
 var server=endpoint("Host")
 var friend=endpoint("Guest")
 var extra=endpoint("Extra")
 server.lobby()
 if server.page!="lobby":
  print("Could not open test port")
  quit(1)
  return
 server.set_all_bots(false)
 server.start_match()
 check(server.page=="lobby" and server.missing_attackers()==2,"no second-run attacker blocks start")
 server.set_bot(4,true)
 server.set_bot(5,true)
 friend.join_game()
 await until(func():return friend.page=="lobby")
 check(friend.my==4 and friend.slots==server.slots and friend.vacant()==server.vacant(),"arrival replaces a bot before an empty seat")
 friend.set_all_bots(true)
 friend.take_seat(0)
 friend.take_seat(9)
 friend.take_seat(5)
 await until(func():return friend.my==5)
 check(friend.my==5 and server.slots[1]==0 and friend.vacant().size()==5 and 4 not in friend.vacant(),"guest takes another bot and cannot change host settings")
 server.set_bot(5,false)
 friend.take_seat(3)
 await until(func():return friend.my==3)
 check(friend.my==3 and 5 not in friend.vacant(),"empty seat accepts a player and previous bot returns")
 server.set_all_bots(true)
 await until(func():return friend.vacant().is_empty())
 check(friend.vacant().is_empty(),"fill bots syncs")
 server.set_all_bots(false)
 await until(func():return friend.vacant().size()==6)
 server.take_seat(1)
 await until(func():return friend.slots.get(1)==1)
 check(server.my==1 and friend.slots==server.slots and 0 in friend.vacant(),"host moves and leaves an empty seat")
 extra.join_game()
 await until(func():return extra.page=="lobby" and friend.slots.size()==3)
 check(extra.my==0 and extra.vacant().size()==5 and extra.slots==friend.slots,"friends can join with all bots off")
 extra.take_seat(2)
 friend.take_seat(2)
 await until(func():return 2 in server.slots.values() and extra.slots==server.slots and friend.slots==server.slots)
 check(server.slots.values().count(2)==1 and server.slots.size()==3,"simultaneous claims never share a seat")
 extra.multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new()
 extra.peer.close()
 await until(func():return friend.slots.size()==2)
 friend.take_seat(3)
 await until(func():return server.slots.size()==2 and friend.my==3)
 check(friend.vacant().size()==6 and friend.slots==server.slots,"lobby departure restores empty seat")
 server.start_match()
 await until(func():return friend.page=="play")
 check(server.page=="play" and friend.page=="play","two-player start")
 for n in [1,2]:
  if n==2:
   server.sim.done=true
   server.next_run()
   await until(func():return friend.page=="play" and friend.sim.round_no==2)
  var sim=server.sim
  var cmds={1:sim.basecmd(),3:sim.basecmd()}
  for tick in 700:sim.step(1./60.,cmds)
  sim.enter_pipe()
  sim.town()
  sim.step(.05,cmds)
  server.send_snapshot()
  await until(func():return friend.sim.stage==2)
  for g in [server,friend]:
   var s=g.sim
   var live=s.players.filter(func(p):return p.alive)
   check(live.size()==2 and live[0].id==1 and live[1].id==3 and s.remaining()==1 and s.players[1].pig==(n==2),"round %d on %s keeps six vacant seats through respawn and town"%[n,g.get_parent().name])
 friend.peer.close()
 server.peer.close()
 print("TOTAL ERRORS ",errors)
 quit(errors)
