extends SceneTree
var errors=0
var s=preload("res://match.gd").new()
func test(ok,label):
 if !ok:errors+=1
 print("PASS " if ok else "FAIL ",label)
func _init():
 s.start()
 s.enter_pipe()
 s.town()
 var p=s.players[3]
 var catalog=s.city.copies
 var keys={}
 for id in catalog.entries:
  var title=catalog.names[id]
  if !keys.has(title):keys[title]=[]
  keys[title].append(id)
 print("Catalog ",catalog.names.size()," items, ",keys.size()," kinds")
 var samples=["Bench","Tree","Street lamp","Fountain","Stock shelves","Bed","Jar","Boiler","Locker","Market stall","Clothesline","Flagpole A","Bell chapel","Washer","Road sign","Cup","Rail signal"]
 for label in samples:
  var found=false
  for id in keys.get(label,[]):
   if found:break
   var item=catalog.entries[id]
   var bounds=item.bounds
   for axis in [Vector3.BACK,Vector3.FORWARD,Vector3.LEFT,Vector3.RIGHT]:
    var dst=bounds.get_center()
    var h= -3.2 if dst.y<0 else 0.
    if label=="Bell chapel":
     h=0.
     dst=s.city.sites[12].pos+Vector3(4.,1.,0)
    if label=="Tree" or label.begins_with("Flagpole"):dst.y=1.25
    var at=dst+axis*(2.+absf(bounds.size.dot(axis))*.5)
    at.y=h
    if s.contact.volume(at+Vector3.UP*.01,.31,1.77):continue
    p.pos=at
    p.copy=-1
    s.aim(p,s.eye(p),dst)
    s.disguise(p)
    if p.copy==id:
     found=true
     break
  test(found,"aim to copy "+label)
 p.pos=Vector3(80,0,-100)
 var c=s.basecmd()
 c.z=1.
 for stance in ["walk","sprint","crouch"]:
  c.fast=stance=="sprint"
  c.down=stance=="crouch"
  var distance=[]
  for id in [-1,0,keys.Tree[0],keys.Bed[0],keys.Bench[0]]:
   p.pos=Vector3(80,0,-100)
   p.copy=id
   p.yaw=0.
   for j in 60:s.walk(p,c,1./60.)
   distance.append(-p.pos.z-100.)
  var speed={"walk":9.1,"sprint":14.,"crouch":4.6}[stance]
  test(absf(distance.min()-speed)<.005 and distance.max()-distance.min()<.001,"identical "+stance+" movement "+str(distance))
 s.fx.clear()
 var inputs={}
 for i in 8:inputs[i]=s.basecmd()
 p.copy=keys.Tree[0]
 s.launch(p)
 s.t=s.phase+29.95
 s.step(.016,inputs)
 test(s.fx.filter(func(item):return item[0]=="oink").is_empty(),"quiet until 30 seconds")
 s.step(.04,inputs)
 var calls=s.fx.filter(func(item):return item[0]=="oink")
 test(calls.size()==3 and calls[0][1].is_equal_approx(p.pos+Vector3.UP*.78) and p.copy==keys.Tree[0] and p.drone,"three oinks, disguised pilot sound at body")
 s.out(s.players[4],0)
 s.t=s.phase+59.99
 s.step(.02,inputs)
 s.step(.02,inputs)
 test(s.fx.filter(func(item):return item[0]=="oink").size()==5,"second pulse excludes dead pigs, no double sound")
 test(load("res://sfx/oink.wav").get_length()>.5,"sound asset imported")
 print("TOTAL ERRORS ",errors)
 quit(errors)
