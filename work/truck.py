"""Build PIPE DOWN's scout vehicle. Run with Python 3, numpy and Pillow,
then run Godot 4.4 --headless --path game -s truck.gd to bake the resources."""
from pathlib import Path
from math import sin,cos,tau,pi
from collections import defaultdict
import struct
import numpy as np
from PIL import Image,ImageDraw

root=Path(__file__).parent/'vehicle_bake'
root.mkdir(exist_ok=True)
rng=np.random.default_rng(42)
N=1024

def noise(k,w=None):
    return np.asarray(Image.fromarray(rng.normal(0,1,(k,w or k)).astype('f')).resize((N,N),Image.Resampling.BICUBIC))

def texture():
    # Chipped enamel, water streaks, dried silt and scratches.
    grain=noise(N)
    mottling=noise(8)*10+noise(25)*8+noise(94)*6+noise(330)*7+grain*6
    streaks=noise(6,340)
    scratches=Image.new('L',(N,N))
    d=ImageDraw.Draw(scratches)
    for i in range(625):
        x,y=rng.uniform(0,N,2)
        a,b=rng.normal(0,(24,11))
        d.line((x,y,x+a,y+b),fill=int(rng.uniform(80,252)),width=1+i%13//12)
    scuff=np.asarray(scratches)/255.
    rust=np.clip((noise(25)+noise(150)*.55+noise(380)*.46+grain*.19-1.86)*2,0,1)
    rain=np.clip(streaks+noise(36)*.3-1,0,1)
    base=217+mottling+rain*18+scuff*70-rust*80
    height=noise(96)*.06+grain*.025-rust*.36-scuff*.4+rain*.10
    v,u=np.gradient(height)
    rgb=np.stack([base+rust*71,base-rust*15,base-rust*60],2)
    normals=np.stack([-u*283+128,v*283+128,np.full_like(u,255.)],2)
    rough=165+noise(10)*30+grain*10-rain*90+rust*55
    # Rain-streaked laminated glass with a cool horizon and dark perimeter seal.
    yy,xx=np.mgrid[0:N,0:N]/N
    sky=145.-83*yy+noise(4,9)*13+noise(14,23)*5
    skyline=.61+noise(1,10)*.072+noise(1,68)*.017+noise(9,222)*.006
    sky-=np.clip(80*(yy-skyline),0,1)*46
    sky+=np.clip(streaks-1,0,1)*14+grain*5
    tiny=np.clip((noise(148,404)-1.46)*2,0,1)
    sky+=tiny*45-np.roll(tiny,4,0)*31
    sky*=np.clip(np.minimum.reduce([xx*2,(1-xx)*2,yy,1-yy])*13+.22,.2,1)
    pane=np.stack([sky*.71,sky*.92,sky*1.09],2)
    for name,data in [('glass',pane),('enamel',rgb),('etch',normals),('roughness',np.repeat(rough[:,:,None],3,axis=2))]:
        (root/(name+'.rgb')).write_bytes(np.clip(data,0,255).astype('uint8').tobytes())

X,Y,Z=np.eye(3)
I=np.eye(3)
def rx(a):return np.array([X,[0,cos(a),-sin(a)],[0,sin(a),cos(a)]])
def ry(a):return np.array([[cos(a),0,sin(a)],Y,[-sin(a),0,cos(a)]])
def rz(a):return np.array([[cos(a),-sin(a),0],[sin(a),cos(a),0],Z])
def unit(a):return a/np.linalg.norm(a)
def cycle(n):return np.arange(n)*tau/n
def mat(col,slot=0):return slot,np.array(list(bytes.fromhex(col)),float)
iron=mat('43484b')
bright=mat('a5a59b')
black=mat('191e22')
steel=mat('62696a')
glass=mat('ffffff',2)
lamp=mat('ffebc7',4)
tail=mat('ff2413',3)
amber=mat('ff8713',3)
white=mat('f6eeda')
red=mat('cf412a')
brass=mat('e1a947')
rubber=mat('323133',1)
lug=mat('464542',1)
mesh=defaultdict(list)

def face(pts,c,dir):
    pts=np.asarray(pts)
    norm=unit(np.cross(pts[1]-pts[0],pts[2]-pts[0]))
    if np.dot(norm,dir)>0:pts=pts[::-1]
    else:norm=-norm
    mesh[c[0]].append((pts,norm,c[1]))

def prism(p,size,c,r=I,ch=0):
    x,y,z=np.asarray(size)*.5
    ch=min(ch,x*.85,y*.85)
    xy=[(-x,-y),(x,-y),(x,y),(-x,y)]
    if ch:xy=[(-x+ch,-y),(x-ch,-y),(x,-y+ch),(x,y-ch),(x-ch,y),(-x+ch,y),(-x,y-ch),(-x,-y+ch)]
    loft(p,xy,z,c,r)

def loft(p,xy,z,c,r=I):
    ends=[]
    for f in [-1,1]:
        end=np.asarray([[x,y,f*z] for x,y in xy])@r.T+p
        ends.append(end)
        face(end,c,f*r[:,2])
    a,b=ends
    for i in range(len(a)):
        face([a[i-1],a[i],b[i],b[i-1]],c,(a[i-1]+b[i])*.5-np.mean(a,0))

def rod(a,b,r,c,n=10):
    axis=np.subtract(b,a)
    w=unit(axis)
    u=unit(np.cross(w,Y if abs(w[1])<.98 else X))
    v=np.cross(w,u)
    loft(np.add(a,b)*.5,[(r*cos(k),r*sin(k)) for k in cycle(n)],np.linalg.norm(axis)*.5,c,np.stack([u,v,w],1))

def save(name):
    total=0
    with (root/(name+'.buff')).open('wb') as fp:
        for slot,faces in sorted(mesh.items()):
            v=[]; idx=[]
            for pts,n,col in faces:
                base=len(v)
                u=np.argmax(abs(n))
                coord=[(2,1),(0,2),(0,1)][u]
                if slot==2:
                    uv=pts[:,coord]
                    uv=(uv-uv.min(0))/np.maximum(np.ptp(uv,axis=0),1.e-6)
                for p in pts:
                    tone=1.
                    if name.startswith('scout') and slot in (0,1):tone=np.clip(.61+p[1]*.29,.67,1.08)
                    st=uv[len(v)-base] if slot==2 else (p[coord[0]]*.69,p[coord[1]]*.69)
                    v.append([*p,*n,*np.clip(col*tone/255.,0.,1.),st[0],-st[1]])
                for i in range(1,len(pts)-1):idx.extend([base,base+i,base+i+1])
            data=np.asarray(v,dtype='<f4')
            assert np.isfinite(data).all()
            fp.write(struct.pack('<3I',slot,len(data),len(idx)))
            fp.write(data.tobytes())
            fp.write(np.array(idx,dtype='<u4').tobytes())
            total+=len(idx)//3
    print(name,total,'triangles')
    mesh.clear()

def tyre(p=(0,0,0),r=I,scale=1):
    def pt(x,y,z):return np.asarray(p)+r@np.array([x,y,z])*scale
    def cyl(x,length,rad,c,n=36):rod(pt(x,0,0),pt(x+length,0,0),rad*scale,c,n)
    cyl(-.17,.34,.484,rubber)
    cyl(-.185,.37,.447,rubber)
    cyl(.184,.014,.41,black)
    cyl(.195,.009,.385,rubber)
    cyl(.202,.012,.325,bright)
    cyl(.213,.012,.299,iron)
    cyl(.224,.011,.27,steel)
    cyl(.232,.041,.121,iron,10)
    cyl(.27,.015,.079,bright,10)
    for a in cycle(10):
        y,z=sin(a),cos(a)
        rod(pt(.234,.209*y,.209*z),pt(.239,.209*y,.209*z),.051*scale,black,8)
        rod(pt(.235,.142*y,.142*z),pt(.257,.142*y,.142*z),.021*scale,bright,6)
        rod(pt(.22,.283*y,.283*z),pt(.24,.283*y,.283*z),.013*scale,bright,6)
    for a in cycle(32):
        for s in [-1,1]:
            b=a+.038*s
            prism(pt(.097*s,sin(b)*.48,cos(b)*.48),np.array([.211,.066,.054])*scale,lug,r@rx(-b)@rz(.26*s))
            if s==1:
                prism(pt(.182,sin(b)*.455,cos(b)*.455),np.array([.049,.054,.086])*scale,rubber,r@rx(-b)@ry(-.42))

def turret():
    # Shielded pivot, vented jacket, offset feed box and sight.
    paint=mat('82846a')
    prism((0,-.08,.04),(.235,.27,.68),black,I,.03)
    prism((0,-.04,.11),(.25,.171,.434),steel,I,.025)
    prism((0,.062,.01),(.157,.051,.54),iron)
    for i in range(11):prism((0,.092,.21-.039*i),(.16,.017,.019),bright)
    for i in [-1,1]:
        prism((i*.276,-.095,-.30),(.35,.462,.079),paint,ry(-.19*i),.057)
        prism((i*.276,-.095,-.252),(.305,.41,.022),iron,ry(-.19*i),.044)
        for x in [.18,.37]:
            for y in [-.23,.04]:rod((x*i,y,-.28),(x*i,y,-.212),.019,bright,6)
        rod((i*.09,-.06,.36),(i*.206,-.06,.41),.023,steel)
        rod((i*.206,-.15,.41),(i*.206,.04,.41),.032,black)
    prism((-.282,-.128,.034),(.267,.283,.366),paint,I,.03)
    prism((-.282,.026,.034),(.286,.032,.391),black)
    for i in range(10):
        x=-.124-i*.025
        rod((x,.069,.069),(x,.069,-.081),.013,brass,7)
    rod((0,0,-.27),(0,0,-1.31),.041,black,16)
    for i in range(9):rod((0,0,-.33-i*.056),(0,0,-.372-i*.056),.073,steel,12)
    rod((0,0,-1.28),(0,0,-1.42),.061,iron,12)
    rod((0,0,-1.421),(0,0,-1.424),.04,black)
    rod((0,.159,.16),(0,.159,.343),.068,black,16)
    rod((0,.159,.341),(0,.159,.35),.047,glass,16)
    save('mount')

def scout(n):
    paint=mat('96996e' if n==1 else '728c93')
    edge=mat('666f58' if n==1 else '546578')
    stripe=mat('f8bc50' if n==1 else 'e3753f')
    box=prism
    # Ladder frame, transfer case and deep skid plate.
    box((0,.62,0),(1.53,.35,4.04),iron,I,.08)
    box((0,.912,0),(1.71,.401,3.98),edge,I,.057)
    box((0,1.16,-.09),(2.04,.182,3.94),paint,I,.044)
    box((0,1.24,-1.463),(1.919,.193,1.23),paint,rx(-.069),.08)
    box((0,1.366,-1.426),(1.21,.087,.82),edge,rx(-.069),.025)
    for i in range(6):box((0,1.408+i*.004,-1.56+i*.067),(.98,.03,.042),black)
    for z in [-1.36,1.36]:
        rod((-1,.483,z),(1,.483,z),.092,black)
        rod((-.16,.45,z),(.16,.45,z),.172,iron)
    # Raked armoured windshield, backlight and weather seals.
    cab=[(-.755,.88),(.748,.88),(.748,1.76),(.614,1.95),(-.455,1.95),(-.949,1.248)]
    loft((0,0,0),cab,.915,edge,ry(-pi/2))
    box((0,1.61,-.715),(1.832,.744,.08),black,rx(.61),.064)
    box((0,1.612,-.73),(1.772,.657,.065),glass,rx(.61),.062)
    box((0,1.61,-.779),(.066,.752,.058),paint,rx(.61))
    box((0,1.95,.078),(2.015,.131,1.51),paint,I,.049)
    box((0,1.601,.758),(1.762,.443,.054),black,I,.058)
    box((0,1.601,.783),(1.685,.37,.02),glass,I,.052)
    for x in [-.55,0,.55]:box((x,1.604,.812),(.041,.421,.046),edge)
    for h in [1.496,1.605,1.714]:rod((-.89,h,.839),(.89,h,.839),.016,iron,8)
    box((0,1.91,.796),(.625,.083,.063),black)
    box((0,1.91,.832),(.539,.042,.017),tail)
    for x in np.arange(-.77,.84,.19):
        box((x,1.981,-.693),(.158,.091,.112),iron)
        box((x,1.981,-.756),(.119,.048,.02),lamp)
    # Radiator louvers, double bullbar, tow points.
    box((0,.989,-2.034),(2.09,.543,.147),paint,I,.075)
    box((0,.996,-2.111),(1.18,.496,.054),black,I,.067)
    for i in range(6):box((0,.83+i*.066,-2.146),(1.11,.032,.026),steel,rx(.19))
    for j in [-1,1]:
        box((0,.627,j*2.13),(2.27,.263,.196),iron,I,.061)
        box((0,.749,j*2.15),(1.905,.035,.214),steel)
        for x in [-.656,.656]:
            box((x,.607,j*2.25),(.139,.174,.124),black)
            for dx in [-.053,.053]:rod((x+dx,.62,j*2.3),(x+dx,.456,j*2.33),.022,red)
            rod((x-.066,.456,j*2.33),(x+.066,.456,j*2.33),.024,red)
    for y in [.875,1.229]:rod((-.675,y,-2.235),(.675,y,-2.235),.032,iron)
    box((0,.646,-2.254),(.75,.165,.129),black,I,.047)
    for i in range(13):rod((i*.027-.162,.645,-2.292),(i*.027-.136,.645,-2.292),.071,steel if i%2 else bright)
    # Bed and cab side plates.
    box((0,1.282,1.433),(1.84,.08,1.139),black)
    for x in np.arange(-.83,.86,.119):box((x,1.344,1.433),(.057,.045,1.13),steel)
    for s in [-1,1]:
        box((s*.818,1.005,-2.118),(.414,.345,.065),iron,I,.042)
        for x in [.727,.898]:
            rod((s*x,1.043,-2.139),(s*x,1.043,-2.181),.087,black,16)
            rod((s*x,1.043,-2.18),(s*x,1.043,-2.19),.069,lamp,16)
        box((s*.814,.896,-2.163),(.269,.042,.034),amber)
        rod((s*.606,.59,-2.249),(s*.606,1.268,-2.249),.044,iron)
        rod((s*.161,1.366,-.958),(s*.769,1.47,-.885),.015,black)
        box((s*.934,1.512,.001),(.072,.666,1.32),paint)
        box((s*.975,1.581,.027),(1.133,.496,.035),black,ry(pi/2),.042)
        loft((s*.995,0,0),[(-.48,1.408),(.516,1.408),(.516,1.782),(-.36,1.782),(-.48,1.621)],.012,glass,ry(-pi/2))
        box((s*1.01,1.59,.249),(.029,.448,.044),iron)
        box((s*.952,.946,0),(.171,.779,1.406),iron)
        box((s*1.048,.939,0),(1.317,.718,.076),paint,ry(pi/2),.091)
        box((s*1.092,.924,-.04),(1.12,.448,.031),edge,ry(pi/2),.058)
        box((s*1.117,1.219,.362),(.058,.054,.253),black)
        for y in [.664,1.199]:
            for z in [-.527,.527]:rod((s*1.082,y,z),(s*1.118,y,z),.026,bright,6)
        for j in range(2):box((s*1.119,.921,-.09+j*.167),(.022,.353,.083),stripe,rx(.389))
        rod((s*.934,1.313,-.61),(s*1.245,1.48,-.596),.037,black)
        box((s*1.24,1.581,-.535),(.224,.29,.132),iron,I,.049)
        box((s*1.24,1.581,-.462),(.185,.24,.025),glass,I,.04)
        box((s*1.085,.453,0),(.28,.082,1.572),iron)
        for i in range(12):box((s*1.103,.503,-.694+i*.127),(.219,.018,.033),bright)
        for z in [-1.36,1.36]:
            box((s*1.022,1.139,z),(.543,.188,1.125),edge,I,.039)
            box((s*1.289,1.117,z),(.043,.102,1.145),iron)
            for h in [-1,1]:
                box((s*1.041,.928,z+h*.596),(.499,.138,.388),paint,rx(.929*h))
            box((s*1.044,.481,z+.569),(.415,.574,.049),rubber)
        box((s*.937,1.322,1.445),(.221,.297,1.207),paint,I,.04)
        box((s*.942,1.49,1.445),(.227,.061,1.222),iron)
        rod((s*.896,1.952,.593),(s*.896,1.451,1.461),.053,black,12)
        rod((s*.91,1.471,1.153),(s*.91,1.471,2.012),.031,steel)
        for z in [1.15,1.59,1.98]:rod((s*.911,1.423,z),(s*.911,1.559,z),.032,bright)
    # Full-size spare on carrier, right-hand fuel can & canvas stowage.
    box((0,1.069,2.031),(2.134,.726,.137),paint,I,.066)
    box((0,1.083,2.106),(1.413,.53,.019),edge,I,.052)
    box((0,1.399,2.104),(1.522,.053,.05),iron)
    tyre((-.384,1.272,2.212),ry(-pi/2),.877)
    box((.385,1.203,2.201),(.414,.572,.187),mat('955038'),I,.043)
    box((.385,1.202,2.296),(.37,.517,.024),mat('c16c48'),I,.039)
    for s in [-1,1]:
        box((.385,1.202,2.313),(.038,.529,.035),mat('945138'),rz(.571*s))
        box((.385+s*.14,1.211,2.329),(.038,.674,.051),iron)
        box((.385+s*.14,1.216,2.36),(.048,.095,.019),bright)
        # Recessed three-part lamps, cage and reflectors.
        x=s*.899
        box((x,1.086,2.118),(.309,.521,.085),black,I,.047)
        for y,c in [(.941,white),(1.086,tail),(1.231,amber)]:
            box((x,y,2.171),(.24,.101,.029),c,I,.023)
            for i in [-1,1]:box((x,y+i*.063,2.187),(.284,.017,.023),steel)
        for i in [-1,1]:box((x+.132*i,y-.142,2.182),(.021,.476,.031),iron)
        for i in range(4):
            box((s*(.122+.131*i),.625,2.236),(.071,.162,.011),stripe,rz(.411*s))
        box((s*.892,.624,2.239),(.186,.064,.019),tail)
    box((.385,1.548,2.204),(.276,.05,.104),iron)
    for x in [.265,.505]:box((x,1.493,2.204),(.043,.111,.093),iron)
    for i in range(2):
        x=.355+i*.31
        box((x,1.532,1.483),(.3,.393,.797),mat('988562'),I,.073)
        for z in [1.238,1.728]:box((x,1.528,z),(.315,.431,.071),mat('4e4a38'),I,.09)
    rod((-.889,1.488,1.13),(-.889,1.91,1.14),.039,iron)
    rod((-.889,1.91,1.14),(-.959,2.814,1.341),.011,black)
    rod((-.959,2.814,1.341),(-.962,2.874,1.354),.016,amber)
    # Small stencilled unit number 01 / 02 on the rear bumper.
    box((0,.625,2.253),(.288,.198,.032),black,I,.021)
    for digit,segs in enumerate(['abcdef','bc' if n==1 else 'abged']):
        for seg in segs:
            x,y,w,h=dict(a=(0,1,1,.25),b=(.5,.5,.25,.85),c=(.5,-.5,.25,.85),
                         d=(0,-1,1,.25),e=(-.5,-.5,.25,.85),f=(-.5,.5,.25,.85),g=(0,0,1,.25))[seg]
            box((.115*(digit-.5)+x*.067,.625+y*.067,2.274),(w*.067,h*.067,.008),white)
    # Bearing and support sit below the first-person gunner's origin.
    for y,h,r,c in [(2.,.088,.593,black),(2.088,.077,.547,edge),(2.165,.055,.45,steel),
                    (2.22,.121,.152,iron),(2.341,.144,.101,steel)]:
        rod((0,y,0),(0,y+h,0),r,c,32)
    for a in cycle(18):rod((.5*sin(a),2.162,.5*cos(a)),(.5*sin(a),2.181,.5*cos(a)),.021,bright,6)
    save('scout'+str(n))

if __name__=='__main__':
    texture()
    tyre()
    save('wheel')
    turret()
    scout(1)
    scout(2)

