extends SceneTree
var failures=0
var checks=0
var g
func expect(ok,label):
 checks+=1
 if !ok:failures+=1
 print("PASS " if ok else "FAIL ",label)
class NoDisplay:
 extends Control
 func suspend():pass
 func open(_panel):pass
func _init():
 g=preload("res://main.gd").new()
 g.ui=NoDisplay.new()
 g.page="play"
 var s=g.sim
 var lab=g.lab
 for n in [1,2]:
  s.start(n)
  g.my=0
  g.slots={1:g.my}
  g.spectate=g.my
  g.mouse=Vector2(1.,-.25)
  s.t=45.71
  s.tick=400
  s.rng.randf()
  s.next_sortie=55.1
  s.first=322.
  s.players[7].path=[Vector2i(11,8)]
  s.players[7].ammo=18
  s.out(s.players[6],3 if n==1 else 0)
  s.spent[15]=true
  var before=lab.save(g)
  var state_copy=before.sim
  for district in 12:
   lab.district=district
   lab.scenario(g,0)
   var p=s.players[g.my]
   var drive=p.seat==0 and !p.pig and p.depot==district and s.cars[0].pos==s.garage(0)
   lab.scenario(g,1)
   p=s.players[g.my]
   var fly=p.pig and p.drone and p.sortie==district+1
   lab.scenario(g,2)
   p=s.players[g.my]
   var walk=!p.pig and p.car<0 and is_equal_approx(p.pos.z,s.base_z(district+1)+10.)
   expect(drive and fly and walk,"round %d, road tests district %d"%[n,district+1])
  lab.scenario(g,3)
  expect(s.stage==1 and s.players[g.my].crouch,"prone start")
  for ward in 8:
   lab.ward=ward
   lab.scenario(g,4)
   var orc=s.players[g.my]
   expect(s.stage==2 and !orc.pig and s.city.ward(orc.pos)==ward and s.remaining()==3,"hunt start in ward %d"%ward)
   lab.scenario(g,5)
   var pig=s.players[g.my]
   expect(s.stage==2 and pig.pig and pig.copy>=0 and s.city.ward(pig.pos)==ward,"moving prop start in ward %d"%ward)
  var hero=s.players[g.my]
  hero.pos.x+=2.
  var spot=hero.pos
  lab.mark(g)
  for i in 2:
   s.players[g.my].pos=Vector3.ZERO
   lab.repeat(g)
   expect(s.players[g.my].pos==spot,"retry snapshots isolated")
  lab.scenario(g,0)
  lab.toggle(g,"idle")
  lab.toggle(g,"shield")
  lab.toggle(g,"supplies")
  lab.toggle(g,"slow")
  hero=s.players[g.my]
  hero.ammo=19
  hero.fly=100.
  var host=s.basecmd()
  host.z=1.
  s.step(.016,{g.my:host})
  expect(hero.ammo==s.MAG and hero.fly==0.,"supplies restored")
  expect(s.cars[0].speed>0. and s.bot(s.players[7],.02).brake,"idle bots allow human driving")
  var hp=hero.hp
  s.hurt(hero,7)
  s.wreck(0,7)
  s.out(hero,-1)
  expect(hero.hp==hp and hero.alive and hero.car==0 and s.cars[0].seats[0]==g.my,"shield protects player and occupied truck")
  s.done=true
  lab.restore(g)
  expect(s.state()[0]==before.sim[0] and s.players==state_copy[6] and s.cars==state_copy[7] and s.first==before.sim[3] and s.spent==before.sim[14],"timer, ammo, paths, respawn, vehicles and mine state restored")
  expect(g.slots==before.slots and g.my==before.id and g.mouse==before.mouse and s.rng.state==before.rng and s.tick==before.tick and s.next_sortie==before.sortie,"roster, view and simulation continuity")
  expect(!lab.active() and !lab.slow and !s.practice_idle and s.practice_guard<0 and s.practice_refill<0,"practice modifiers cleared")
  g.online=true
  var snapshot=lab.save(g)
  lab.scenario(g,3)
  lab.mark(g)
  for setting in ["idle","slow","supplies","shield"]:lab.toggle(g,setting)
  lab.toggle(g,"metrics")
  expect(lab.metrics and !lab.active() and s.players==snapshot.sim[6] and !s.practice_idle and !lab.slow and s.practice_refill<0 and s.practice_guard<0,"LAN restricted to diagnostics")
  lab.reset(s)
  g.online=false
 g.screen.free()
 g.ui.free()
 g.free()
 print("TOTAL ",checks," ERRORS ",failures)
 quit(failures)
