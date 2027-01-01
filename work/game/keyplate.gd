extends Button
const STEEL=preload("res://art/metal_Diffuse.jpg")
const ART=preload("res://art/title.png")
const ICE=Color("f0eee5")
const BRASS=Color("ffc04b")
const BLACK=Color("111817")
var game
var caption=""
var suffix=""
var symbol=""
var picked=false
var heat=0.
var flash=0.
var glint=0.
func configure(root,heading,icon,extra,highlight,action):
 game=root
 caption=heading
 symbol=icon
 suffix=extra
 picked=highlight
 flat=true
 mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
 for id in ["normal","pressed","focus","disabled","hover","hover_pressed"]:add_theme_stylebox_override(id,StyleBoxEmpty.new())
 mouse_entered.connect(func():
  if !disabled:
   if caption!="TEST":game.ui_sound(false)
   glint=1.)
 pressed.connect(func():
  if caption!="TEST":game.ui_sound(true)
  action.call())
 button_down.connect(func():flash=1.)
func _process(dt):
 var before=heat
 heat=move_toward(heat,1. if is_hovered() or has_focus() else 0.,dt*7.)
 if before!=heat or flash>0 or glint>0 or picked:
  flash=move_toward(flash,0.,dt*5)
  glint=move_toward(glint,0.,dt*1.9)
  queue_redraw()
func line(a,b,c,w=2.):draw_line(Vector2(a[0],a[1]),Vector2(b[0],b[1]),c,w,true)
func glyph(c):
 match symbol:
  "play":
   draw_colored_polygon(PackedVector2Array([Vector2(-7,-11),Vector2(-7,11),Vector2(10,0)]),c)
  "host":
   for y in [-9,2]:
    draw_rect(Rect2(-10,y,21,8),c,false,1.7)
    draw_circle(Vector2(-5,y+4),1.5,c)
  "join":
   draw_arc(Vector2(-3,0),9,1.,5.3,25,c,1.9,true)
   line([-4,0],[13,0],c)
   line([6,-6],[12,0],c)
   line([6,6],[12,0],c)
  "settings":
   for i in 3:
    var y=-8+i*8
    var x=5 if i==1 else -4
    line([-11,y],[x-3,y],c,1.6)
    line([x+3,y],[11,y],c,1.6)
    draw_circle(Vector2(x,y),2.8,c,false,1.6,true)
  "power":
   draw_arc(Vector2.ZERO,9,-.91,4.05,30,c,2.,true)
   line([0,-12],[0,1],c)
  "back":
   line([-9,0],[10,0],c)
   line([-9,0],[-1,-8],c)
   line([-9,0],[-1,8],c)
  "book":
   draw_rect(Rect2(-8,-10,16,21),c,false,1.7)
   for j in 3:line([-4,-5+5*j],[4,-5+5*j],c,1.5)
  "next":
   for j in [-7,1]:
    line([j,-9],[j+8,0],c)
    line([j,9],[j+8,0],c)
func letters(pos,s,sz,c,display=true):
 draw_string(game.big if display else game.bold,pos,s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,c)
func _draw():
 var card=symbol in ["pig","orc"]
 var strong=picked and !card
 var w=size.x
 var h=size.y
 var compact=symbol=="seat"
 var offset=Vector2(0 if card or compact else 6.*heat,2.5*flash)
 draw_set_transform(offset)
 var edge=11.
 var poly=PackedVector2Array([Vector2(0,0),Vector2(w-edge,0),Vector2(w,edge),Vector2(w,h),Vector2(edge,h),Vector2(0,h-edge)])
 var uv=PackedVector2Array()
 for v in poly:uv.append((v+Vector2(43,31+fmod(position.y,420)))/720.)
 var depth=1. if button_pressed else 4.
 draw_set_transform(offset+Vector2(0,depth))
 draw_colored_polygon(poly,Color("5b3c16") if strong else Color("040706"))
 draw_set_transform(offset)
 var base=Color("ffc448") if strong else Color("202928")
 if card and picked:base=Color("443821")
 draw_colored_polygon(poly,base.lightened(heat*.08))
 draw_polygon(poly,PackedColorArray([Color(1.,.79,.38,.31) if strong else Color(.51,.61,.63,.23)]),uv,STEEL)
 var trim=BRASS if picked else Color("818b88").lerp(ICE,heat)
 var text_color=BLACK if strong else ICE
 var border=poly.duplicate()
 border.append(poly[0])
 draw_polyline(border,trim if card and picked or has_focus() else Color(trim,.38),2 if picked and card or has_focus() else 1.,true)
 line([1,1],[w-edge-1,1],Color(1,1,1,.36 if strong else .13),1.)
 if compact:
  var tone=BRASS if heat>.05 else ICE
  var span=game.bold.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x
  letters(Vector2(round((w-span)/2),h*.5+5),caption,14,tone,false)
 elif card:
  var box=Rect2(7,7,h-14,h-14)
  draw_texture_rect_region(ART,box,Rect2(1272,157,385,385) if symbol=="pig" else Rect2(176,6,433,433),Color.WHITE if picked else Color(.75,.79,.79))
  letters(Vector2(h+9,h*.5-1),caption,28,BRASS if picked else ICE)
  letters(Vector2(h+9,h*.5+22),suffix,14,ICE,false)
  var here=Vector2(w-22,h*.5)
  draw_circle(here,8,trim,false,1.5,true)
  if picked:draw_circle(here,4.6,BRASS)
  if heat>0:line([13,h-3],[w-3,h-3],Color(BRASS,heat))
 else:
  var tint=BLACK if strong else (BRASS if heat>.05 else Color("b9c4c0"))
  draw_set_transform(offset+Vector2(32 if w>160 else 21,h/2))
  glyph(tint)
  draw_set_transform(offset)
  line([60 if w>160 else 43,13],[60 if w>160 else 43,h-13],Color(tint,.32),1.)
  letters(Vector2(80 if w>160 else 52,h*.5+(10 if strong else 8)),caption,31 if strong else 23,text_color)
  if suffix!="":
   var length=game.bold.get_string_size(suffix,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x
   letters(Vector2(w-22-length,h*.5+5),suffix,15,BRASS if !strong else BLACK,false)
  elif w<160:pass
  elif strong:
   for k in 4:
    var x=w-27-k*11
    line([x-10,h-13],[x,13],Color(BLACK,.22+.16*cos(k*.68+game.clock*3.)),6)
  else:
   var x=w-26+heat*5
   line([x-5,h*.5-5],[x,h*.5],tint,1.8)
   line([x-5,h*.5+5],[x,h*.5],tint,1.8)
  if heat>0.:line([2,3],[2,h-12],Color(BRASS,heat),3)
 if glint>0:
  var x=lerpf(18,w-20,1.-glint)
  line([x-11,h-2],[x+11,3],Color(1,1,1,.135*sin(glint*PI)),11.)
 draw_set_transform(Vector2.ZERO)
