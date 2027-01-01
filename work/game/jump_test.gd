extends SceneTree

const Motion=preload("res://drip_motion.gd")
const DT=1./60.
var errors=0
var s=preload("res://match.gd").new()
var c
var p

func check(ok,detail):
 if !ok:errors+=1
 print("PASS " if ok else "FAIL ",detail)

func put(pos):
 p.pos=pos
 p.vy=0.
 p.crouch=false
 p.leap=Vector3.ZERO
 c=s.basecmd()

func block(pos,size):
 var b=AABB(pos-Vector3(size.x*.5,0,size.z*.5),size)
 s.contact.insert(s.contact.scenery,b.position,b.end,b)

func move(v,count):
 for i in count:
  Motion.walk(s,p,c,DT,v)
  c.y=0.

func clear_body():
 return !s.contact.volume(p.pos+Vector3.UP*.015,.31,1.105 if p.crouch else 1.755)

func _init():
 s.start()
 s.enter_pipe()
 s.town()
 for other in s.players:other.pos=Vector3.ZERO
 p=s.players[3]
 var origin=Vector3(-80,0,-94)
 block(origin,Vector3(2.,.59,2.))
 block(origin+Vector3(4.,0,0),Vector3(1.,3.,4.))
 block(origin+Vector3(-4.,1.34,0),Vector3(2.,.2,3.))
 for skin in [-1,12]:
  p.copy=skin
  put(origin+Vector3.BACK*1.9)
  c.y=1.
  c.z=1.
  p.yaw=0.
  # Stop above the ledge at the new pig walking speed.
  for tick in 13:
   s.walk(p,c,DT)
   c.y=0.
  c.z=0.
  move(Vector3.ZERO,50)
  check(Motion.grounded(s,p) and clear_body() and absf(p.pos.y-.59)<.002,"land on ledge and stop, skin %d"%skin)
  move(Vector3.FORWARD*7.,30)
  move(Vector3.ZERO,30)
  check(Motion.grounded(s,p) and p.pos.z<origin.z-2 and p.pos.y==0. and clear_body(),"leave ledge and return to ground")
  put(origin+Vector3.UP*1.5)
  p.vy=-18.
  Motion.walk(s,p,c,.13,Vector3.ZERO)
  check(Motion.grounded(s,p) and absf(p.pos.y-.59)<.002 and clear_body(),"high speed fall caught by top")
  put(origin+Vector3.UP*.2)
  move(Vector3.ZERO,1)
  check(Motion.grounded(s,p) and clear_body() and absf(p.pos.y-.59)<.002,"recover interrupted landing")
  put(origin+Vector3.RIGHT*2.)
  c.y=1.
  move(Vector3.RIGHT*7.,55)
  check(clear_body() and p.pos.x<origin.x+3.5 and Motion.grounded(s,p),"jump cannot pass through wall")
  put(origin-Vector3.RIGHT*4.)
  c.down=true
  move(Vector3.ZERO,1)
  c.down=false
  move(Vector3.ZERO,2)
  check(clear_body() and p.crouch,"headroom checked before standing")
  move(Vector3.RIGHT*4.,48)
  check(clear_body() and !p.crouch and p.pos.x>origin.x-2.8,"crawl out and automatically stand")
 p.copy=-1
 var stairs=0
 for b in s.city.sites:
  put(b.pos+Vector3(-b.hw+1.6,0,4.5))
  var start=p.pos
  move(Vector3.FORWARD*6.,90)
  var low=p.pos
  move(Vector3.BACK*6.,90)
  if low.y< -3.1 and p.pos.distance_to(start)<.02:stairs+=1
 check(stairs==96,"full vertical movement on %d staircase pairs"%stairs)
 var ledges=0
 for b in s.city.sites:
  var shelf=s.city.props[(b.ward*12+b.index)*3][0]+Vector3.BACK*.27
  put(shelf+Vector3.UP*1.27)
  move(Vector3.ZERO,26)
  if !clear_body() or !Motion.grounded(s,p) or p.pos.y<.4:
   print("missed shelf ",shelf," ",p.pos)
   continue
  move(Vector3.RIGHT*4.55,18)
  move(Vector3.ZERO,40)
  if clear_body() and Motion.grounded(s,p) and p.pos.y==0.:ledges+=1
  else:print("missed return ",shelf," ",p.pos)
 check(ledges==96,"land on and leave all %d outdoor copies"%ledges)
 print("TOTAL ERRORS ",errors)
 quit(errors)






