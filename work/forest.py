"""Generate the foliage and bark used by trees.gd with Python, Pillow and NumPy."""
from pathlib import Path
from math import sin, cos, pi
from random import Random
from PIL import Image, ImageDraw
import numpy as np

SIZE = 768
S = SIZE * 3
R = Random(896012)
rn = R.uniform
atlas = Image.new("RGBA", (SIZE*2, SIZE*2))


def shade(color, v):
    return tuple(max(0,min(255, round(c*v))) for c in color)


def point(p, a, d):
    return p[0]+sin(a)*d, p[1]-cos(a)*d


def xy(p):
    return round(S*(.5+(p[0]-.5)*(.76 if tile==2 else .81 if tile==3 else 1))), round(S*p[1])


def stick(a,b,w,color):
    pen.line([xy(a),xy(b)], color, max(1,round(w*S)))


def leaf(p,a,scale,color):
    # Two different halves, with a midrib, a point and shallow serrations.
    axis=(sin(a)*scale,-cos(a)*scale)
    breadth=rn(.10,.37)
    def v(t,w):
        return xy((p[0]+t*axis[0]-w*breadth*axis[1],p[1]+t*axis[1]+w*breadth*axis[0]))
    for side in [-1,1]:
        half=[v(0,0)]
        for k in range(1,9):
            t=k/9.
            width=sin(pi*t)**.7*(.83 if k%2 else 1)
            half.append(v(t,width*side))
        pen.polygon(half+[v(1,0)],shade(color,1+side*.095))
        for vein in (.11,.29,.47,.65):
            pen.line([v(vein,0),v(vein+.19,side*.66)],shade(color,1.13+side*.095),1)
    pen.line([v(0,0),v(.8,0)],shade(color,1.19),2)


def broadleaf(warm):
    palette=[(85,107,57),(102,117,61),(111,126,72),(129,136,72),(92,110,69)]
    if warm:
        palette=[(103,109,52),(127,126,65),(153,136,66),(129,113,47),(106,111,65)]

    def twig(p,a,length,level,light):
        wood=(90,72,50)
        angle=a
        widths=[.0021,.0041,.008,.016]
        steps=[6,5,5,7][level]
        shoots=[]
        angle_step=rn(-.10,.10)
        for i in range(steps):
            q=point(p,angle,length/steps)
            stick(p,q,widths[level]*(1-.72*i/steps),shade(wood,light))
            p=q
            angle+=angle_step+rn(-.17,.17)
            if level>0:
                if i==0 or (i==1 and level==3):continue
                growth=rn(.5,1.04)*(1 if i%2 else -1)
                if i==steps-1:growth*=.17
                shoots.append((p,.79*(angle+growth),length*rn(.47,.70),level-1,light*rn(.82,1.16)))
            elif i>=1:
                a=angle+rn(.42,1.33)*(1 if i%2 else -1)
                if i==steps-1:a=angle+rn(-.22,.22)
                tone=shade(R.choice(palette),light*rn(.86,1.2))
                leaf(p,a,rn(.037,.077),tone)
                if R.random()<.38:
                    leaf(p,angle+rn(-.65,.65),rn(.032,.057),shade(tone,1.1))
        for sprout in shoots:
            twig(*sprout)

    for d in [-1,1]:
        twig((.5,.988),d*rn(.55,.76),rn(.31,.37),3,.86)
    twig((.5,.988),rn(-.12,.12),.421,3,1.)


def spruce(silver):
    palette=[(58,84,60),(71,95,68),(84,106,78),(96,114,80)] if silver else [
        (55,76,44),(62,89,49),(83,102,57),(91,109,62)]
    def plume(p,a,length,v):
        color=shade(R.choice(palette),v)
        bend=rn(-.027,.027)
        for i in range(18):
            q=point(p,a,length/18)
            stick(p,q,.0023,shade(color,.7))
            p=q
            a+=bend+rn(-.035,.035)
            for k in range(5):
                d=rn(.012,.033)*(1-.47*i/18)
                b=a+rn(.22,1.2)*(1 if k%2 else -1)
                stick(p,point(p,b,d),rn(.0014,.0036),shade(color,rn(.68,1.32)+i*.009))
    def bough(p,a,length):
        for i in range(12):
            q=point(p,a,length/12)
            stick(p,q,.005-.0003*i,(76,74,45))
            p=q
            a=a*.95+rn(-.092,.092)
            if i==0:continue
            v=rn(.72,1.16)+i*.011
            plume(p,a+rn(.33,.95)*(1 if i%2 else -1),rn(.081,.153)*(1-.02*i),v)
            if i%3==0 or i==11:plume(p,a,rn(.061,.102),v)
    p=(.5,.99)
    a=rn(-.08,.08)
    for i in range(24):
        q=point(p,a,.033)
        stick(p,q,.019-.00072*i,(85,63,43))
        a+=rn(-.038,.038)
        p=q
        if i<2:continue
        length=rn(.255,.424)*(1-.82*i/24)
        bough(p,a+rn(.85,1.57)*(1 if i%2 else -1),length)
        if i%3==0:bough(p,a+rn(-.83,.83),length*.76)
    plume(p,a,.132,1.14)


for tile in range(4):
    card=Image.new("RGBA",(S,S))
    pen=ImageDraw.Draw(card)
    if tile<2:spruce(tile==1)
    else:broadleaf(tile==3)
    card=card.resize((SIZE,SIZE),Image.Resampling.LANCZOS)
    print("tile",tile,card.getbbox())
    atlas.paste(card,(SIZE*(tile%2),SIZE*(tile//2)))

dest=Path(__file__).resolve().parent/"game"/"forest"/"sprays.png"
dest.parent.mkdir(exist_ok=True,parents=True)
atlas.save(dest)


def draw_bark(size=1024):
    """Tileable rain-darkened bark with wandering fissures and lichen patches."""
    rng=np.random.default_rng(2473)
    y,x=np.mgrid[:size,:size].astype(np.float32)/size
    def clip(a):
        return np.clip(a,0.,1.)
    def noise(w,h,u=x,v=y):
        lut=rng.uniform(-1,1,(h,w)).astype(np.float32)
        a,b=u*w,v*h
        j,k=np.floor(a).astype(int),np.floor(b).astype(int)
        s,t=(a-j).astype(np.float32),(b-k).astype(np.float32)
        s=s*s*(3-2*s)
        t=t*t*(3-2*t)
        lo=(1-s)*lut[k%h,j%w]+s*lut[k%h,(j+1)%w]
        hi=(1-s)*lut[(k+1)%h,j%w]+s*lut[(k+1)%h,(j+1)%w]
        return lo*(1-t)+hi*t
    def save(name,fields):
        arr=(255*clip(np.stack(fields,axis=-1))).astype(np.uint8)
        Image.fromarray(arr).save(dest.parent/name,quality=95,subsampling=0)
    fine=noise(501,390)
    fiber=noise(331,118)*.56+fine*.27+noise(285,39)*.25
    rough=noise(110,65)*.62+noise(253,158)*.38
    u=x+.021*noise(5,4)+.009*noise(29,13)+.004*noise(57,42)+.0025*rough+.001*fine
    v=y+.034*noise(9,7)+.011*noise(35,27)+.005*rough
    plates=noise(26,6,u,v)+.23*noise(57,18,u,v)
    grooves=clip(abs(plates)*4.1)**.6
    fissures=clip(abs(noise(61,14,u,v)+.15*rough)*5.)**.7
    striae=noise(127,22,u,v)
    height=.58*grooves+.26*fissures+.11*striae+.09*rough+.064*fiber
    value=.16+.218*height+.044*rough+.077*fiber+.066*noise(28,12,u,v)+.035*noise(5,5)
    lichen=clip(4*(.54*noise(13,17)+.31*noise(41,40)+.17*rough+.16*fine-.38))
    moss=clip(3*(noise(9,11)+.4*rough-.56))
    save("furrow.jpg",[value*1.10+.118*lichen-.06*moss,value+.16*lichen,value*.89+.14*lichen-.045*moss])
    dx=(np.roll(height,1,1)-np.roll(height,-1,1))*2.35
    dy=(np.roll(height,-1,0)-np.roll(height,1,0))*2.35
    length=np.sqrt(dx*dx+dy*dy+1)
    save("furrow_normal.jpg",[.5+.5*dx/length,.5+.5*dy/length,.5+.5/length])
    Image.fromarray((255*clip(.93-.22*height+.16*rough+.15*lichen)).astype(np.uint8)).save(dest.parent/"furrow_rough.jpg",quality=94)


draw_bark()
