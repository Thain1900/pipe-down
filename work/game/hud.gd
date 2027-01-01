extends Control
var game
const G=Color("ffc350")
const METAL=preload("res://art/metal_Diffuse.jpg")
const ART=preload("res://art/title.png")
const W=Color("f5f5ef")
const A=Color("a2edda")
const P=Color("ffb09c")
const B=Color("0a1111e5")
const LOCKED=Color("899496")

func flag_color(s,i):
 if s.progress[i]>=s.CAPTURE:return A
 return G if s.flag_active(i) else LOCKED
var mid
var reserved=[]
var lens_shade:GradientTexture2D
func box(x,y,w,h,color=B):
 if color!=B or w<36 or h<28 or w>1000:
  draw_rect(Rect2(x,y,w,h),color)
  return
 var profile=PackedVector2Array([Vector2(x,y),Vector2(x+w-10,y),Vector2(x+w,y+10),Vector2(x+w,y+h),Vector2(x+10,y+h),Vector2(x,y+h-10)])
 var uv=PackedVector2Array()
 for v in profile:uv.append((v-Vector2(x,y)+Vector2(43,22))/940.)
 draw_colored_polygon(profile,B)
 draw_polygon(profile,PackedColorArray([Color(.53,.65,.63,.19)]),uv,METAL)
 profile.append(profile[0])
 draw_polyline(profile,Color("bcd3cc50"),1.,true)
 draw_line(Vector2(x+1,y+1),Vector2(x+minf(w*.34,54.),y+1),Color("e5dfcaaf"),2.)

func label(x,y,s,z=17,col=W,center=false,display=false):
 var ft=game.big if display else game.bold
 var point=Vector2(x,y)
 if center:point.x-=ft.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,z).x*.5
 draw_string_outline(ft,point,s,HORIZONTAL_ALIGNMENT_LEFT,-1,z,4,Color("060d14a6"))
 draw_string(ft,point,s,HORIZONTAL_ALIGNMENT_LEFT,-1,z,col)
func mark(pos,title,col):
 var cam=game.world.cam
 if cam.is_position_behind(pos):return
 var pt=cam.unproject_position(pos)
 var width=game.bold.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+10
 var near_sight=absf(pt.x-mid.x)<width*.5+24 and absf(pt.y-mid.y)<60
 if near_sight:pt.y=minf(pt.y,mid.y-29)
 var bounds=Rect2(pt.x-width*.5,pt.y-35,width,45)
 if !Rect2(12,110,size.x-24,size.y-220).encloses(bounds):return
 for area in reserved:
  if bounds.intersects(area):return
 reserved.append(bounds)
 if !near_sight:
  draw_circle(pt,7,B)
  draw_circle(pt,4,col)
 label(pt.x,pt.y-15,title,16,col,true)
func duration(t):
 return "%02d:%05.2f"%[int(t/60.),fmod(t,60.)]

func metres(d):
 return "%.2f km"%(d/1000.) if d>=1000 else "%d m"%ceili(d)

func crew(s,p):
 var y=size.y-254
 var humans=game.slots.values()
 var panel=Rect2(26,y,240,145)
 reserved.append(panel.grow(5))
 box(panel.position.x,panel.position.y,panel.size.x,panel.size.y)
 label(41,y+24,"SEATS",15,PALE_COLOR())
 for k in 2:
  var x=170+k*61
  label(x,y+24,"CAR "+"AB"[k],15,A if p.car==k else W,true)
 box(40,y+31,212,1,Color("435257"))
 for row in 3:
  var top=y+36+row*25
  label(42,top+17,str(row+1),15,G)
  label(62,top+17,["Driver","Gunner","Passenger"][row],15)
  for k in 2:
   var id=s.cars[k].seats[row]
   var x=170+k*61
   if id==p.id:
    box(x-26,top,52,22,Color("22584e"))
    label(x,top+17,"YOU",15,A,true)
   elif id<0:label(x,top+17,"OPEN",14,G,true)
   elif id in humans:label(x,top+17,"P%d"%(id+1),15,W,true)
   else:label(x,top+17,"BOT",14,Color("afc1c5"),true)
 box(40,y+115,212,1,Color("435257"))
 if p.car<0:
  var depot=Vector3(s.lane(s.base_z(p.depot)),0,s.base_z(p.depot))
  var d=depot.distance_to(p.pos)
  label(146,y+136,"DEPOT %02d    /    "%(p.depot+1)+("HERE" if d<12 else metres(d)),15,A,true)
 else:label(146,y+136,"1–3    Take open or bot seats",14,A,true)

# North points towards the drain. Only the road and this car appear here.
func dashboard(s,p):
 var car=s.cars[p.car]
 var x=size.x-266
 var y=size.y-181
 var panel=Rect2(x,y,240,155)
 reserved.append(panel.grow(5))
 box(panel.position.x,panel.position.y,panel.size.x,panel.size.y)
 label(x+16,y+26,"CAR "+"AB"[p.car],18,A,false,true)
 label(x+15,y+67,"%d"%roundi(absf(car.speed)*3.6),40,W,false,true)
 label(x+66,y+66,"km/h",15,PALE_COLOR())
 var next=maxi(s.district(car.pos.z),p.depot-1)+1
 var goal=s.BASE-next*s.LEG
 label(x+16,y+108,"DEPOT %02d"%(next+1) if next<s.DISTRICTS.size() else "DRAIN",15,G)
 label(x+16,y+136,metres(maxf(0.,car.pos.z-goal)),21,W,false,true)
 label(x+16,y+86,["FIELD","DIRT","ASPHALT"][car.surface]+("   / WET" if car.wet>.085 else ""),12,P if car.slip>.25 else PALE_COLOR())
 var viewport_rect=Rect2(x+115,y+9,118,137)
 road_map(s,p,viewport_rect,.56,false)
func road_map(s,p,rect,scale_factor,wide):
 var origin=Vector2(rect.get_center().x,rect.end.y-rect.size.y*(.27 if wide else .22))
 var center=Vector2(0. if wide else p.pos.x,p.pos.z)
 var offset=origin-center*scale_factor
 draw_rect(rect,Color("192b2c"))
 if wide:
  for i in range(-300,301,100):
   var x=offset.x+i*scale_factor
   draw_line(Vector2(x,rect.position.y),Vector2(x,rect.end.y),Color("314041"),1.)
  for i in range(0,9700,100):
   var y=offset.y+i*scale_factor
   if y>rect.position.y and y<rect.end.y:draw_line(Vector2(rect.position.x,y),Vector2(rect.end.x,y),Color("314041"),1.)
  for grove in s.roads.GROVES:
   for j in range(grove[0],grove[1],14):
    var z=s.BASE-j
    var q=offset+Vector2(s.lane(z)+grove[2]*101,z)*scale_factor
    if rect.grow(-4).has_point(q):draw_line(q-Vector2(78,0)*scale_factor,q+Vector2(78,0)*scale_factor,Color("2f503f"),15.*scale_factor)
 if wide:
  for spec in s.roads.FORESTS:
   for j in range(spec[0],spec[1],9):
    var z=s.BASE-j
    var width=spec[3]*(.42+.53*sqrt(maxf(0.,sin(PI*(j-spec[0])/(spec[1]-spec[0])))))
    var v=offset+Vector2(s.lane(z)+spec[2]*10.,z)*scale_factor
    var w=v+Vector2(spec[2]*width*scale_factor,0)
    if rect.grow(-5).has_point(v) and rect.grow(-5).has_point(w):draw_line(v,w,Color("193e2d"),10.*scale_factor)
  for data in s.roads.structures:
   var loc=offset+Vector2(data[0].x,data[0].z)*scale_factor
   var ext=Vector2(data[1].x,data[1].z)*scale_factor
   var area=rect.intersection(Rect2(loc-ext,ext*2.))
   if area.has_area():draw_rect(area,Color("81847c"))
 for field in s.roads.fields:
  var pos=offset+Vector2(field.x,field.z)*scale_factor
  var zone=rect.intersection(Rect2(pos-Vector2(19,36)*scale_factor,Vector2(38,72)*scale_factor))
  if zone.has_area():
   draw_rect(zone,Color("a24a33"))
   if wide and zone.size.y>28:label(pos.x,zone.get_center().y+6,"!",18,W,true)
 var start_z=maxf(s.DRAIN,(rect.position.y-offset.y)/scale_factor)
 var end_z=minf(s.BASE,(rect.end.y-offset.y)/scale_factor)
 var step=6 if wide else 3
 var border=rect.grow(-3)
 for k in [0,2,3,1]:
  var old=Vector2.ZERO
  for j in range(ceili(start_z),floori(end_z)+1,step):
   var a=s.roads.centers(j)
   var x=a.y
   var paved=true
   if k==3:
    var link=s.roads.connector(j)
    if link.y<1.:
     old=Vector2.ZERO
     continue
    x=link.x
    paved=false
   elif k!=1:
    x=a[k]
    paved=s.roads.side_paved(j) if k==0 else s.roads.east_paved(j)
   var here=offset+Vector2(x,j)*scale_factor
   if border.has_point(here) and border.has_point(old):
    draw_line(old,here,Color("c7c9b9") if paved else Color("bb905a"),(4.8 if k==1 else 3.) if wide else (4. if k==1 else 2.2),true)
   old=here
 for j in s.DISTRICTS.size():
  var z=s.BASE-j*s.LEG
  var at=offset+Vector2(s.lane(z),z)*scale_factor
  if border.has_point(at):
   draw_circle(at,5,G)
   if wide:label(at.x+12,at.y-7,s.DISTRICTS[j].to_upper(),15,G)
 for k in 2:
  var q=s.cars[k].pos
  var at=offset+Vector2(q.x,q.z)*scale_factor
  if k!=p.car and border.has_point(at):
   draw_circle(at,4,A)
   if wide:label(at.x,at.y+19,"AB"[k],14,A,true)
 var cursor=offset+Vector2(p.pos.x,p.pos.z)*scale_factor
 var angle=s.cars[p.car].yaw if p.seat==0 else p.yaw
 var arrow=PackedVector2Array()
 for point in [Vector2(0,-10),Vector2(7,8),Vector2(0,5),Vector2(-7,8)]:
  arrow.append(cursor+point.rotated(-angle))
 draw_circle(cursor,11,Color("091317"))
 draw_colored_polygon(arrow,A)
func map_overlay(s,p):
 var r=Rect2(mid-Vector2(305,307),Vector2(610,614))
 box(r.position.x-14,r.position.y-14,r.size.x+28,r.size.y+28)
 road_map(s,p,r,.9,true)
 label(r.position.x+18,r.position.y+33,"DRIPTON   ↑",20,G,false,true)
 label(r.position.x+18,r.end.y-15,"Paved",15,Color("c7c9b9"))
 label(r.position.x+89,r.end.y-15,"Dirt",15,Color("edb878"))
 label(r.position.x+145,r.end.y-15,"Minefield",15,P)
 label(r.end.x-174,r.end.y-15,"100 m grid   /   Release M",13,W)

const WARD_COLORS=[Color("d1d779"),Color("bfafec"),Color("e6bc73"),Color("eda078"),Color("7bc5cc"),Color("9acda7"),Color("f2d078"),Color("95b5e0")]
func town_map(s,p):
 var city=s.city
 var here=city.ward(p.pos)
 var scale_m=1.25
 var start=mid-Vector2(400,300)
 var offset=start+Vector2(320,450)*scale_m
 box(start.x-15,start.y-59,830,718)
 label(start.x,start.y-21,"DRIPTON    /    "+city.names[here].to_upper(),23,G,false,true)
 label(start.x+573,start.y-21,"NORTH  ↑      /      640 × 480 m",15,PALE_COLOR())
 for i in 8:
  var x=start.x+(i%4)*200
  var y=start.y+(i/4)*300
  var tint=WARD_COLORS[i]
  box(x,y,200,300,Color("172729").lerp(tint,.16 if here==i else .055))
  box(x+96,y,8,300,Color("66706a"))
  for j in 3:
   box(x,y+(69 if i<4 else 106)+87.5*j,200,5,Color("526058"))
  draw_rect(Rect2(x+1,y+1,198,298),tint if here==i else Color("87958666"),false,2.)
  var line_y=y+5 if i<4 else y+35
  box(x+4,line_y,192,24,Color("101d1eee"))
  label(x+100,line_y+18,"%02d   "%(i+1)+city.names[i].to_upper(),15,tint,true)
 box(start.x,mid.y-17.5,800,35,Color("285565"))
 for i in 4:
  var x=start.x+100+i*200
  box(x-9,mid.y-23,18,46,Color("cfccb4"))
  box(x-6,mid.y-23,12,46,Color("6f7169"))
  label(x+52,mid.y+5,["MILL","BELL","ARCH","RAIL"][i],13,W,true)
 for site in city.sites:
  var point=offset+Vector2(site.pos.x,site.pos.z)*scale_m
  var half=Vector2(site.hw,site.hd)*scale_m
  var area=Rect2(point-half,half*2)
  draw_rect(area.grow(1),Color("0c1719"))
  draw_rect(area,WARD_COLORS[site.ward] if site.index in [0,6] else Color("b2bbaf"))
 for i in 3:
  var exit_pos=city.exits[i]
  var point=offset+Vector2(exit_pos.x,exit_pos.z)*scale_m
  box(point.x-77,point.y-10,56,18,Color("111b1b"))
  label(point.x-49,point.y+4,"↑ %d"%(i+1),15,G,true)
 for i in 5:
  var where=offset+Vector2(s.FLAGS[i].x,s.FLAGS[i].z)*scale_m
  var color=flag_color(s,i)
  var at=where+Vector2(27,0)
  draw_line(where,at,color,2.)
  draw_circle(where,5,color)
  draw_circle(at,13,B)
  draw_arc(at,12,-PI*.5,-PI*.5+TAU*maxf(.005,s.progress[i]/s.CAPTURE),24,color,2.7)
  label(at.x,at.y+5,"ABCDE"[i],15,color,true)
 for q in s.players:
  if q.id==p.id or !q.alive or q.pig!=p.pig:continue
  var point=offset+Vector2(q.pos.x,q.pos.z)*scale_m
  draw_circle(point,10,Color("071514"))
  label(point.x,point.y+5,str(q.id+1),14,A,true)
 var player=offset+Vector2(p.pos.x,p.pos.z)*scale_m
 var arrow=PackedVector2Array()
 for vertex in [Vector2(0,-11),Vector2(8,9),Vector2(0,5),Vector2(-8,9)]:
  arrow.append(player+vertex.rotated(-p.yaw))
 draw_circle(player,13,Color("091317"))
 draw_colored_polygon(arrow,G)
 label(start.x,start.y+636,"You   /   "+city.street(p.pos),16,G)
 label(start.x+258,start.y+636,"Numbers   Allies",15,A)
 label(start.x+407,start.y+636,"Active",15,G)
 label(start.x+468,start.y+636,"Locked",15,LOCKED)
 label(start.x+535,start.y+636,"Secured   %d/5"%s.times.size(),15,A)
 label(start.x+700,start.y+636,"Release M",15,W)

func route_x(s,z):
 return mid.x-240+480.*clampf((s.BASE-z)/s.LENGTH,0.,1.)
func tracker(s,p):
 var area=s.district(s.lead() if p.pig else p.pos.z)
 var origin=mid.x-240
 var goal=s.pad(p) if p.pig else p.depot
 box(origin-20,25,520,105 if p.pig else 80)
 label(origin,51,"%02d   "%(area+1)+s.DISTRICTS[area].to_upper(),19,W,false,true)
 var left=s.lead() if p.pig else p.pos.z
 label(origin+395,50,("LEAD   " if p.pig else "DRAIN   ")+metres(maxf(0.,left-s.DRAIN)),15,G,true)
 for i in 12:
  var x=origin+40*i
  box(x,70,38,5,Color("495860"))
  box(x,70,38*clampf((s.BASE-left)/s.LEG-i,0.,1.),5,A)
  if p.pig and i+1<s.first_pad():box(x,70,38,5,Color("3a3030"))
  if p.pig and i+1==goal:box(x+37,62,3,19,G)
 for i in 2:
  var car=s.cars[i]
  var at=route_x(s,car.pos.z)
  var y=65+i*15
  if car.seats.count(-1)<3:
   draw_circle(Vector2(at,y),8,Color("154940"))
   label(at,y+4,"AB"[i],11,A,true)
  else:draw_circle(Vector2(at,y),3,Color("7b9195"))
 if !p.pig:
  var at=route_x(s,p.pos.z)
  box(at-1,66,2,15,W)
  box(route_x(s,s.base_z(p.depot))-2,69,4,7,G)
  label(origin,97,"YOUR DEPOT   %02d"%(p.depot+1),13,G)
  label(origin+364,97,"A / B   Cars",13,A)
 for q in s.players:
  if !q.pig or !q.alive or (!p.pig and !q.drone):continue
  var x=route_x(s,q.air.z if q.drone else s.base_z(s.pad(q)))
  var row=q.id%3
  var y=93+row*14 if p.pig else 65
  if p.pig:
   box(origin,y-1,480,1,Color("67798064"))
   box(x-15,y-6,30,13,Color("643b36") if q.drone else Color("293238"))
   label(x,y+4,"P%d"%(q.id+1),12,P if q.drone else (G if q.id==p.id else W),true)
  else:
   draw_colored_polygon(PackedVector2Array([Vector2(x-5,y-7),Vector2(x+5,y-7),Vector2(x,y+1)]),P)
func hangar(s,p):
 var pad=s.pad(p)
 var y=size.y-390
 var x=size.x-300
 reserved.append(Rect2(x,y,274,274))
 box(x,y,274,274)
 draw_texture_rect(preload("res://art/midge.png"),Rect2(x+9,y+9,256,160),false)
 box(x+9,y+139,256,30,Color("0c161ee7"))
 label(x+20,y+160,"MIDGE     /     FPV   06",16,W,false,true)
 label(x+16,y+197,"PAD   %02d"%pad,20,G,false,true)
 label(x+153,y+196,"AUTO" if p.pad==0 else "MANUAL",15,A)
 label(x+16,y+221,"End of "+s.DISTRICTS[pad-1],16)
 label(x+16,y+249,"Wheel   Select      R   Auto",15,PALE_COLOR())
func telemetry(p):
 var y=mid.y+15
 var fg=Color("c4f9dd")
 for side in [-1,1]:
  var x=mid.x+side*480
  box(x-50,y-36,100,73,Color("071412b8"))
  label(x,y-10,"KM/H" if side<0 else "ALT   /   M",13,fg,true)
  label(x,y+21,"%03d"%roundi(p.velocity.length()*3.6) if side<0 else "%.1f"%p.air.y,26,W,true,true)
  for j in range(-3,4):
   if j==0:continue
   var tick=Vector2(x-side*56,y+j*15.)
   draw_line(tick,tick-Vector2(side*(13 if j%2==0 else 7),0),fg,2)
  var d=Vector2.RIGHT.rotated(p.bank*.64)*side
  draw_line(mid+45*d,mid+85*d,Color("061413bd"),4.)
  draw_line(mid+45*d,mid+85*d,fg,1.7)
 label(mid.x,mid.y+size.y*(.23 if game.lab.active() else .32),"MOTOR    %02d%%"%roundi(100*p.load_factor),14,fg,true)
 for i in 24:box(mid.x-107+i*9,mid.y+size.y*(.23 if game.lab.active() else .32)+8,7,5,fg if i<p.load_factor*24 else Color("153029bd"))


func stroke(a,b,color,width=1.5):
 draw_line(a,b,Color("071310cf"),width+2.,true)
 draw_line(a,b,color,width,true)

func sight_arc(center,r,lo,hi,col,w=1.5):
 draw_arc(center,r,lo,hi,56,Color("081514c9"),w+2.,true)
 draw_arc(center,r,lo,hi,56,col,w,true)

func gunner(s,p):
 var cam=game.world.cam
 var zoom=game.world.optic
 var mint=Color("a1ffca")
 var rad=38. if zoom else 27.
 var extent=Vector2(minf(size.x*.31,450.),size.y*.253)
 if zoom:
  # Fade the edges of the sight without obscuring the flight path.
  if lens_shade==null:
   lens_shade=GradientTexture2D.new()
   lens_shade.width=512
   lens_shade.height=512
   lens_shade.fill=GradientTexture2D.FILL_RADIAL
   lens_shade.fill_from=Vector2(.5,.5)
   lens_shade.fill_to=Vector2.ONE
   var gradient=Gradient.new()
   gradient.offsets=PackedFloat32Array([0.,.47,.77,1.])
   gradient.colors=PackedColorArray([Color("03161200"),Color("03161200"),Color("03161240"),Color("021210ca")])
   lens_shade.gradient=gradient
  draw_texture_rect(lens_shade,Rect2(Vector2.ZERO,size),false)
  label(mid.x,49,"CAR %s    /    GUNNER    •    %d km/h"%["AB"[p.car],roundi(absf(s.cars[p.car].speed)*3.6)],17,mint,true)
  label(mid.x,size.y-35,"LMB   Fire      /      Release RMB   Wide view      /      E   Exit",16,W,true)
 for i in 4:
  var axis=Vector2.RIGHT.rotated(i*PI/2)
  var normal=axis.orthogonal()
  sight_arc(mid,rad,i*PI/2+.27,(i+1)*PI/2-.27,mint)
  stroke(mid+axis*8,mid+axis*18,mint)
  stroke(mid+axis*(rad-5),mid+axis*(rad+8),mint)
  if zoom:
   for j in range(1,7):
    var q=mid+axis*(rad+15+j*14)
    var tick=normal*(5 if j%3==0 else 2)
    stroke(q-tick,q+tick,mint,1.)
 draw_circle(mid,3.,B)
 draw_circle(mid,1.6,G)
 var magnification=game.turret_zoom if zoom else 1
 if zoom:
  for signx in [-1,1]:
   for signy in [-1,1]:
    var edge=mid+extent*Vector2(signx,signy)
    stroke(edge,edge-Vector2(signx*49,0),mint,2.)
    stroke(edge,edge-Vector2(0,signy*33),mint,2.)
  var left=mid.x-extent.x
  label(left+15,mid.y-extent.y+28,"OP-17    /    %d×"%magnification,17,mint)
  label(left+15,mid.y+extent.y-15,"WHEEL",14,mint)
  for i in 3:
   var step=(i+1)*2
   label(left+93+35*i,mid.y+extent.y-15,"%d×"%step,15,G if step==magnification else mint,true)
  var right=mid.x+extent.x-28
  for k in range(-4,5):
   var y=mid.y+26*k
   stroke(Vector2(right,y),Vector2(right+(18 if k==0 else 9),y),mint)
  label(right-29,mid.y-9,"%+d°"%roundi(rad_to_deg(cam.rotation.x)),15,mint,true)
 var best=null
 var score=INF
 for q in s.players:
  if !q.drone or cam.is_position_behind(q.air):continue
  var distance=s.eye(p).distance_to(q.air)
  if distance>195.:continue
  var pt=cam.unproject_position(q.air)
  if !Rect2(24,116,size.x-48,size.y-240).has_point(pt):continue
  if s.wall(s.eye(p),q.air)<distance-.01:continue
  var gap=clampf(9.+size.y*.13/(maxf(1.,distance)*tan(deg_to_rad(cam.fov*.5))),12.,42.)
  for i in [-1,1]:
   for j in [-1,1]:
    var corner=pt+Vector2(i,j)*gap
    stroke(corner,corner-Vector2(i*7,0),P)
    stroke(corner,corner-Vector2(0,j*7),P)
  var side=-1 if pt.x>mid.x else 1
  var mark_x=pt.x+side*(gap+45.)
  if absf(mark_x-mid.x)<88.:mark_x=pt.x-side*(gap+45.)
  if !zoom:label(mark_x,pt.y+4,"FPV  "+metres(distance),14,P,true)
  if pt.distance_to(mid)<score:
   score=pt.distance_to(mid)
   best=q
 if best!=null and zoom:
  label(mid.x+extent.x-77,mid.y+extent.y-15,"FPV   /   %d m"%roundi(best.air.distance_to(s.eye(p))),16,P,true)
  var guide=s.intercept_hint(s.eye(p),best)
  if guide!=null and !cam.is_position_behind(guide):
   var spot=cam.unproject_position(guide)
   var origin=cam.unproject_position(best.air)
   var delta=spot-origin
   if delta.length()>21 and Rect2(30,145,size.x-60,size.y-265).has_point(spot):
    for j in range(1,6):
     draw_circle(origin+delta*(j/6.),2.1,B)
     draw_circle(origin+delta*(j/6.),1.4,G)
    sight_arc(spot,6.,0,TAU,G)
    label(mid.x,size.y-67,"GOLD RING    /    ESTIMATED LEAD",15,G,true)
 elif zoom:
  label(mid.x,size.y-67,"SCANNING    /    NO DRONE IN VIEW",15,mint,true)

func _draw():
 if !game:return
 mid=size/2.
 if game.page=="loading":
  box(0,0,size.x,size.y)
  label(mid.x,mid.y,"WAITING FOR PLAYERS",40,G,true,true)
  return
 if game.page!="play" or game.escape or game.sim.done:return
 var s=game.sim
 var p=s.players[game.my]
 if game.world.optic and p.seat==1 and p.alive:
  gunner(s,p)
  if s.t-p.hit<.25:label(mid.x,mid.y+72,"HIT",18,G,true)
  if Input.is_key_pressed(KEY_M) or game.force_map:map_overlay(s,p)
  return
 if s.stage==2 and (Input.is_key_pressed(KEY_M) or game.force_map):
  town_map(s,p)
  return
 reserved=[Rect2(mid-Vector2(24,24),Vector2(48,48)),Rect2(26,104,270,32+s.events.size()*26)]
 var col=P if p.pig else A
 if game.lab.metrics:reserved.append(Rect2(26,145,302,330))
 if s.t-p.ouch<.28:box(0,0,size.x,size.y,Color(.96,.19,.12,.18*(1.-(s.t-p.ouch)/.28)))
 box(26,25,249,74)
 draw_texture_rect_region(ART,Rect2(36,33,56,56),Rect2(1272,157,385,385) if p.pig else Rect2(176,6,433,433))
 box(36,89,56,3,col)
 label(107,57,("PIG" if p.pig else "ORC")+"   /   P%d"%(p.id+1),24,col,false,true)
 label(107,82,"RUN  %d     /     "%s.round_no+["ROAD","DRAIN","VILLAGE"][s.stage],15)
 box(size.x-224,25,198,74)
 label(size.x-204,60,duration(s.t),30,W,false,true)
 label(size.x-204,84,"FLAGS   %d/5"%s.times.size(),14,G)
 for i in 5:
  box(size.x-125+i*17,73,13,11,flag_color(s,i) if s.stage==2 else Color("495454"))
 var hint=""
 var task=""
 if s.stage==0:
  tracker(s,p)
 if s.stage==2:
  var ward=s.city.ward(p.pos)
  box(mid.x-186,25,372,74)
  label(mid.x,56,"%02d   /   "%(ward+1)+s.city.names[ward].to_upper(),23,WARD_COLORS[ward],true,true)
  label(mid.x,82,s.city.street(p.pos)+("   /   B1" if p.pos.y<-.5 else "")+"    •    Hold M   Map",15,W,true)
  var objectives=PackedStringArray()
  for i in 5:
   if s.flag_active(i):objectives.append("ABCDE"[i])
  task=("Defend   /   " if p.pig else "Raise   /   ")+" + ".join(objectives)
  hint="Hold E for %ds     /     Saves every 2s     /     A + B   →   C + D   →   E"%int(s.CAPTURE)
  var close=s.near_flag(p.pos)
  var nearest=-1
  var dist=INF
  for i in 5:
   var completed=s.progress[i]>=s.CAPTURE
   var site_pos=s.FLAGS[i]
   var gap=p.pos.distance_to(site_pos)
   var active=s.flag_active(i)
   if active and gap<dist:
    dist=gap
    nearest=i
   var x=mid.x-147+56*i+10*s.FLAG_GROUP[i]
   box(x,105,50,30,B)
   label(x+25,125,"ABCDE"[i],16,flag_color(s,i),true)
   if !active and !completed:
    draw_arc(Vector2(x+39,118),3,PI,TAU,9,LOCKED,1.5,true)
    box(x+35,118,8,6,LOCKED)
   if active:box(x,105,50,2,G)
   box(x,133,50*s.progress[i]/s.CAPTURE,3,A if completed else G)
   if active and gap>2.25:mark(site_pos+Vector3.UP*4.5,"ABCDE"[i]+"   "+metres(gap),G)
  if !p.pig and close>=0:
   task=("Raising " if p.capture==close else "Hold E to raise ")+"ABCDE"[close]+"   /   "+s.NAMES[close]
   hint="Stay still     •     %.1f / %.1f s     •     Saves every 2 s"%[s.progress[close],s.CAPTURE]
   box(mid.x-266,size.y-35,532,4,Color("48554f"))
   box(mid.x-266,size.y-35,532*s.progress[close]/s.CAPTURE,4,G)
  elif !p.pig and nearest>=0:
   task="ABCDE"[nearest]+"     "+s.NAMES[nearest]+"     /     "+metres(dist)
 elif s.stage==0 and !p.pig:
  if !game.escape and !s.done:
   crew(s,p)
   if p.seat==0:dashboard(s,p)
  if p.pos.z<200:mark(Vector3(0,3.6,s.DRAIN),"DRAIN   %dm"%int(p.pos.distance_to(Vector3(0,0,s.DRAIN))),G)
  if p.car<0 and absf(p.pos.z-s.base_z(p.depot))>40:
   mark(Vector3(s.lane(s.base_z(p.depot)),5,s.base_z(p.depot)),"DEPOT %02d"%(p.depot+1),A)
  task="Reach the concrete drain"
  hint="WASD   Move     /     Shift   Sprint     /     Space   Jump"
  if p.car<0:
   var boarding=-1
   var nearest=4.9
   for j in 2:
    var car=s.cars[j]
    if !car.seats.has(-1):continue
    var d=p.pos.distance_to(car.pos)
    if d<190:mark(car.pos+Vector3.UP*2.96,"CAR "+"AB"[j]+"   "+metres(d),A)
    if d<nearest:
     nearest=d
     boarding=j
   if boarding>=0:
    task="E   Board car "+"AB"[boarding]+"   /   First open seat"
    hint="1   Driver     2   Gunner     3   Passenger     /     Open or bot seats"
  else:
   var own_car=s.cars[p.car]
   task=["Driver   /   Reach the drain","Gunner   /   Shoot down drones","Passenger   /   Watch for drones"][p.seat]
   if own_car.seats[0]<0:task="No driver   /   Press 1 to take the wheel"
   elif p.seat==0:
    if cos(own_car.yaw)<-.2:task="Turn around   /   The drain is behind you"
    elif p.pos.z-s.DRAIN<65:task="Line up with the center of the drain"
   hint=["WASD   Drive     Space   Brake","Mouse   Aim     Hold LMB   Fire","Mouse   Look"][p.seat]+"     /     E   Jump out at any speed"
   if p.seat==1:
    hint="LMB   Fire    /    Hold RMB   Optic    /    Wheel   Zoom    /    E   Exit"
   if p.seat==0:
    for q in s.players:
     if q.drone and q.air.distance_to(p.pos)<195 and s.wall(s.eye(p),q.air)>=s.eye(p).distance_to(q.air):
      mark(q.air+Vector3.UP*.75,"FPV",P)
 elif !p.pig:
  var left=maxf(0.,p.pos.z-14.55)
  box(mid.x-198,25,396,68)
  label(mid.x-179,55,"PRONE    /    DRAIN",22,W,false,true)
  label(mid.x+111,54,"%.1f m left"%left,17,G,true)
  box(mid.x-178,70,356,6,Color("4d544f"))
  box(mid.x-178,70,356*clampf(1.-left/24.45,0.,1.),6,G)
  task="Exit    /    "+["1   West","2   Center","3   East"][p.exit]
  hint="W   Crawl    •    S   Back    •    Hold RMB   First person    •    1–3   Exit"
 if p.pig:
  if s.stage==0:task="Stop the orcs before they reach the drain"
  elif s.stage==1:task="Orcs in the drain   /   Find a disguise"
  var disguise="Aim at an object and press F"
  if p.copy>=0:disguise="F   Leave "+s.TYPES[p.copy]
  elif p.lock>s.t:disguise="Disguise in %ds"%ceil(p.lock-s.t)
  elif s.stage>0 and !p.drone:
   var target=s.copy_target(p)
   if target>=0:disguise="F   Copy "+s.TYPES[target]
  hint="" if s.stage==0 else disguise+"     /     "
  if s.stage!=1:hint+=("Q   Launch drone" if p.fly<=s.t else "Drone in %ds"%ceil(p.fly-s.t))
  if !p.drone and p.alive and s.stage==0:
   hangar(s,p)
   task="Pad %02d   /   End of "%s.pad(p)+s.DISTRICTS[s.pad(p)-1]
   hint+="     /     A & B   Cars     •     Pink   Airborne pigs"
  if p.copy>=0 and s.stage>0 and !p.drone:
   task=s.TYPES[p.copy]+"    /    "+("Moving" if p.move else "Blending in")
   hint="Shift   Sprint    Ctrl   Crouch    F   Drop disguise"
   if s.stage==2:hint+="    /    "+("Q   Drone" if p.fly<=s.t else "Drone in %ds"%ceil(p.fly-s.t))
  if p.drone:
   telemetry(p)
   task="FPV   /   Fly into an orc or a car"
   hint="WASD   Fly    Shift   Boost    Space   Rise    Ctrl   Dive    Q   Recall"
   if s.stage==0:
    var best_target=null
    var closest=350.
    for q in s.players:
     if q.pig or !q.alive or q.car>=0 and s.cars[q.car].seats.find_custom(func(idx):return idx>=0)!=q.seat:continue
     var distance=q.pos.distance_to(p.air)
     if distance<closest and s.wall(p.air,q.pos+Vector3.UP)>=p.air.distance_to(q.pos+Vector3.UP):
      best_target=q
      closest=distance
    if best_target!=null:
     var unit=s.cars[best_target.car] if best_target.car>=0 else best_target
     var safe=s.protected_spawn(best_target.pos.z,unit)
     mark(best_target.pos+Vector3.UP*3,("PROTECTED" if safe else ("CAR" if best_target.car>=0 else "ORC"))+"   %dm"%int(closest),A if safe else G)
   for signx in [-1,1]:
    for signy in [-1,1]:
     var o=mid+Vector2(signx*mid.x*.74,signy*mid.y*.62)
     draw_line(o,o-Vector2(signx*52,0),A,2)
     draw_line(o,o-Vector2(0,signy*52),A,2)
 if s.stage==0 and !p.pig and p.alive:
  label(mid.x,122,"Hold M   /   Valley map",14,PALE_COLOR(),true)
  if s.t-p.checkpoint_time<3. and p.alive:
   box(mid.x-155,176,310,53)
   label(mid.x,210,"DEPOT %02d   /   SAVED"%(p.depot+1),25,G,true,true)
  for zone in s.roads.fields:
   if absf(zone.z-p.pos.z)<55. and absf(zone.x-p.pos.x)<33.:
    box(mid.x-130,126,260,34,Color("862f20ef"))
    label(mid.x,149,"CAUTION    /    MINEFIELD",18,W,true)
    break
 if !p.alive:
  task="Spectating pigs   /   Tab to switch" if p.pig else "Respawn in  %ds"%maxi(0,ceili(p.respawn-s.t))
  hint="One life   /   Stay for the next run" if p.pig else "Returning to the drain" if s.stage==1 else "Regroup in Dripton"
  if !p.pig and s.stage==0:hint="Regroup at depot %02d   /   "%(p.depot+1)+s.DISTRICTS[p.depot]
 if p.alive and p.seat not in [0,2] and (p.pig or s.stage!=1) and (p.copy<0 or p.drone or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)):
  if p.seat==1:gunner(s,p)
  elif game.world.shoulder>.72 and p.reload==0.:
   sight_arc(mid,9.,.35,TAU-.35,Color("ff7350"),1.3)
   draw_circle(mid,3.,B)
   draw_circle(mid,1.7,Color("ff522c"))
  elif p.reload==0.:
   draw_circle(mid,4,Color("13191dbc"))
   draw_circle(mid,2.1,W)
  for j in 4:
   var v=Vector2.RIGHT.rotated(j*PI/2.)
   if p.seat!=1 and game.world.shoulder<=.72 and p.reload==0.:
    var gap=7.+p.kick.length()*410.+(3 if p.move else 0)
    stroke(mid+v*gap,mid+v*(gap+7),W)
   if s.t-p.hit<.22:draw_line(mid+v.rotated(.785)*9,mid+v.rotated(.785)*19,G,3.)
 var h=size.y
 box(26,h-99,240,73)
 label(45,h-65,"HEALTH     %d / %d"%[p.hp,10 if p.pig else 3],21,W,false,true)
 var count=10 if p.pig else 3
 for i in count:box(45+i*(201./count),h-52,198./count-3,9,col if i<p.hp else Color("39464e"))
 var ammo="K-20    %02d / 20"%p.ammo
 var note="%d spare   /   +20 in %ds"%[p.reserve,ceili(p.supply-s.t)]
 if p.reserve>=s.MAX_RESERVE:note="%d spare   /   Full reserve"%p.reserve
 if p.reserve>0 and p.ammo<s.MAG:note="R   Reload   /   %d spare"%p.reserve
 if p.pig:
  ammo="MIDGE    /    LIVE" if p.drone else ("HIDDEN" if p.copy>=0 else "VISIBLE")
  note="V/S    %+.1f m/s"%p.velocity.y if p.drone else "One life   /   %d hits left"%p.hp
  if s.stage==2 and p.alive:note="Oink in %ds   /   %d HP"%[ceili(30.-fmod(s.t-s.phase,30.)),p.hp]
  if s.stage==2 and !p.drone and p.copy<0:ammo="K-20    %02d / 20"%p.ammo
 elif p.seat>=0:
  ammo=["DRIVER","MOUNTED GUN","PASSENGER"][p.seat]
  note="Car  "+("A" if p.car==0 else "B")+"    /    %d km/h"%roundi(absf(s.cars[p.car].speed)*3.6)
  if p.seat==1:
   ammo="OP-17    /    %d×"%(game.turret_zoom if game.world.optic else 1)
   note="Unlimited belt   /   %d× optic"%game.turret_zoom
 if p.reload>0.:
  ammo="RELOADING    %.1fs"%maxf(0.,p.reload-s.t)
  note=""
 if s.stage==1 and !p.pig:
  ammo="PIPE    %02d"%(roundi(s.pipe_lane(p)/1.52)+3)
  note="Crawling" if p.move else "Prone"
 if p.seat!=0:
  box(size.x-266,h-99,240,73)
  label(size.x-246,h-64,ammo,22,G,false,true)
  label(size.x-246,h-40,note,15)
  if p.reload>0.:
   box(size.x-245,h-49,196,6,Color("556364"))
   box(size.x-245,h-49,196*clampf(1.-(p.reload-s.t)/s.RELOAD_TIME,0.,1.),6,G)
 box(mid.x-326,h-99,652,73)
 label(mid.x,h-65,task.to_upper(),23,G,true,true)
 label(mid.x,h-41,hint,16,W,true)
 label(29,126,"Esc   Menu    /    F3   Debug    /    F4   Stats",14,PALE_COLOR())
 for i in mini(s.events.size(),3):label(29,(413 if game.lab.metrics else 163)+i*26,s.events[i],15)
 diagnostics(s)
 if !s.done and !game.escape and s.stage==0 and !p.pig and (Input.is_key_pressed(KEY_M) or game.force_map):map_overlay(s,p)

func PALE_COLOR():
 return Color("cbdbd9")


func diagnostics(s):
 var lab=game.lab
 var x=26.
 var y=146.
 if lab.metrics:
  box(x,y,294,241)
  label(x+16,y+30,"%.0f FPS"%Engine.get_frames_per_second(),23,G,false,true)
  var mean=0.
  for ms in lab.frames:mean+=ms
  mean/=maxi(1,lab.frames.size())
  label(x+109,y+28,"%.1f ms   /   %d calls"%[mean,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)],14,PALE_COLOR())
  var base=y+81
  box(x+16,y+42,262,40,Color("04090bb9"))
  box(x+16,base-16.67,262,1,Color("6e7d72"))
  for j in lab.frames.size():
   var v=lab.frames[j]
   var h=clampf(v,1.,40.)
   box(x+274.-(lab.frames.size()-1-j)*2.59,base-h,2.,h,A if v<18. else (G if v<34 else P))
  var info=lab.info(game)
  for j in info.size():
   draw_string(game.ui.mono,Vector2(x+16,y+107+22*j),info[j],HORIZONTAL_ALIGNMENT_LEFT,-1,15,G if j==0 else W)
 if lab.active():
  var state="TEST   /   "+lab.title
  if lab.slow:state+="    ¼×"
  if lab.idle:state+="    IDLE"
  if lab.shield:state+="    SHIELD"
  if lab.supplies:state+="    REFILL"
  box(mid.x-251,size.y-150,502,40)
  label(mid.x,size.y-124,state,15,G,true)
 if game.clock<lab.until:
  box(mid.x-193,size.y-208,386,41)
  label(mid.x,size.y-181,lab.message,17,A,true)


