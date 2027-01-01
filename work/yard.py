"""Dripton outdoor collection. Run from the project root, then bake with yard_bake.gd."""
from pathlib import Path
from math import sin,cos,pi,tau
import numpy as np, struct,sys
from PIL import Image,ImageFont,ImageDraw
from functools import lru_cache
root=Path(__file__).parent/'yard_bake'
root.mkdir(exist_ok=True)
X,Y,Z=np.eye(3)
I=np.eye(3)
def rx(a):return np.array([X,[0,cos(a),-sin(a)],[0,sin(a),cos(a)]])
def ry(a):return np.array([[cos(a),0,sin(a)],Y,[-sin(a),0,cos(a)]])
def rz(a):return np.array([[cos(a),-sin(a),0],[sin(a),cos(a),0],Z])
def unit(v):return v/np.maximum(1e-9,np.linalg.norm(v,axis=-1,keepdims=True))
def frame(axis):
    w=unit(axis)
    u=unit(np.cross(w,Y if abs(w[1])<.93 else Z))
    return np.stack([u,np.cross(w,u),w],axis=1)
def m(rgb,k=0):return (np.array(list(bytes.fromhex(rgb)))/255.,k)
def shade(col,f):return (np.minimum(col[0]*f,1.),col[1])
steel=m('aab3ac');iron=m('343f42');black=m('171e20');bronze=m('c18a4c')
paint=m('286762');red=m('ae4033');sage=m('61775e');blue=m('457891')
oak=m('bb8750',1);pine=m('cd9f68',1);walnut=m('7d5036',1)
stone=m('b2aa96',2);bark=m('86624a',3);rubber=m('24272a',4)
milk=m('ebe1bb',4);coal=m('303537',4);gold=m('e8ab41',4)
glass=m('436267',5);light=m('ffdda0',6);leaf=m('608447',7)
faces=[];verts=[];nv=0;fine=True
def geo(p,n,t,col,uv=None):
    global nv
    p=p.reshape(-1,3);n=n.reshape(-1,3)
    a=np.empty((len(p),12),'f')
    a[:,:3]=p;a[:,3:6]=n;a[:,6:9]=col[0];a[:,9]=col[1];a[:,10:]=0 if uv is None else uv
    verts.append(a)
    faces.append(t.reshape(-1,3)+nv)
    nv+=len(p)
@lru_cache(None)
def grid(h,w,wrap):
    idx=np.arange(h*w).reshape(h,w)
    a=idx[:-1];b=np.roll(a,-1,axis=1)
    if not wrap:a=a[:,:-1];b=b[:,:-1]
    return np.stack([a,b,a+w,b,b+w,a+w],axis=-1).reshape(-1,3)
def patch(p,n,c,wrap=True):geo(p,n,grid(*p.shape[:2],wrap),c)
def quad(p,col,uv=None):
    p=np.array(p)
    normal=unit(np.cross(p[1]-p[0],p[3]-p[0]))
    geo(p,np.tile(normal,(4,1)),np.array([[0,1,2],[0,2,3]]),col,uv)
def badge(center,w,h,k,rotation=I):
    p=np.array([[1,1,0],[-1,1,0],[-1,-1,0],[1,-1,0]])*[w*.5,h*.5,0]
    uv=(np.array([[.006,.006],[.994,.006],[.994,.994],[.006,.994]])+[k%4,k//4])*.25
    quad((p@rotation.T+center)[::-1],m('ffffff',8),uv[::-1])
def box(p,size,c,b=.006,r=I):
    # Bevel all edges and corners with continuous polished normals.
    half=np.array(size)*.5
    b=min(half.min()*.76,b) if fine else 0
    for i in range(3):
        for s in (-1,1):
            u,v=(i+1)%3,(i+2)%3
            def cuts(k):return [-half[k],-half[k]+b,half[k]-b,half[k]] if b else [-half[k],half[k]]
            a,d=np.meshgrid(cuts(u),cuts(v));q=np.zeros(a.shape+(3,))
            q[:,:,u]=a;q[:,:,v]=d;q[:,:,i]=half[i]*s
            if b:
                core=np.clip(q,b-half,half-b)
                n=unit(q-core);q=core+b*n
            else:
                n=np.zeros_like(q);n[:,:,i]=s
            patch(q@r.T+p,n@r.T,c,False)
def seg(n):return n if fine else max(4,n//4)
def lathe(p,profile,c,n=32,axis=Y):
    # Revolution about the given axis. Profile pairs are axial offset and radius.
    basis=frame(axis)
    t=np.arange(seg(n))*tau/seg(n)
    rad=np.outer(np.cos(t),basis[:,0])+np.outer(np.sin(t),basis[:,1])
    z,rr=np.asarray(profile).T
    d=unit(np.stack([np.diff(z),np.diff(rr)],axis=1))
    a,b=unit(np.vstack([d[0],d[1:]+d[:-1],d[-1]])).T
    patch(p+np.outer(z,basis[:,2])[:,None,:]+rr[:,None,None]*rad,
          a[:,None,None]*rad-np.outer(b,basis[:,2])[:,None,:],c)
def rod(a,b,r,c,n=16,r2=None):
    diff=np.subtract(b,a);h=np.linalg.norm(diff);r2=r if r2 is None else r2
    lathe(a,[(0,0),(0,r),(h,r2),(h,0)],c,n,diff)
def path(points,r,c,n=12,loop=False):
    a=np.array(points)
    tangents=unit(np.roll(a,-1,axis=0)-np.roll(a,1,axis=0) if loop else np.gradient(a,axis=0))
    u=frame(tangents[0])[:,0];frames=[]
    for t in tangents:
        u=unit(u-u.dot(t)*t);frames.append([u,np.cross(t,u)])
    ang=np.arange(seg(n))*tau/seg(n)
    norm=np.stack([np.cos(ang),np.sin(ang)],1)@np.array(frames)
    if loop:a=np.vstack([a,a[0]]);norm=np.concatenate([norm,norm[:1]])
    patch(a[:,None,:]+r*norm,norm,c)
def curve(nodes,r,c,n=12,samples=22):
    t=np.linspace(0,1,seg(samples))[:,None]
    nodes=np.array(nodes)
    while len(nodes)>1:
        nodes=[a+(b-a)*t for a,b in zip(nodes,nodes[1:])]
    path(nodes[0],r,c,n)
def ring(p,axis,R,r,c,n=48,sides=12,lo=0,hi=tau):
    a=np.linspace(lo,hi,seg(n)+1);b=np.arange(seg(sides))*tau/seg(sides)
    u,v,w=frame(axis).T
    d=np.outer(np.cos(a),u)+np.outer(np.sin(a),v)
    norm=d[:,None,:]*np.cos(b)[None,:,None]+np.outer(np.sin(b),w)
    patch(np.array(p)+d[:,None,:]*R+norm*r,norm,c)
def ball(p,size,c,n=18,r=I):
    a=np.linspace(-pi/2,pi/2,max(4,seg(n)//2)+1)
    b=np.arange(seg(n))*tau/seg(n)
    v=np.stack([np.outer(np.cos(a),np.cos(b)),np.outer(np.sin(a),np.ones_like(b)),np.outer(np.cos(a),np.sin(b))],2)
    patch((v*size)@r.T+p,unit(v/size)@r.T,c)
def bolt(p,axis=Z,r=.014):
    if not fine:return
    a=np.array(p)
    rod(a-axis*.002,a+axis*.003,r*1.25,iron,12)
    rod(a+axis*.003,a+axis*r*.65,r,steel,6)
def spoked(p,axis,r,tire,spokes):
    p=np.asarray(p);u,v,w=frame(axis).T
    ring(p,w,r-tire,tire,rubber,80,18)
    ring(p,w,r-2*tire,.011,steel,72,10)
    rod(p-w*.055,p+w*.055,.042,iron,24)
    for side in [-1,1]:
        bolt(p+w*.055*side,side*w,.022)
        if fine:ring(p+w*side*tire*.68,w,r-tire*1.6,.0025,shade(milk,.75),72,6)
    for j in range(spokes if fine else 8):
        t=tau*j/(spokes if fine else 8)
        rod(p+(-1)**j*w*.034,p+(r-2*tire)*(cos(t)*u+sin(t)*v),.0036 if spokes>20 else .011,steel if spokes>20 else oak,6)

def bike():
    for x in [-.55,.55]:spoked([x,.35,0],Z,.35,.029,32)
    a=[-.55,.35,0];b=[-.098,.294,0];c=[-.214,.825,0];d=[.42,.792,0];e=[.362,.94,0]
    for u,v in [(b,c),(c,d),(d,e),(d,b)]:rod(u,v,.022,red,24)
    for s in (-1,1):
        for pt in [b,c]:rod([-.55,.35,.046*s],pt,.012,red)
        curve([d,[.46,.48,s*.069],[.55,.35,s*.057]],.016,red)
        rod([-.55,.35,.055*s],[-.72,.751,.067*s],.007,steel)
        rod([-.84,.751,.067*s],[-.29,.751,.067*s],.009,iron)
        if fine:
            for y in [-1,1]:rod([-.55,.35+y*.038,-.052],[-.098,.294+y*.099,-.052],.006,coal,8)
        rod([-.098,.294,.085*s],[-.098+.118*s,.294-.112*s,.085*s],.009,steel)
        box([-.098+.118*s,.294-.112*s,.15*s],[.068,.029,.122],rubber)
        box([-.098+.118*s,.294-.112*s,.15*s],[.069,.011,.091],gold)
    for x in [-.55,-.098]:
        ring([x,.35 if x<-.2 else .294,-.052],Z,.036 if x<-.2 else .095,.009,steel)
    rod(c,[-.235,.907,0],.016,steel)
    ball([-.245,.921,0],[.12,.035,.096],walnut,28)
    ball([-.165,.919,0],[.13,.024,.045],walnut,18)
    rod(e,[.37,1.071,0],.017,steel)
    for s in [-1,1]:
        curve([[.37,1.052,0],[.39,1.036,s*.276],[.277,1.11,s*.229],[.235,1.119,s*.247]],.014,steel)
        rod([.275,1.104,s*.24],[.156,1.135,s*.258],.023,walnut)
        curve([[.242,1.08,s*.223],[.574,.895,s*.241],[.285,.776,0]],.004,rubber,8)
    rod([.461,.795,0],[.598,.795,0],.054,iron,24)
    ball([.603,.795,0],[.012,.049,.049],light)
    rod([-.131,.32,0],[-.295,.013,.213],.011,iron)
    box([-.565,.777,0],[.425,.034,.299],oak)
    for s in [-1,1]:
        for y in [.818,.917,.995]:
            box([-.565,y,s*.15],[.429,.065,.02],pine)
            box([-.565+s*.212,y,0],[.019,.066,.31],oak)
        for k in [-1,1]:box([-.565+k*.192,.89,s*.131],[.032,.27,.028],walnut)
    for j in range(6):
        ball([-.677+(j%3)*.108,1.002+(j%2)*.03,-.064+(j//3)*.114],[.057,.063,.059],gold if j%2 else red,16)
    badge([-.565,.92,-.162],.23,.068,3)

def barrow():
    spoked([0,.245,-.66],X,.245,.069,12)
    for s in (-1,1):
        rod([s*.105,.245,-.7],[s*.321,.773,.896],.028,oak)
        rod([s*.295,.708,.69],[s*.322,.775,.903],.034,rubber,22)
        path([[s*.206,.394,-.32],[s*.277,.029,.172],[s*.277,.029,.33],[s*.26,.526,.395]],.021,iron)
    rod([-.18,.245,-.66],[.18,.245,-.66],.027,steel)
    rod([-.26,.115,.146],[.26,.115,.146],.018,iron)
    levels=[(.44,.234,.255,0),(.49,.286,.354,-.023),(.784,.415,.532,-.071),(.799,.414,.537,-.071),(.796,.392,.519,-.071),(.55,.274,.337,-.021)]
    def shape(y,w,d,z):
        t=np.arange(seg(64))*tau/seg(64)
        def rnd(v):return np.sign(v)*abs(v)**.41
        return np.stack([w*rnd(np.cos(t)),np.ones_like(t)*y,d*rnd(np.sin(t))+z],1)
    shell=np.array([shape(*q) for q in levels])
    patch(shell,unit(np.cross(np.gradient(shell,axis=0),np.roll(shell,-1,axis=1)-np.roll(shell,1,axis=1))),blue)
    path(shell[3],.014,steel,10,True)
    ball([0,.718,-.068],[.389,.104,.508],m('554534',3),32)
    for j in range(36 if fine else 8):
        angle=j*2.4;d=.26*(j/36.)**.5
        ball([d*cos(angle),.813-d*.14,-.055+1.48*d*sin(angle)],[.06,.049,.074],shade(stone,.42+.12*(j%4)),12,ry(angle))
    for s in [-1,1]:
        for j in range(3):bolt([s*[.348,.36,.349][j],.669,-.335+.27*j],unit(s*X-.4*Y),.014)

def skip():
    for s in [-1,1]:
        for k in [-1,1]:
            x,z=s*.744,k*.423
            ring([x,.11,z],X,.079,.031,rubber,32)
            rod([x-.044,.11,z],[x+.044,.11,z],.058,steel)
            box([x,.19,z],[.133,.143,.065],iron)
            bolt([x+.069*s,.134,z],s*X)
    box([0,.756,0],[1.766,1.09,1.036],paint,.084)
    for y in [.275,1.257,1.337]:box([0,y,0],[1.87,.067,1.123],shade(paint,1.2),.022)
    for s in [-1,1]:
        for j in range(6):box([-.75+j*.3,.764,s*.52],[.041,.925,.075],shade(paint,1.15),.018)
        for x in [-.741,.741]:badge([x,.923,s*.566],.148,.484,1,ry(pi if s==1 else 0))
        rod([s*.87,1.133,0],[s*.973,1.133,0],.086,iron,24)
        rod([s*.962,1.133,0],[s*.973,1.133,0],.093,steel,28)
    for x in [-.464,.464]:
        box([x,1.411,0],[.91,.122,1.14],rubber,.05)
        for j in range(6):box([x-.344+.137*j,1.472,.04],[.065,.074,.931],coal,.027)
        path([[x-.145,1.435,-.53],[x-.121,1.508,-.55],[x+.121,1.508,-.55],[x+.145,1.435,-.53]],.018,steel)
    rod([-.96,1.363,.554],[.96,1.363,.554],.033,iron)
    box([0,.884,-.564],[.742,.381,.018],iron)
    badge([0,.884,-.575],.714,.353,0)
    for x in [-.343,.343]:
        for y in [.727,1.04]:bolt([x,y,-.575],-Z,.012)

def bench():
    for s in [-1,1]:
        x=s*.815
        for k in [-1,1]:
            z=.259*k
            curve([[x,.46,z*.63],[x,.32,z*.39],[x,.144,z],[x,.041,z]],.036,iron,18)
            box([x,.028,z],[.144,.056,.17],iron,.018)
            bolt([x+.047,.056,z],Y)
        rod([x,.418,-.34],[x,.418,.33],.034,iron)
        rod([x,.392,.302],[x,.963,.362],.032,iron)
        ring([x,.216,0],X,.123,.017,paint,46)
        curve([[x,.431,-.259],[x,.823,-.397],[x,.643,.19],[x,.682,.332]],.029,paint,16,36)
        ring([x,.547,-.09],X,.099,.017,iron)
        ring([x,.539,.115],X,.084,.014,iron)
    rod([-.816,.203,0],[.816,.203,0],.019,iron)
    for j in range(6):
        z=-.294+.105*j
        box([0,.454+.035*(z/.33)**2,z],[2.026,.053,.093],shade(oak,1-.055*(j%3)),.013)
        for x in [-.817,.817]:bolt([x,.481+.035*(z/.33)**2,z],Y,.011)
    for j in range(4):
        z=.263+j*.011;y=.55+.122*j
        box([0,y,z],[2.03,.108,.056],shade(oak,.84+.08*(j%3)),.011,rx(.098))
        for x in [-.817,.817]:bolt([x,y,z-.028],-Z)
    box([0,.795,.253],[.389,.09,.016],bronze)
    badge([0,.795,.243],.362,.073,2)

def soda():
    mint=m('4b9d91')
    box([0,.095,0],[.94,.19,.785],iron,.032)
    box([0,1.056,.012],[1.03,1.95,.812],red,.065)
    box([0,1.056,-.351],[1.018,1.891,.106],black,.046)
    box([0,1.062,-.389],[1.003,1.871,.057],red,.039)
    for y in [.406,1.451,1.618,1.919]:box([0,y,-.415],[.932,.022,.021],steel)
    box([.129,1.012,-.417],[.662,1.16,.026],iron)
    badge([.129,1.012,-.432],.636,1.13,4)
    badge([0,1.768,-.424],.877,.247,5)
    for side in [-1,1]:
        badge([side*.517,1.171,.003],.706,1.307,4,ry(-pi*.5*side))
        box([side*.513,.32,.076],[.019,.268,.54],black)
        for j in range(6 if fine else 2):
            box([side*.522,.217+j*.042,.072],[.006,.017,.52],iron)
    box([-.326,1.014,-.423],[.218,1.126,.022],iron)
    box([-.326,1.44,-.439],[.168,.127,.019],black)
    badge([-.326,1.44,-.45],.148,.093,6)
    for j in range(5):
        y=1.279-j*.117
        box([-.326,y,-.437],[.168,.091,.02],steel)
        box([-.326,y,-.451],[.146,.065,.01],[gold,mint,red,milk,blue][j])
        for x in [-.381,-.271]:bolt([x,y,-.455],-Z,.007)
    for x in [-.374,-.281]:
        rod([x,.605,-.422],[x,.605,-.454],.039,steel,24)
        box([x,.605,-.455],[.008,.05,.008],black)
    box([.017,.283,-.423],[.69,.188,.027],black)
    box([.017,.312,-.441],[.652,.095,.012],iron)
    box([.017,.255,-.447],[.571,.013,.016],steel)
    if fine:
        for j in range(18):
            x=-.423+j*.049
            box([x,1.535,-.421],[.023,.1,.008],shade(iron,.53))

def woodpile():
    for x in [-.991,.991]:
        for z in [-.344,.344]:
            box([x,.82,z],[.094,1.61,.095],walnut)
            box([x,.113,z],[.119,.225,.118],iron)
            for y in [.062,.168,1.273]:bolt([x,y,z-.057],-Z)
        for j in range(6):box([x,.3+j*.211,.0],[.051,.153,.784],oak)
    for z in [-.29,.29]:box([0,.176,z],[2.097,.129,.139],walnut)
    for j in range(6):
        for i in range(8-j%2):
            x=(i-(7-j%2)*.5)*.226
            y=.347+.203*j
            z=.038*sin(j*11+i*4)
            r=.106+.009*sin(i*3.66+j*18)
            rod([x,y,z-.374],[x,y,z+.375],r,bark,24,r*.972)
            for k in [-1,1]:
                p=np.array([x,y,z+k*.375])
                rod(p,p+Z*k*.006,r*.898,shade(pine,1+.115*cos(i+j*1.3)),22)
                if fine:
                    for q in [.32,.53,.78]:
                        ring(p+Z*k*.006,Z,r*q,.0018,oak,19,5)
                    if (i+j)%3==0:
                        rod(p+Z*k*.008,p+Z*k*.008+np.array([cos(i),sin(i),0])*r*.87,.0027,walnut,6)
    for s in [-1,1]:
        box([s*.55,1.733,0],[1.148,.073,.923],iron,.009,rz(-s*.258))
        for k in range(9):
            rod([0,1.908,-.438+.109*k],[1.091*s,1.619,-.438+.109*k],.016,steel,12)
        box([0,1.551,s*.338],[2.11,.123,.083],oak)
    badge([0,1.54,-.386],.469,.116,7)

def stall():
    for z in [-.491,.491]:
        spoked([-.497,.387,z],Z,.384,.026,14)
        rod([.767,.066,z*.78],[.767,.632,z*.78],.042,walnut)
        rod([.767,.012,z*.78],[.767,.072,z*.78],.074,iron)
        box([0,.63,z*.87],[1.977,.153,.083],oak)
        for x in [-.87,-.57,.02,.62,.89]:bolt([x,.632,z*.963],Z*np.sign(z))
    rod([-.497,.387,-.579],[-.497,.387,.579],.044,iron)
    box([0,.77,0],[1.969,.18,1.007],walnut)
    for s in [-1,1]:
        box([0,.84,.496*s],[1.976,.162,.048],oak)
        box([s*.957,.84,0],[.044,.165,.995],oak)
        rod([s*.921,.43,0],[s*.921,2.434,0],.037,walnut)
        rod([s*.921,1.749,0],[s*.921,2.146,.656*s],.016,bronze)
        rod([s*.921,1.749,0],[s*.921,2.146,-.656*s],.016,bronze)
    for i in range(3):
        x=(i-1)*.581
        box([x,.906,0],[.572,.067,.924],pine)
        for s in [-1,1]:
            box([x+s*.274,.948,0],[.03,.102,.924],oak)
            box([x,.948,s*.453],[.569,.102,.025],pine)
        for j in range(24 if fine else 12):
            px=x+((j%4)-1.5)*.124
            pz=(j//4-2.5)*.133
            if not fine:pz*=1.8;pz+=.35
            py=1.+.018*sin(1.8*j)
            color=shade([red,gold,m('86a544',7)][i],.95+.17*cos(1.38*j))
            ball([px,py,pz],[.065,.071,.066],color,16)
            if fine:rod([px,py+.051,pz],[px+.016,py+.089,pz],.004,walnut,5)
        box([x,.846,-.525],[.343,.15,.011],iron)
        badge([x,.846,-.532],.327,.14,8+i)
    for j in range(12):
        x=-1.067+j*.194
        cloth=milk if j%2==0 else m('af4933',4)
        for s in [-1,1]:
            box([x,2.31,.366*s],[.194,.038,.81],cloth,.006,rx(.427*s))
            box([x,2.09,.717*s],[.192,.157,.028],cloth)
            ball([x,2.016,.717*s],[.096,.068,.014],cloth,18)
    rod([-1.17,2.481,0],[1.17,2.481,0],.025,bronze)
    box([0,1.93,-.694],[1.122,.234,.042],walnut)
    badge([0,1.93,-.717],1.092,.205,11)

def planter():
    box([0,.086,0],[1.251,.172,.61],shade(stone,.64),.031)
    box([0,.321,0],[1.387,.404,.703],stone,.036)
    box([0,.545,0],[1.46,.082,.77],shade(stone,1.15),.015)
    box([0,.586,0],[1.309,.029,.622],shade(bark,.51))
    for z in [-.354,.354]:
        for x in [-.545,-.273,0,.273,.545]:
            box([x,.33,z],[.177,.178,.015],shade(stone,.75),.024,rz(.785))
            box([x,.33,z*1.026],[.133,.133,.018],stone,.013,rz(.785))
    for j in range(46 if fine else 21):
        a=j*2.4
        k=(j/(46 if fine else 21))**.5
        q=np.array([.596*k*sin(a),.916-.164*k+.066*cos(13*a),.278*k*cos(a)])
        base=q*[.86,0,.79]+Y*.59
        rod(base,q,.005,leaf,6)
        for i in range(5 if fine else 2):
            ang=a+i*2.4
            point=(base*.62+q*.38)+[.048*sin(ang),.029,.047*cos(ang)]
            ball(point,[.049,.016,.1],shade(leaf,.68+.43*sin(ang)**2),12,ry(ang)@rx(-.76))
        if j%3!=0:
            petal=[milk,m('cd5c3d',4),gold,m('bd6379',4)][j%4]
            if fine:
                for i in range(7):
                    ang=tau*i/7
                    ball(q+[.035*sin(ang),0,.035*cos(ang)],[.019,.013,.031],petal,10,ry(ang)@rx(-.46))
            ball(q,[.024,.024,.024] if fine else [.065,.047,.063],gold if fine else petal,14)

def kiosk():
    scarlet=m('aa3834')
    box([0,.08,0],[1.129,.16,1.124],iron,.028)
    box([0,.169,0],[1.091,.105,1.094],scarlet,.02)
    for k in range(4):
        turn=ry(k*pi/2)
        def panel(p,d,c,b=.004):box(turn@p,d,c,b,turn)
        if k!=0:panel([0,1.192,-.463],[.939,2.017,.032],glass)
        panel([-.486,1.201,-.487],[.096,2.07,.096],scarlet,.015)
        panel([0,.366,-.505],[.931,.294,.066],scarlet)
        panel([0,.36,-.544],[.791,.181,.019],shade(scarlet,.72))
        panel([0,2.177,-.481],[.996,.263,.089],scarlet)
        badge(turn@[0,2.183,-.532],.809,.162,12,turn)
        for i in range(4):panel([-.419+i*.279,1.282,-.5],[.033,1.601,.053],scarlet)
        for i in range(7):panel([0,.512+.253*i,-.501],[.855,.034,.051],scarlet)
        for j in range(3):
            for y in [.827,1.581]:bolt(turn@[-.423+j*.419,y,-.529],turn@(-Z),.009)
        if k==0:
            path([[-.438,1.08,-.531],[-.438,1.08,-.563],[-.438,1.346,-.563],[-.438,1.346,-.531]],.015,bronze)
            badge([.02,1.373,-.482],.19,.166,13)
    # A bright payphone behind the unglazed front grille.
    box([.0,1.313,.366],[.589,1.014,.157],iron,.034)
    box([.0,1.39,.26],[.521,.737,.097],gold,.031)
    box([-.068,1.555,.207],[.265,.128,.027],black)
    badge([-.068,1.555,.192],.227,.096,6)
    for i in range(3):
        for j in range(4):box([-.158+i*.083,1.4-j*.076,.198],[.065,.055,.034],steel,.009)
    path([[.172,1.58,.114],[.172,1.49,.076],[.172,1.241,.076],[.172,1.17,.114]],.041,rubber)
    for y in [1.17,1.58]:rod([.172,y,.09],[.172,y,.192],.071,black,20)
    curve([[.172,1.17,.088],[.38,.496,.08],[-.29,.591,.137],[-.153,.903,.313]],.014,steel)
    rod([-.24,1.99,-.011],[.24,1.99,-.011],.019,light)
    for y,w,h,c in [(2.32,1.148,.089,scarlet),(2.394,1.042,.084,shade(scarlet,.75)),(2.46,.917,.096,scarlet)]:
        box([0,y,0],[w,h,w],c,.026)
    ball([0,2.47,0],[.45,.129,.446],scarlet,36)

def pump():
    cast=m('335d55')
    box([0,.113,0],[1.602,.226,.92],shade(stone,.72),.052)
    box([.506,.334,0],[.569,.33,.89],stone,.034)
    for s in [-1,1]:
        box([-.285,.319,s*.374],[1.012,.33,.142],stone,.04)
        box([-.285,.482,s*.374],[1.017,.07,.172],shade(stone,1.13),.015)
    box([-.714,.334,0],[.144,.341,.801],stone,.025)
    box([-.281,.401,0],[.752,.033,.638],glass)
    for rad in [.053,.112,.172]:ring([-.137,.421,0],Y,rad,.003,steel,36,5)
    lathe([.501,0,0],[(.482,0),(.482,.209),(.542,.202),(.562,.17),(.586,.15),(.676,.127),(.91,.095),(1.076,.111),(1.092,.151),(1.252,.15),(1.277,.176),(1.323,.144),(1.391,.11),(1.403,0)],cast,48)
    for y,r in [(.557,.169),(.659,.133),(1.101,.148),(1.261,.156),(1.29,.156)]:ring([.501,y,0],Y,r,.013,bronze)
    for a in np.arange(8)*tau/8:
        bolt([.501+.164*cos(a),.536,.164*sin(a)],Y,.018)
        if fine:rod([.501+.118*cos(a),.644,.118*sin(a)],[.501+.106*cos(a),1.092,.106*sin(a)],.009,shade(cast,1.3))
    curve([[.459,1.103,0],[.01,1.084,0],[-.142,1.198,0],[-.142,.903,0]],.05,cast,22,38)
    rod([-.142,.907,0],[-.142,.954,0],.061,bronze,26)
    ball([.5,1.398,0],[.066,.068,.067],bronze,20)
    for z in [-.107,.107]:
        curve([[.51,1.319,z],[.041,1.553,z],[-.137,1.089,z],[-.511,1.33,z]],.021,iron,14)
    rod([-.511,1.33,-.163],[-.511,1.33,.163],.042,oak)
    rod([.496,1.313,-.17],[.496,1.313,.17],.038,bronze)

MODELS=[bike,barrow,skip,bench,soda,woodpile,stall,planter,kiosk,pump]

def occlude(v,ix):
    # Approximate ambient occlusion in model space using sampled depth maps.
    p=v[:,:3].copy();n=v[:,3:6];p-=p.min(0)
    cloud=p[ix].mean(1)
    cloud=np.concatenate([p,cloud])
    count=np.zeros(len(p));total=np.zeros(len(p))
    for j in range(24):
        y=2*(j+.5)/24-1
        view=np.array([cos(j*2.4)*(1-y*y)**.5,y,sin(j*2.4)*(1-y*y)**.5])
        xz=(cloud@frame(view).astype('f'))
        xz-=xz.min(0)
        cell=np.minimum((xz[:,0:2]*38).astype(int),158)
        depth=np.full(160*160,-1000.,'f')
        np.maximum.at(depth,cell[:,1]*160+cell[:,0],xz[:,2])
        cell=cell[:len(p)]
        z=xz[:len(p),2]
        near=depth[cell[:,1]*160+cell[:,0]]-z
        wt=np.maximum(n@view.astype('f'),0)
        count+=wt*(near>.025)*np.exp(-near*2.3)
        total+=wt
    v[:,6:9]*=(1-.49*count/np.maximum(total,1e-3))[:,None]

def build(k,hi):
    global fine,nv
    fine=hi;verts.clear();faces.clear();nv=0
    MODELS[k]()
    v=np.concatenate(verts);f=np.concatenate(faces)
    assert np.isfinite(v).all()
    a,b,c=v[f,:3].transpose(1,0,2)
    norm=np.cross(b-a,c-a)
    flip=(norm*v[f,3:6].mean(1)).sum(1)>0
    f[flip]=f[flip,::-1]
    f=f[np.sum(norm**2,1)>1.e-17]
    if hi:occlude(v,f)
    name=f'yard{k}'+('' if hi else '_far')
    print(name,len(f),'tris',np.round(v[:,:3].min(0),3),np.round(v[:,:3].max(0),3),flush=True)
    with (root/(name+'.bin')).open('wb') as out:
        out.write(struct.pack('<2I',len(v),f.size))
        out.write(v.astype('<f4').tobytes());out.write(f.astype('<u4').tobytes())

if __name__=='__main__':
    for k in (map(int,sys.argv[1:]) if len(sys.argv)>1 else range(10)):
        for hi in [True,False]:build(k,hi)
