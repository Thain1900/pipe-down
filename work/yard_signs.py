from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
import numpy as np
from math import pi,cos,sin

out=Path(__file__).parent/'yard_bake'
out.mkdir(exist_ok=True)
sheet=Image.new("RGB",(2048,2048),"#d8caaa")
cream="#f6ecc9";dark="#162f31";red="#b03928";gold="#f4b442";teal="#165453"
def lettering(d,txt,y,w,h,tint,font="impact"):
    f=ImageFont.truetype("C:/Windows/Fonts/"+font+".ttf",175)
    x0,y0,x1,y1=f.getbbox(txt)
    tile=Image.new('L',(x1-x0+6,y1-y0+6))
    ImageDraw.Draw(tile).text((3-x0,3-y0),txt,font=f,fill=255)
    stamp=tile.resize((w,h),Image.Resampling.LANCZOS)
    d.bitmap(((512-w)//2,y),stamp,fill=tint)
def panel(background,edge=cream):
    global tile,d
    tile=Image.new('RGB',(512,512),background);d=ImageDraw.Draw(tile)
    d.rounded_rectangle((13,13,498,498),23,outline=edge,width=6)
def save(i):
    sheet.paste(tile,(512*(i%4),512*(i//4)))
def title(i,word,bg,ink):
    panel(bg,ink);lettering(d,word,101,419,310,ink,"arialbd");save(i)
panel(cream,dark)
lettering(d,"DRIPTON",51,383,133,teal)
d.rectangle((21,211,491,356),fill=teal)
lettering(d,"MUNICIPAL  •  04",237,402,89,cream)
lettering(d,"KEEP LID CLOSED",390,358,61,dark,"arialbd")
save(0)
panel(cream)
for j in range(-1,5):
    y=j*147;d.polygon([(0,y+61),(512,y),(512,y+72),(0,y+134)],red)
save(1)
title(2,"IN MEMORY OF PIP",dark,"#e8b965")
title(3,"ORCHARD  07",red,cream)
panel("#157b70")
for j in range(14):
    a=pi*j/7
    d.polygon([(256,253),(256+505*cos(a),253+505*sin(a)),(256+505*cos(a+.194),253+505*sin(a+.194))],"#1c9685")
d.ellipse((57,129,451,401),cream)
d.ellipse((65,134,443,396),red)
d.polygon([(151,306),(192,236),(211,178),(246,147),(281,156),(306,193),(334,237),(360,295),(340,348),(269,363),(189,353)],gold)
d.ellipse((149,230,357,357),gold)
d.line((246,164,247,141,223,119),fill=dark,width=11)
d.ellipse((251,124,325,148),fill="#94c053")
d.ellipse((172,264,216,313),fill=cream)
lettering(d,"P E A R",33,381,71,cream)
lettering(d,"F I Z Z",408,342,53,cream)
save(4)
title(5,"PEAR FIZZ",teal,cream)
title(6,"0.50",dark,"#89e4b2")
walnut="#523c2b"
title(7,"DRY   •   SPLIT",walnut,cream)
for i,s in enumerate(["APPLES   3","LEMONS  2","PEARS    4"]):title(8+i,s,dark,cream)
title(11,"MILLBANK   •   FRUIT",walnut,cream)
title(12,"TELEPHONE",cream,dark)
panel(cream,teal)
d.arc((88,93,424,411),195,345,teal,72)
for x in [144,368]:d.rounded_rectangle((x-65,177,x+65,239),19,teal)
d.polygon([(188,212),(325,212),(411,374),(101,374)],teal)
d.ellipse((201,243,311,351),cream)
save(13)
# Print wear and fibre grain are part of the shared signage texture.
rng=np.random.default_rng(8645)
arr=np.asarray(sheet,dtype=float)
cloud=np.asarray(Image.fromarray(rng.normal(size=(142,142)).astype('f')).resize(sheet.size,Image.Resampling.BICUBIC))
grain=rng.normal(size=sheet.size)
chip=np.clip((cloud+grain*.46-1.87)*1.37,0,.96)[:,:,None]
arr=arr*(.935+.051*cloud+.054*grain)[:,:,None]
arr=arr*(1-chip)+chip*np.array([125,108,86])
(out/'signs.rgb').write_bytes(np.clip(arr,0,255).astype('uint8').tobytes())
