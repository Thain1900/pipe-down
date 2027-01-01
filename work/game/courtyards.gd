extends RefCounted

# Indices match the ten shared meshes in drip_city.gd.
enum { BIKE, BARROW, BIN, BENCH, VENDOR, LOGS, CART, FLOWERS, PHONE, PUMP }
const HALF_PI=PI*.5
const DOOR_CLEARANCE=2.2

# One choice per address, in block order. For instance the glasshouse gets
# flowers, the tool shed a barrow and the railway waiting room a drinks machine.
const FRONT=[
 [CART,FLOWERS,BARROW,FLOWERS, BENCH,BIKE,FLOWERS,BIKE, CART,BARROW,PUMP,CART],
 [BENCH,FLOWERS,BIKE,BARROW, FLOWERS,BENCH,PHONE,BIKE, BENCH,FLOWERS,CART,PUMP],
 [PHONE,BIKE,BENCH,FLOWERS, BIKE,VENDOR,PHONE,BENCH, CART,FLOWERS,BIKE,VENDOR],
 [BIKE,BARROW,VENDOR,FLOWERS, BIKE,PHONE,VENDOR,BENCH, BARROW,BIKE,CART,BARROW],
 [BARROW,BIKE,LOGS,PHONE, FLOWERS,BIKE,PUMP,BARROW, CART,BENCH,BARROW,FLOWERS],
 [PUMP,BIKE,FLOWERS,BENCH, FLOWERS,CART,VENDOR,CART, BIKE,BENCH,BIKE,PUMP],
 [CART,FLOWERS,CART,BIKE, BENCH,PHONE,CART,CART, CART,FLOWERS,BIKE,CART],
 [PHONE,BIKE,FLOWERS,PHONE, VENDOR,BARROW,BIKE,VENDOR, BIKE,BENCH,PHONE,BARROW]
]

# Small groups with a shared purpose, used along walls and in the open courts.
const WORK=[
 [LOGS,BARROW],[PUMP,BARROW],[LOGS,BIKE],[BIN,BARROW],[BIN,BIKE],[PUMP,FLOWERS]
]
const PUBLIC=[
 [BENCH,FLOWERS],[BIKE,PHONE],[VENDOR,BENCH],[CART,FLOWERS],[BENCH,BIKE],[VENDOR,BIKE]
]
const WORK_ROWS=[[0,1,2],[0,2,5],[3,4,5],[3,3,4],[0,1,2],[1,4,5],[1,3,4],[2,3,4]]
const PUBLIC_ROWS=[[0,3,4],[0,0,4],[0,1,2],[2,4,5],[0,1,4],[0,4,5],[1,3,3],[1,2,5]]
var rng=RandomNumberGenerator.new()

func populate(city):
 # The host, remote clients and saved debug scenes all need identical copy IDs.
 rng.seed=634012
 for lot in city.sites:
  var ward=lot.ward
  var side=1. if lot.index%2==0 else -1.
  var along=1. if rng.randi()%2==0 else -1.
  var origin=lot.pos
  var entrance=FRONT[ward][lot.index]
  # Keep the centre clear on both doors and the old prop on the right.
  var offset=2.2 if entrance in [CART,BARROW] else 1.63
  for x in [-4.1,-6.9,7.6]:
   if place(city,entrance,origin+Vector3(x,0,lot.hd+offset),PI):break

  # Service lane. Face the equipment away from the wall, toward the alley.
  var work=WORK[pick(WORK_ROWS[ward])]
  var flank=origin+Vector3(side*(lot.hw+1.98),0,along*rng.randf_range(1.3,4.7))
  pair(city,work,flank,-side*HALF_PI,along)

  # The opposite facade overlooks the avenue or neighbouring properties.
  var street=PUBLIC[pick(PUBLIC_ROWS[ward])]
  var terrace=origin+Vector3(-side*(lot.hw+(2.25 if street[0]==CART else 1.85)),0,rng.randf_range(-5.,5.))
  pair(city,street,terrace,side*HALF_PI,-along)

  # Rear work area, across the path from the existing fence or retaining wall.
  var back=origin+Vector3(side*rng.randf_range(4.7,7.7),0,-lot.hd-1.82)
  var kit=WORK[pick(WORK_ROWS[ward])]
  place(city,kit[0],back,0.)
  if rng.randf()<.6:
   place(city,kit[1],back+Vector3(side*2.7,0,-2.6),rng.randf_range(-1.,1.))

  # In the wide spaces between rows use informal clusters, not another
  # parallel line of furniture. Leave the back-door paths open to the road.
  var patio=origin+Vector3(-side*rng.randf_range(5.,10.),0,rng.randf_range(-32.,-26.))
  var gathering=PUBLIC[pick(PUBLIC_ROWS[ward])] if ward not in [0,3,4] else WORK[pick(WORK_ROWS[ward])]
  var face=rng.randf_range(-.44,.44)+(PI if along>0 else 0.)
  pair(city,gathering,patio,face,along)

  # Small places to stop and look over the river. Both quay paths and all
  # four bridge approaches are left unobstructed.
  if (ward<4 and lot.index>=8) or (ward>=4 and lot.index<4):
   var bank=Vector3(origin.x+side*rng.randf_range(2.,6.),0,-231. if ward<4 else -189.)
   pair(city,[BENCH,pick([BIKE,FLOWERS,CART])],bank,PI if ward<4 else 0.,along)

func pick(choices):
 return choices[rng.randi_range(0,choices.size()-1)]

func pair(city,items,p,yaw,side):
 place(city,items[0],p,yaw)
 var delta=Vector3(side*rng.randf_range(3.05,3.65),0,-rng.randf_range(.04,.74))
 place(city,items[1],p+delta.rotated(Vector3.UP,yaw),yaw-side*.13)

func place(city,kind,pos,yaw):
 var jitter=.43 if kind==BARROW else (.19 if kind in [BIKE,CART] else .035)
 yaw+=rng.randf_range(-jitter,jitter)
 var size=city.COURT_SIZE[kind]
 var bounds=Transform3D(Basis(Vector3.UP,yaw),pos)*AABB(Vector3(-size.x*.5,0,-size.z*.5),size)
 var center=bounds.get_center()
 var r=bounds.size*.5
 # Keep both sidewalks on the main avenue, plus the two narrower alleys.
 var dx=absf(center.x-city.avenues[city.ward(center)%4])
 if dx-r.x<7.65 or absf(dx-42.5)-r.x<2.55:return false
 if absf(center.x)+r.x>317. or absf(center.z+210.)-r.z<19.:return false
 if bounds.position.z< -447. or bounds.end.z>27.:return false
 # Cross streets bend up to three metres between lots. This also reserves
 # unobstructed approaches to the flags, exit spawns and each of the bridges.
 for row in city.rows:
  if absf(center.z-row-22.)-r.z<7.6:return false
 var lot=city.site(center)
 if absf(center.x-lot.pos.x)-r.x<DOOR_CLEARANCE:return false
 if absf(center.z-lot.pos.z-lot.hd-1.14)-r.z<1.55 and absf(center.x-lot.pos.x-4.)-r.x<1.44:return false
 # The copy grid contains the actual world-space bounds of existing props,
 # trim, trees and previous placements. Ignore flush street surfacing.
 var check=bounds.grow(.85)
 check.position.y=.065
 check.size.y=size.y+.1
 var lo=city.copies.bucket(check.position)
 var hi=city.copies.bucket(check.end)
 for z in range(lo.y,hi.y+1):
  for x in range(lo.x,hi.x+1):
   for item in city.copies.grid.get(Vector2i(x,z),[]):
    if item[0].intersects(check):return false
 city.add_courtyard(kind,pos,yaw)
 return true
