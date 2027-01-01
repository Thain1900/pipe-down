"""Original miniature racing quad, material bakes and seamless motor/wind loops."""
from truck import *
import truck, wave
from scipy.signal import butter,sosfilt
from PIL import ImageFont
root=truck.root=Path(__file__).parent/'quad_bake'
root.mkdir(exist_ok=True)
def sound():
    rate=44100
    t=np.arange(rate*4)/rate
    hum=np.zeros_like(t)
    for i,f in enumerate([187,189.75,193.25,195]):
        phase=tau*f*t+.36*np.sin(tau*t*(2+i*.75))+.72*np.sin(tau*t*1.25+i)
        for k,w in enumerate([.36,.14,1.,.18,.09,.42,.05,.03,.27,.07,.05,.13]):
            hum+=w*np.sin((k+1)*phase+i)*(.96+.04*np.cos(t*tau*4+i))
    def band(lo,hi):
        a=sosfilt(butter(4,[lo,hi],fs=rate,output="sos",btype="band"),rng.normal(size=len(t)))
        a[:400]*=np.linspace(0,1,400)
        a[-400:]*=np.linspace(1,0,400)
        return a/a.std()
    for name,arr in [('rotors',hum+.33*band(780,4600)+.33*band(180,760)),('airflow',band(90,650)+.36*band(660,4600))]:
        with wave.open(str(root.parent/'game'/'sfx'/(name+'.wav')),'wb') as f:
            f.setparams((1,2,rate,0,'NONE',''))
            f.writeframes((np.tanh(arr/arr.std()*.38)*27200).astype('<i2').tobytes())
def maps():
    y,x=np.mgrid[:N,:N]/N
    a,b=(x+y)*14,(x-y)*14
    mask=(np.floor(a)+np.floor(b))%4<2
    h=np.where(mask,np.sin(a*pi)**2,np.sin(b*pi)**2)
    twill=np.where(mask,np.cos(a*tau*8),np.cos(b*tau*8))
    scratches=Image.new('L',(N,N))
    dr=ImageDraw.Draw(scratches)
    for k in range(400):
        x0,y0=rng.uniform(0,N,2)
        dr.line((x0,y0,x0+rng.normal()*20,y0+rng.normal()*11),fill=int(rng.uniform(35,222)))
    sc=np.asarray(scratches)/255.
    grain=noise(N)
    dust=grain*7+noise(43)*4+noise(7)*6+np.maximum(noise(220)-1.8,0)*27
    for i,(height,base) in enumerate([(.84*h+.12*twill,143+60*h+np.where(mask,25,-19)+11*twill),
                        (.02*noise(3,460),204+noise(9,360)*7),
                        (.21*np.cos(110*pi*x)*np.cos(110*pi*y),205+20*np.cos(110*pi*x)*np.cos(110*pi*y))]):
        dv,du=np.gradient(height+grain*.021-sc*.4)
        for prefix,data in [('n',np.stack([128-du*400,128+dv*400,np.full_like(du,253)],2)),('r',116+26*i+dust*2-sc*80),('a',base+dust+sc*95)]:
            if data.ndim==2:data=np.repeat(data[:,:,None],3,axis=2)
            (root/(prefix+str(i)+'.rgb')).write_bytes(np.clip(data,0,255).astype('uint8').tobytes())
    tag=Image.new('RGB',(1024,1024),'#1a2428')
    d=ImageDraw.Draw(tag)
    bold=lambda n:ImageFont.truetype("arialbd.ttf",n)
    d.rectangle((0,0,1024,158),fill='#fb6224')
    d.text((32,6),'MOSS    /    RACING',font=bold(116),fill='#111114')
    d.text((18,172),'MIDGE',font=bold(281),fill='#efefe7')
    d.text((49,492),'FPV    //    SERIES   06',font=bold(85),fill='#f99d48')
    for j in range(10):d.polygon([(48+j*99,675),(105+j*99,675),(66+j*99,813),(10+j*99,813)],fill='#f85e2c')
    d.text((46,857),'PD   06–07    •    FLIGHT',font=bold(78),fill='#e7e0ce')
    (root/'label.rgb').write_bytes(tag.tobytes())
def save_quad(name):
    with (root/(name+'.buff')).open('wb') as f:
        total=0
        for slot,faces in sorted(mesh.items()):
            v=[];indices=[]
            for pts,n,col in faces:
                base=len(v)
                coords=[(2,1),(0,2),(0,1)][np.argmax(abs(n))]
                uv=pts[:,coords]*[.022,.032,.048,.01,.01,.01][slot]
                if slot==3:
                    uv=(uv-uv.min(0))/np.maximum(np.ptp(uv,axis=0),1.e-6)
                    if n[0]>0:uv[:,0]=1-uv[:,0]
                for p,pair in zip(pts,uv):
                    v.append([*p*.001,*n,*np.clip(col/255.,0.,1.),pair[0],1-pair[1]])
                for j in range(1,len(pts)-1):indices.extend([base,base+j,base+j+1])
            f.write(struct.pack('<3I',slot,len(v),len(indices)))
            f.write(np.array(v,'<f4').tobytes())
            f.write(np.array(indices,'<u4').tobytes())
            total+=len(indices)//3
    print(name,total)
    mesh.clear()
carbon=mat('595f67')
edge=mat('727b82',1)
blk=mat('1b2026',1)
silver=mat('e2e3da',1)
orange=mat('ff6928',1)
copper=mat('ff883f',1)
gold=mat('ffbc49',1)
sock=mat('20232a',2)
green=mat('274b48',1)
glass=mat('1a4265',4)
cool=mat('65fff3',5)
def cable(points,r,c,n=9):
    for a,b in zip(points,points[1:]):rod(a,b,r,c,n)
def bolt(p,r):
    rod(p,p+Y*.9,r,silver,14)
    rod(p+Y*.91,p+Y*1.02,r*.62,blk,6)
def chassis():
    for y,w,l in [(-5,43,102),(1,39,98),(23,36,103)]:
        prism((0,y,0),(w,l,3),carbon,rx(pi/2),9)
    for i in [-1,1]:
        for j in [-1,1]:
            p=np.array([76*i,0,73*j])
            arm=unit(p)
            prism(p*.56,(16,5.9,103),carbon,ry(np.arctan2(p[0],p[2])),1.1)
            rod(p-Y*3,p+Y*3,16,carbon,24)
            for n in [-1,0,1]:
                offset=np.array([-j,0,i])*2.1*n
                cable([p*.2+Y*10+offset,p*.35+Y*4+offset,p*.9+Y*4+offset],1.22,blk)
            for k in [.42,.71]:
                prism(p*k+Y,(17.2,10,5.5),sock,ry(np.arctan2(p[0],p[2])),2)
            for z in [19,39]:
                loc=np.array([i*13,0,z*j])
                rod(loc+Y*2,loc+Y*22,2.36,orange,18)
                for y in (4,18):rod(loc+Y*y,loc+Y*(y+2),2.68,blk,14)
                bolt(loc+Y*24.55,2.42)
            for y1,y2,r,c in [(-9,-3,11,sock),(3,5,13,edge),(5,7,13,blk),(7,13,10,copper),(13,21,13.4,blk),(17,18,13.55,orange),(21,22,13,edge),(22,24,5,silver),(24,30,2.8,blk),(30,33,4,silver)]:
                rod(p+Y*y1,p+Y*y2,r,c,6 if y1==30 else 36)
            for a in cycle(12):
                u=np.array([sin(a),0,cos(a)])
                rod(p+u*10.53+Y*7,p+u*10.53+Y*13,1.62,copper,8)
                prism(p+u*11.94+Y*10,(1.9,6.5,1.8),blk,ry(a))
                prism(p+u*9+Y*22,(2.4,.4,5),blk,ry(a+.12))
    for y in (7,14,19):
        prism((0,y,2),(33,1.5,30),green)
        for x in [-1,1]:
            for j in range(8):
                prism((x*16,y+.91,-10+3*j),(3,.45,1.6),gold)
                prism((x*12,y+1.6,-10+3*j),(3,1.8,1.9),blk)
            prism((x*5,y+1.88,2),(8,2.2,13),blk)
    prism((0,12,-37),(24,19,25),blk,I,4)
    for s in [-1,1]:
        prism((s*15,12,-36),(4,24,29),carbon,I,1)
        rod([s*16,12,-37],[s*19,12,-37],3.6,silver,8)
        for j in range(3):
            prism((s*13,10+j*4,-50),(3,1.6,3),cool)
    for z0,z1,r,c in [(-49,-54,10,edge),(-54,-63,10.6,blk),(-62,-64,10.81,orange),(-64,-66,10.2,blk),(-66,-66.5,8,glass),(-66.5,-67,5.5,mat('09161b',4))]:
        rod([0,12,z0],[0,12,z1],r,c,42)
    for ring in range(8):
        rad=5.4*(1-ring/8)
        z=-67.-1.19*(1-(rad/5.4)**2)
        rod([0,12,z+.29],[0,12,z-.04],rad,mat('1a3347' if ring<2 else '0d1c24',4),44)
    rod([2.1,14.3,-67.7],[2.1,14.3,-68.1],.91,mat('9cd8f9',4),20)
    rod([3.6,13.2,-67.6],[3.6,13.2,-67.81],.34,silver,12)
    for a in cycle(34):
        rod([10.45*sin(a),12+10.45*cos(a),-54],[10.45*sin(a),12+10.45*cos(a),-61],.55,edge,7)
    for j in range(4):
        prism((0,29.5+7*j,6),(36,7.12,76),mat('464d58',1),I,2)
    for z in [-15,27]:
        prism((0,40,z),(39,34,10),sock,I,4)
        prism((0,57.6,z),(19,2.1,11),orange,I,.7)
        prism((0,58.7,z),(13,1,6.3),blk)
    for side in [-1,1]:
        prism((18.13*side,40,6),(.26,26,30),mat('ffffff',3))
        cable([(6*side,47,44),(10*side,46,52),(16*side,35,58),(15*side,24,60),(8*side,16,48)],1.96,orange if side==1 else blk)
        cable([(0,9,42),(11*side,1,58),(39*side,5,83)],.85,blk)
    rod([0,17,43],[0,62,88],2.4,blk,16)
    rod([0,58,84],[0,69,95],7.4,sock,28)
    rod([0,66,92],[0,68,94],7.55,orange,28)
    save_quad('midge')
def rotor(s):
    rod([0,-2,0],[0,2,0],6,blk,24)
    for a in cycle(3):
        rows=[]
        for u in np.linspace(.04,1.,19):
            w=1+7*np.sin(u*2.68)**.72
            row=[]
            for k in cycle(10):
                row.append(ry(a)@np.array([s*(w*cos(k)-u*u*10),sin(k)*.74+w*cos(k)*(.45-u*.38),u*63]))
            rows.append(np.array(row))
        for i,(lo,hi) in enumerate(zip(rows,rows[1:])):
            for k in range(10):
                face([lo[k-1],lo[k],hi[k],hi[k-1]],orange if i in [15,16] else mat('494c51',1),lo[k]+lo[k-1]-2*lo.mean(0))
        face(rows[-1],orange,ry(a)@Z)
    save_quad('rotor'+str(s))
if __name__=='__main__':
    sound(); maps();chassis();rotor(1);rotor(-1)
