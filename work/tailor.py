from pathlib import Path
import sys,struct,math
sys.path.insert(0,'work/sculpt')
import numpy as np
import scipy.ndimage as ndi
from scipy.interpolate import CubicSpline
from scipy.spatial.transform import Rotation
from skimage.measure import marching_cubes
import fast_simplification as fs
import trimesh
from numpy import sin,cos,exp,sqrt,abs,pi,clip
from collections import defaultdict
rng=np.random.default_rng(300)
out=Path('work/atelier')
out.mkdir(exist_ok=True)
parts=defaultdict(list)
def rgb(c):
 if not isinstance(c,str):return np.array(c)
 return np.array(list(bytes.fromhex(c)))/255.
def unit(a):
 return a/np.maximum(np.linalg.norm(a,axis=-1,keepdims=True),1e-12)
def mesh(v,f,col,mat='skin',normal=None):
 v=np.array(v).reshape(-1,3)
 f=np.asarray(f).reshape(-1,3)
 if normal is None:
  tr=trimesh.Trimesh(v,f,process=False)
  if np.sum(np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]])*(v[f[:,0]]-np.mean(v,axis=0)))<0:tr.invert()
  normal=tr.vertex_normals
  f=tr.faces
 if callable(col):col=col(*v.T)
 c=np.broadcast_to(rgb(col),v.shape).copy()
 parts[mat].append((v,f,np.array(normal).reshape(-1,3),c))
def done(name):
 with (out/(name+'.buff')).open('wb') as o:
  n=0
  for mat,pieces in parts.items():
   vs,fs_,ns,cs=zip(*pieces)
   v=np.vstack(vs)
   nrm=unit(np.vstack(ns))
   f=np.vstack([a+b for a,b in zip(fs_,np.cumsum([0]+[len(q) for q in vs]))])
   n+=len(f)
   c=clip(np.vstack(cs),0,1)
   o.write(struct.pack('<3I',types.index(mat),len(v),len(f)*3))
   o.write(np.array(v*[.01,.01,-.01],'<f4').tobytes())
   o.write(np.array(nrm*[1,1,-1],'<f4').tobytes())
   o.write(np.array(np.c_[c,np.ones(len(v))]*255,'u1').tobytes())
   o.write(np.array(f,'<i4').tobytes())
  print(name,n,flush=True)
 parts.clear()
types=['skin','cloth','leather','steel','eye','bone','hair','glass','black','trim','light']
def surface(v,col,mat,closed=True,rev=False):
 r,m,_=v.shape
 a=np.arange((r-1)*m).reshape(-1,m)
 b=np.roll(a,-1,axis=1)
 if not closed:a=a[:,:-1];b=b[:,:-1]
 a=a.ravel();b=b.ravel()
 f=np.vstack((np.c_[a,b,a+m],np.c_[b,b+m,a+m]))
 if rev:f=f[:,::-1]
 mesh(v,f,col,mat)
def signed(x,n):return np.sign(x)*abs(x)**n
def ell(pos,rad,col,mat='skin',rot=(0,0,0),n=20,p=1):
 a,t=np.meshgrid(np.arange(n)*2*pi/n,np.linspace(-pi*.49999,pi*.49999,n//2+1))
 v=np.stack([sin(a)*cos(t),sin(t),cos(a)*cos(t)],-1)
 v=signed(v,p)*rad
 if any(rot):v=v@Rotation.from_euler('xyz',rot,degrees=True).as_matrix().T
 surface(v+pos,col,mat)
def tube(points,r,col,mat='leather',n=10,steps=0,stretch=(1,1)):
 pts=np.array(points,float)
 radius=np.broadcast_to(r,(len(pts),)).astype(float)
 if steps:
  u=np.linspace(0,1,len(pts));t=np.linspace(0,1,steps)
  pts=CubicSpline(u,pts)(t);radius=np.interp(t,u,radius)
 direction=unit(np.gradient(pts,axis=0))
 a=np.eye(3)[np.argmin(abs(direction[0]))]
 e=[]
 for d in direction:
  a=unit(a-d*np.dot(a,d))
  e.append(a)
 e=np.array(e)
 h=np.cross(direction,e)
 theta=np.arange(n)[:,None]*2*pi/n
 v=pts[:,None,:]+radius[:,None,None]*(stretch[0]*cos(theta)*e[:,None,:]+stretch[1]*sin(theta)*h[:,None,:])
 surface(v,col,mat)
def paint(base,other,w):
 return rgb(base)+(rgb(other)-rgb(base))*clip(w,0,1)[:,None]
def profile(rows,col,mat='cloth',n=40,sub=3,p=1,rot=(0,0,0),pos=(0,0,0),fold=0):
 # y, rx, rz, x, z
 u=np.arange(len(rows))
 y,rx,rz,x,z=CubicSpline(u,np.asarray(rows))(np.linspace(0,len(u)-1,(len(u)-1)*sub+1)).T
 a,y=np.meshgrid(np.arange(n)*2*pi/n,y)
 k=1+fold*(.37*sin(y*1.29+2*sin(3*a))+.6*sin(y*.71+3*sin(2*a))+.43*cos(8*a+y*.24)+.13*sin(y*2.9+3*cos(5*a)))
 v=np.stack([x[:,None]+signed(sin(a),p)*rx[:,None]*k,y,z[:,None]+signed(cos(a),p)*rz[:,None]*k],-1)
 if any(rot):v=v@Rotation.from_euler('xyz',rot,degrees=True).as_matrix().T
 surface(v+pos,col,mat)
def sculpt(pig):
 step=.48
 orig=np.array([-66.,-41.,-41.])
 x,y,z=[u.astype(np.float32) for u in np.ogrid[-66:66:step,-41:45:step,-41:58:step]]
 X=abs(x)
 piggy=pig
 def el(a,b,c,i,j,k,theta=0,p=2,axis=None):
  u=(X if axis is None else axis)-a;v=y-b;w=z-c
  if theta:
   alpha=np.deg2rad(theta).astype(np.float32)
   u,v=u*cos(alpha)+v*sin(alpha),v*cos(alpha)-u*sin(alpha)
  if p==2:return (sqrt((u/i)**2+(v/j)**2+(w/k)**2)-1)*min(i,j,k)
  return ((abs(u/i)**p+abs(v/j)**p+abs(w/k)**p)**(1/p)-1)*min(i,j,k)
 def union(a,b,k):
  return np.minimum(a,b)-np.maximum(k-abs(a-b),0)**2*(.25/k)
 def cut(a,b,k):
  return -union(-a,b,k)
 d=el(0,2,0,36 if pig else 35,35,32.5,p=2.28)
 def add(s,k):
  nonlocal d
  d=union(d,s,k)
 def sub(s,k):
  nonlocal d
  d=cut(d,s,k)
 if pig:
  add(el(0,-12,7,38,21,29),7)
  add(el(21,-9,21,14.9,13,12.5),8)
  add(el(0,-22,18,22,10,15),5)
  add(el(0,-9,31,17,11,11),5)
  add(el(0,-7,39,15.3,10.3,7.1,p=2.6),3)
  sub(el(6.2,-6.6,45.5,2.9,4.55,5.5,10),1.05)
  add(el(15,13,24.6,14,5.1,6,-12),4)
 else:
  add(el(0,-15,7,34,19.6,31,p=2.65),6)
  add(el(0,-24,23,24,11.25,18,p=2.5),6)
  add(el(21,-6,19,13.7,10.2,12,20),5)
  add(el(0,-11,31,19,9,9.7),5)
  add(el(0,4,30.9,6.6,16,7.1),3)
  add(el(0,-3,37,10.7,7.4,8.25),4.2)
  add(el(8,-4,35,5.2,4.1,6.1),2.5)
  sub(el(6.65,-6.25,41.36,2.86,2.1,4.5,23),.76)
  add(el(14.6,10,28,17,6.7,9.4,16),4.8)
  add(el(3.45,12,30.5,3.85,8.9,5,12),2.)
 # Flexible ears with rolled helix and recessed concha.
 if pig:
  u=(X-30)/24
  add(el(42,16,0,14.9,10.9,6.9,14),3.1)
  add(el(49,11,2.8,8.7,11,5.25,24),3.9)
  sub(el(44.4,13.3,6.6,8.9,10.23,6.45,-18),1.9)
  add(el(50.7,16.8,4.3,6.6,8.76,3.5,18),3.4)
 else:
  u=clip((X-30)/29,0,1)
  g=lambda val:np.maximum(.09,val)
  ear=(sqrt(((y-(3+u*16))/(g(13.2*(1-u**1.42))))**2+((z+2+u*4)/(g(6*(1-u**1.2))))**2)-1)*g(5*(1-u**1.3))
  add(np.maximum(ear,np.maximum(28-X,X-58.5)),2.)
  sub(el(41,10,2.6,14.25,5.28,6.14,25),1.75)
 # eye sockets
 sub(el(14.9,4.4,30.1,10.6 if pig else 9.2,10.24 if pig else 6.3,8.6,0 if pig else 13),1.52)
 # mouth, chin and laugh lines
 mouth_y=(-20.3+1.44*(X/14)**2+x*.038 if pig else -15.9-.98*(X/14)**2-x*.048)
 mouth_z=(33.2-.018*X*X if pig else 39.3-.012*X*X)
 extent=16 if pig else 21
 w=clip(1-(X/extent)**4,0,1)
 lip= np.maximum(X-extent,sqrt(((y-mouth_y+1.3)/1.38)**2+((z-mouth_z)/1.71)**2)-1.8*w)
 add(lip,1.5)
 line=np.maximum(X-extent,sqrt(((y-mouth_y)/.86)**2+((z-mouth_z-.35)/4.25)**2)-w*1.01)
 sub(line,1.)
 if not pig:
  sub(el(20,-16.2,35.55,1.3,4.75,3.4,34),1.23)
  sub(el(.05,-29,41.7,1.46,4.2,1.75),1.1)
  sub(el(18.7,17.5,33.16,.72,6.5,5,-21,axis=x),.8)
 # Subtle creasing and forehead muscle tension
 d+=np.exp(-((X-18)*.13)**2-((y+3.1)*.46)**2)*(.22+.23*sin(y*3.8+.22*(X-16)**2))*clip((z-16)/9,0,1)
 d+=np.exp(-((y-17)*.24)**2)*(sin(y*2.7+.7*cos(x*.44)+x*x*.022)*.165)*clip((z-18)/10,0,1)
 d=ndi.gaussian_filter(d,.66)
 verts,faces,norm,val=marching_cubes(d,0,allow_degenerate=False)
 verts=verts*step+orig
 verts,faces=fs.simplify(verts,faces,target_count=98000)
 # concavity shading from the signed distance field
 tr=trimesh.Trimesh(verts,faces,process=False)
 if np.sum(np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]])*(v[f[:,0]]-np.mean(v,axis=0)))<0:tr.invert()
 normals=tr.vertex_normals
 ao=np.zeros(len(verts))
 for offset in [1.1,2.7,6.3,12]:
  val=ndi.map_coordinates(d,((verts+normals*offset-orig)/step).T,order=1,mode='nearest')
  ao+=clip(1-val/offset,0,1)*.167
 x,y,z=verts.T;X=abs(x)
 def spot(xx,yy,zz,sx,sy,sz):
  return exp(-((X-xx)/sx)**2-((y-yy)/sy)**2-((z-zz)/sz)**2)
 c=paint('e49a86' if pig else '829552','fdb8a6' if pig else 'afaf69',spot(0,5,36,30,31,18))
 c=paint(c,'de7568' if pig else '977241',spot(24,-9,33,10,8,9)*.79)
 c=paint(c,'b3554b' if pig else '6b603b',clip((X-34)/9,0,1)*.89*clip((z+3)/6,0,1))
 c=paint(c,'e37976' if pig else 'af8456',spot(0,-6,44,16,10,11))
 c=paint(c,'4f2223' if pig else '36291d',spot(6,-6.1,40 if pig else 37,3.65,5.6 if pig else 2.56,4.77)*1.63)
 c=paint(c,'7f4140' if pig else '383c1d',spot(15,5.4,26,11.3,10.4 if pig else 7,8)*.81)
 if not pig:
  c=paint(c,'453e2e',clip((-y-16)/12,0,1)*.75)
  c=paint(c,'c8ab80',spot(18,17.5,33,2.5,7,6)*.71*(x>0))
 my=(-20.3+1.44*(X/14)**2+x*.038 if pig else -15.9-.98*(X/14)**2-x*.048)
 mz=(33.2-.018*X*X if pig else 39.3-.012*X*X)
 c=paint(c,'8c453e' if pig else '785339',exp(-((y-my)/2.)**2-((z-mz)/5.6)**2)*clip((extent-X)/2,0,1))
 c=paint(c,'301a1b',exp(-((y-my)/1.09)**4-((z-mz)/6.1)**4)*clip((extent-X)/2,0,1)*1.64)
 c*=((1-ao)*(.8+.20*clip((y+35)/19,0,1))*(1-.25*clip((y-13)/5,0,1)))[:,None]
 c+=rng.normal(0,.011,(len(c),1))
 mesh(verts,tr.faces,c,'skin',normals)
 return verts,normals

def base(pig):
 cache=out/('pig.npz' if pig else 'orc.npz')
 if not cache.exists():
  sculpt(pig)
  np.savez(cache,*parts['skin'][-1])
 else:
  with np.load(cache) as data:parts['skin'].append(tuple(data[k] for k in data.files))
 return parts['skin'][-1][0],parts['skin'][-1][2]

black='262623'
coal='191b1b'
steel='555b5c'
edge='939691'
seam='af9971'
olive='5e644d'
def stud(pos,r=.65):
 ell(pos,(r,r,r*.61),edge,'steel',n=10)
def inset(pos,rad,col,mat='leather',rot=(0,0,0),n=16):
 ell(pos,rad,col,mat,rot,n,.23)
def arc(cx,cy,cz,rx,rz,r,c,mat='steel',n=60,start=-pi,end=pi):
 a=np.linspace(start,end,n)
 tube(np.stack([cx+rx*sin(a),0*a+cy,cz+rz*cos(a)],1),r,c,mat,n=8)
def eyes(pig):
 for s in [-1,1]:
  cx=14.7*s;cy=4.2;cz=27.9
  rx,ry,rz=(10.4,10.,9.) if pig else (9.4,6.2,8.1)
  tilt=0 if pig else s*14
  rot=Rotation.from_euler('z',tilt,degrees=True).as_matrix().T
  def sclera(x,y,z):
   return paint('684d40' if pig else '5b462d','fff1d7',clip((z-cz)/rz,0,1)**1.6)
  ell((cx,cy,cz),(rx,ry,rz),sclera,'eye',rot=(0,0,tilt),n=56)
  def linepoint(u,v):
   uv=np.array([u*rx,v*ry,np.sqrt(clip(1-u*u-v*v,0,1))*rz])
   return uv.T@rot+[cx,cy,cz]
  # Pig eyes dart to the side, orc looks down one cheek.
  a,r=np.meshgrid(np.linspace(0,2*pi,80,endpoint=False),np.linspace(.001,1,19))
  du=(-.06*s-.174) if pig else -.084*s+.16
  dv=.013 if pig else -.046
  u=du+(.52 if pig else .441)*r*cos(a)
  v=dv+(.56 if pig else .679)*r*sin(a)
  iris=linepoint(u.ravel(),v.ravel()).reshape(u.shape+(3,))
  iris[:,:,2]+=.164+.165*(1-r*r)
  col=paint('37231d','ad642f' if pig else 'd88c28',(1-abs(r.ravel()-.71)*3.4)*(.73+.2*sin(29*a.ravel())+.2*sin(45*a.ravel()+r.ravel()*4)))
  col[r.ravel()<.62]=rgb('100d0b')
  col[r.ravel()>.94]=rgb('231919')
  surface(iris,col,'eye')
  for dx,dy,size in [(-.132,.192,.913),(.04,.29,.37)]:
   q=linepoint(du+dx,dv+dy)+[0,0,.318]
   ell(q,(size,size,.385),'fff4dc','light',n=12)
  for top in [True,False]:
   t=np.linspace(.02,pi-.02,31)
   pts=linepoint(.934*cos(t),(.779 if top else -.824)*sin(t))
   pts[:,2]+=.28
   skin='cf816c' if pig else '767742'
   tube(pts, (.28+(.97 if pig else 1.32)*sin(t)),skin,'skin')
   pts[:,1]+=(-.71 if top else .62)*sin(t)
   pts[:,2]+=.54
   tube(pts,(.06+.34*sin(t)) if top else (.02+.13*sin(t)),'432c22','hair',n=6)
  if pig:points=[[s*5,15,33],[s*10,17.2,32.7],[s*17,16.5,30.7],[s*25,12.5,26.6]]
  else:points=[[s*3,10.2,36.7],[s*9,11.3,36.8],[s*18,14.6,36.1],[s*27,15.7,30.65]]
  tube(points,[.35,1.7 if pig else 2.3,1.66 if pig else 2.68,.18],'4d3127' if pig else '33271e','hair',steps=22,n=12)
  curve=CubicSpline(np.arange(4),points)
  for i in range(39):
   u=rng.uniform(0,2.61)
   h=sin(u*pi/3)
   a=curve(u)+[0,rng.uniform(-1.5,1)*h,1.74*h]
   b=curve(u+.36)+[0,rng.uniform(.6,2)*h,1.95*h]
   tube([a,b],[.183,.012],rng.choice(['473932','31221d','64483a']),'hair',n=4)
  if not pig:
   tube([(s*13.6,-20,36),(s*14.2,-17,39.6),(s*14.95,-13,41.58),(s*15.3,-8,42.72),(s*15.8,-4.5,42.1)],[3.22,3.11,2.64,1.57,.09],lambda x,y,z:paint('9c754d','f6eace',(y+18)*.12),'bone',n=26,steps=18)
def helmet():
 def metal(x,y,z):
  return paint('2e332a','656956',clip((y-17)/11,0,1)*.71+.24*sin(x*.55+y*.74+z*.63))
 profile([(15,39,36,0,.6),(15.25,41,39,0,.6),(16.1,41,39,0,.6),(17,39.5,37,0,.6),(21,38.5,35.5,0,0),(30,36,33,0,0),(38,30,28.2,0,0),(44,19.2,18.7,0,0),(46.6,9,8,0,0),(47.2,.1,.1,0,0)],metal,'steel',n=96,sub=4,p=.94)
 arc(0,15.65,.6,41.1,39,.77,'48493e',n=88)
 arc(0,15.1,.6,40.7,38.9,.41,'a1a393',n=88)
 profile([(19,39.45,36.96,0,0),(19.5,39.48,37,0,0),(23.8,38.66,36,0,0),(24.3,38.42,35.67,0,0)],'423925','cloth',n=86,p=.93)
 for j in range(12):
  a=j*pi/6
  ell((38.4*sin(a),25.6,35.24*cos(a)),(1.31,1.31,1.31),'707064','steel',n=12)
 for s in [-1,1]:
  tube([(s*33.5,18,15),(s*33.4,-1,13),(s*31.8,-16,14),(s*23,-27,14),(s*9,-35,10),(0,-36,9)],2.06,'483b27','leather',steps=26,stretch=(1.2,.72))
  inset((s*34,1,15.6),(2.54,4.6,1.25),steel,'steel',(0,0,s*4))
  stud((s*34,1,17))
 for i in range(68):
  a=rng.uniform(-1.5,1.5)
  p=np.array([41.4*sin(a),rng.uniform(15.41,16.2),.6+39.49*cos(a)])
  tube([p,p+[cos(a)*rng.uniform(.44,2.38),.19,-sin(a)]],[.164,.043],edge,'steel',n=4)
 # Cloth loops, two cartridge-shaped pens and a worn yellow marking
 for a in [-.89,.86]:
  inset((39*sin(a),21.7,37*cos(a)),(2.2,3.98,.85),'665f4c','cloth',(0,a*57.3,0))
 for j in range(3):
  tube([(-10+j*2.13,26,35.45),(-8.7+j*2.13,30.6,33.31)],.54,'e0bc65','trim')
def goggles():
 profile([(18,31.22,29.6,0,0),(19,32.1,29.3,0,0),(23,31.83,28.7,0,0),(26,30,27.3,0,0)],'292a29','cloth',n=68,p=.8)
 for s in [-1,1]:
  rot=(0,s*13,-4*s)
  inset((s*13,26.3,27),(15.7,10.4,8.4),'231e1e','black',rot,32)
  inset((s*13.6,27.3,32.55),(14.6,9.8,7.),'414749','steel',rot,32)
  inset((s*14.1,27.44,37.2),(12.1,7.62,3.24),'14191b','black',rot,28)
  inset((s*14.6,27.8,38.64),(10.98,6.5,2.57),'203444','glass',rot,32)
  for k in [-1,1]:
   stud((s*25.21,27.2+6.62*k,36.3),.75)
   inset((s*26,26+2.27*k,38),(.53,1.08,.46),'0c1316','black')
  tube([(s*27,23,27),(s*29.7,19.6,16),(s*30.6,18.6,6)],2.7,'494448','cloth',steps=12)
  tube([(s*19,35,30),(s*19,38.51,30)],2.04,'897355','steel')
  tube([(s*19,38.51,30),(s*23.26,50.05,28.1)],[1.1,.77],coal,'black')
  ell((s*23.26,50,28.1),(2.3,1.44,2.24),black,'black',n=16,p=.53)
 inset((0,28,38),(3.12,4.74,2.53),steel,'steel')
 for j in [-1,0,1]:inset((0,28+j*1.59,40.63),(2.34,.36,.19),coal,'black')
 ell((19,35,37.47),(.64,.64,.59),'65fae3','light')
def head(pig):
 v,n=base(pig)
 if not pig:
  a=clip((abs(v[:,0])-34.)/24,0,1)
  v[:,1]+=a*a*9-2*a
  v[:,2]-=a*a*7
  col=parts['skin'][-1][3]
  col[:]*=np.array([1.13,1.16,1.05])
 else:
  a=clip((abs(v[:,0])-32.)/21,0,1)
  v[:,1]+=a*a*5-4*a
  v[:,2]+=a*a*3
 eyes(pig)
 if pig:
  start={k:len(vs) for k,vs in parts.items()}
  goggles()
  for k,vs in parts.items():
   for verts,_,_,_ in vs[start.get(k,0):]:
    verts[:,1]+=4.25
    verts[:,2]-=2.22
 else:helmet()
 # Tapered bristles emerging from the surface and broken specular highlights
 rate=140 if pig else 805
 ids=np.where((v[:,1]<(-12 if pig else -17)) & (v[:,2]>0)&(abs(v[:,0])>9))[0]
 for i in rng.choice(ids,rate,replace=False):
  a=v[i]
  d=n[i]
  color=rng.choice(['995f5a','a7645c'] if pig else ['3a3c23','484329','635736'])
  tube([a-d*.21,a+d*rng.uniform(.21,.75)+[.21*np.sign(a[0]),-.58,0]],[rng.uniform(.049,.119),.009],color,'hair',n=3)
 for i in rng.choice(np.where((v[:,1]<14)&(v[:,2]>19))[0],82,replace=False):
  r=rng.uniform(.095,.43)
  ell(v[i],(r,r*1.24,r),'cd8378' if pig else '858e58','glass',n=6)
 done(('pig' if pig else 'orc')+'_head')


def team(pig):
 global jacket,strap,leather,pad,canvas,buckle,patch,tag,fac
 jacket='586268' if pig else '697150'
 strap='454c50' if pig else '736046'
 leather='3e3834' if pig else '4d4133'
 pad='2e373b' if pig else '3c4034'
 canvas='47555d' if pig else '535c41'
 buckle='868686' if pig else '938364'
 patch='a63831' if pig else 'deae50'
 tag='pig' if pig else 'orc'
 fac=1 if pig else 1.07
def stitch(a,b,col,r=.153,num=9):
 for j in range(num):
  u=np.array(a)+np.subtract(b,a)*j/num
  tube([u,u+np.subtract(b,a)*.56/num],r,col,'trim',n=4)
def pouch(x,y,z,w,h,d,flip=1):
 inset((x,y,z),(w,h,d),canvas,'cloth',n=20)
 inset((x,y+h*.43,z+d*.34*flip),(w*1.05,h*.58,d*.94),strap,'cloth',n=20)
 inset((x,y,z+flip*(d*1.26)),(w*.245,h*.62,.56),leather,'leather')
 inset((x,y-h*.06,z+flip*d*1.42),(w*.32,1.55,.51),black,'black')
 stud((x,y-.5,z+flip*(d*1.42+.57)),.68)
 for i in [-1,1]:
  stitch((x+w*.85*i,y+.32,z+flip*(d*1.28)),(x+w*.85*i,y+h*.89,z+flip*(d*1.28)),seam,.12,6)
def jacketcolor(x,y,z):
 a=cos(x*.43+sin(y*.6)*.52)+.56*cos(z*.34+x*.52+y*.68)+.5*sin(y*.39-x*.24)
 c=paint(jacket,canvas,clip(a*1.73,0,1))
 c=paint(c,pad,clip((-a-.67)*1.5,0,1)*.65)
 c=paint(c,'998976',clip((a-1.38)*1.7,0,1)*.48)
 return c
def trunk(pig):
 team(pig)
 ell((0,63,-3.5),(16.5,13,16.5),strap,'cloth',n=42)
 for yy in (58,62,65):
  arc(0,yy,-1,16.7,15.45,1.84,jacket,'cloth')
 profile([(-9,1,1,0,0),(-7,23,16,0,0),(0,30,21,0,0),(8,31,23,0,0),(17,30,21.4,0,0),(26,31,22,0,0),(41,33,22,0,0),(51,36,21,0,0),(57,29,19,0,-1),(59,20,15,0,0),(61,15,14,0,0),(63,1,1,0,0)],jacketcolor,n=58,p=.79,fold=.049)
 for j in range(3):
  profile([(51+j*3,21,19,0,0),(54+j*3,23.5,20,0,0),(57+j*3,22,19,0,0),(60+j*3,19,16,0,0)],strap,n=44,p=.87,fold=.03)
 inset((0,32,14),(30,22,12),pad,'cloth',n=26)
 inset((0,33,23),(24,18,5),canvas,'cloth',n=26)
 for j in range(5):
  for k in range(6):
   inset(((k-2.5)*7,20+5.15*j,28.63),(3.41,1.54,.67),strap,'cloth',n=10)
 # Identity tab, rank stitching, chest harness and utility belt.
 inset((0,47.7,28.1),(11.24,3.7,.77),pad,'leather')
 for j in [-1,0,1]:inset((j*3,47.7,28.93),(.78,2.11,.19),patch,'trim',(0,0,-19))
 profile([(-.21,31,24,0,0),(.31,32,25,0,0),(6,32.3,25,0,0),(7.11,31,24,0,0)],leather,'leather',n=60,p=.75)
 inset((0,3.4,25.9),(6.1,3.71,1.24),buckle,'steel')
 inset((0,3.4,27.18),(4.31,2.32,.48),pad,'leather')
 for s in [-1,1]:
  # Buckled shoulder loops with raised piping
  pts=np.array([(s*19,19,24.5),(s*21.9,37,25.8),(s*22,51,20),(s*22,57,13),(s*22,59,-4),(s*18,56,-17),(s*18,38,-22)])
  tube(pts,4.42,strap,'cloth',n=14,steps=32,stretch=(1.13,.63))
  for k in [-1,1]:
   tube(pts+[k*3.22,0,.96],.32,leather,'leather',steps=24,n=6)
   stitch((s*22+k*3.32,34,28.12),(s*22+k*3.32,48,24.34),seam,.136)
  inset((s*21.6,41,26),(5.38,4.64,1.69),black,'black',(-10,0,0))
  inset((s*21.6,41,27.74),(3.81,3.29,.72),buckle,'steel')
  inset((s*21.6,41,28.25),(2.91,2.43,.41),strap,'cloth')
  for j in range(3):
   inset((s*21.6,39.2+j*1.8,28.97),(3.04,.22,.34),pad,'trim')
  for j in range(2):
   x=s*(7.71+j*12.38)
   pouch(x,17.2,29.9-j*2,5.94,10.12-j*.9,4.68)
  pouch(s*29,11,13,5.61,8.2,4.38)
 for i in [-1,1]:
  inset((i*14,46,29.21),(4.42,3.4,.6),'312f29','cloth')
  stitch((i*10.1,48.8,30),(i*17.9,48.8,30),seam,.11,7)
  for j in range(3):
   inset((i*(11.9+j*2.21),45.73,30.15),(.66,1.31,.3),buckle,'trim',n=8)
  tube([(i*19,54,17.2),(i*17.7,49,26.7),(i*15.6,40,29.68),(i*13.2,34,30.7)],.56,black,'black',steps=10)
 # Back kit with rolled groundsheet and radio.
 inset((0,32,-22),(26,25,11.55),canvas,'cloth',n=32)
 inset((0,40,-30.66),(23,12,6.44),jacket,'cloth')
 for s in [-1,1]:
  pouch(s*12,16,-32,10,8.9,4.67,-1)
  inset((s*13,39,-37),(2.62,16,.84),strap,'leather')
  inset((s*13,38,-37.9),(3.5,3.93,.87),steel,'steel')
  inset((s*13,38,-38.77),(2.38,2.76,.57),leather)
 inset((0,45,-37.28),(7,3.2,.45),pad,'leather')
 for j in range(3):inset((-2.71+j*2.69,45,-37.76),(.72,2,.28),patch,'trim',(0,0,-18))
 tube([(-26,56,-25),(26,56,-25)],6.25,jacket,'cloth',n=32)
 for i in [-1,1]:
  tube([(i*14,56,-25),(i*18,56,-25)],6.46,strap,'leather',n=22)
  ell((i*26,56,-25),(.47,6.21,6.21),jacket,'cloth',n=22)
 if pig:
  inset((27,41,-17),(5.8,10.3,5.19),black,'black')
  tube([(27,49,-17),(29,76,-22)],[.9,.43],black,'black')
  for j in range(6):inset((32.7,39+j,-17),(.46,.25,3.4),buckle,'steel',n=8)
 else:
  for i in range(3):
   inset((-19+i*4,25.6,-36),(1.74,4.22,2.8),strap,'cloth')
 done(tag+'_body')
def leg(pig):
 team(pig)
 profile([(-57,7,8,0,-1),(-52,10,11,0,-1),(-49,11,12,0,0),(-47,12,11,0,1),(-45,11,11,0,1),(-40,12.5,12.2,0,0),(-34,12,13,0,1),(-28,13,12,0,0),(-24,14,13,0,-2),(-19,14,14,0,0),(-9,14.9,15.7,0,0),(1,14,14,0,0),(6,11,10,0,0),(8,.1,.1,0,0)],jacketcolor,n=44,sub=3,p=.82,fold=.058)
 for h in [-43,-31]:
  profile([(h-1.5,13,13.4,0,0),(h,13.19,13.91,0,0),(h+1.42,13,13.4,0,0)],strap,'leather',n=32,p=.84)
 inset((0,-37,11),(10,10.26,3.27),pad,'leather',n=24)
 inset((0,-37,13.41),(8.16,8.2,2.7),leather,'black',(0,0,0),24)
 for i in [-1,1]:
  for j in [-1,1]:stud((i*6.35,-37+j*6.11,15.67),.48)
 for j in range(4):
  tube([(-5.5,-40+j*2,16.26),(0,-40+j*2,16.67),(5.5,-40+j*2,16.26)],.4,pad,'black',n=6)
 # Boots have separate lugs, welt stitching, toe reinforcement, crossed laces and eyelets.
 profile([(-71,10,18,0,6),(-68,12,20,0,6),(-65,12.1,20,0,6),(-61,11.96,18.7,0,6),(-57,11.3,12.5,0,1),(-53,11.44,11.2,0,0),(-49,11.92,11.83,0,0),(-47,11.9,11.83,0,0)],'38332d','leather',n=44,p=.72,fold=.022)
 inset((0,-68.94,6.5),(12.6,2.45,20.45),coal,'black',n=28)
 ell((0,-64.13,19),(11.42,4.71,8.1),leather,'leather',n=24,p=.67)
 for j in range(7):
  inset((0,-71.58,-10+j*5.4),(12.05,1.26,1.85),black,'black',n=10)
 for s in [-1,1]:
  for j in range(5):
   y=-61+j*2.44;z=16.82-min(4,j*1.59)
   stud((s*5,y,z),.85)
   tube([(s*5,y,z+.74),(-s*5,y+2.26,z-.27)],.33,'948268','cloth',n=6)
  stitch((s*11.97,-66.43,7.1),(s*11.57,-66.43,20.24),'766558')
 done(tag+'_leg')
def arms(pig):
 team(pig)
 for s in [-1,1]:
  profile([(14,.5,.5,s*39,9),(16,9,8,s*39,8),(20,11.35,11.7,s*39,6),(24,12,12,s*39,5),(28,12.48,13,s*38,4),(35,13.32,13.4,s*37.9,1),(42,14,14.6,s*36.8,-1),(48,15.1,15.05,s*34,0),(52,13.1,12.4,s*33,0),(56,8,8,s*32,0),(57,.2,.2,s*31,0)],jacketcolor,n=42,p=.86,fold=.051)
  inset((s*44.31,40,8.8),(3,8.12,6.15),pad,'cloth',(0,-s*43,s*7),24)
  for j in range(2):
   tube([(s*43,44.2-j*3.7,14.42),(s*47,42-j*3.7,11.57),(s*50,44.2-j*3.7,7.9)],.73,patch,'trim')
  end=np.array((25,22,39) if s==1 else (-20,21,59))
  start=np.array((40*s,20,5))
  d=unit(end-start)
  U=unit(np.cross(d,[0,1,0]));W=np.cross(d,U)
  tt=np.linspace(0,1,42)[:,None,None]
  a=np.arange(30)[None,:,None]*2*pi/30
  v=start+(end-start)*tt+(U*sin(a)+W*cos(a))*(10.9+1.67*sin(tt*4.6)-tt*2.24+sin(tt*35+sin(a*3)*2)*.72)
  surface(v,jacketcolor,'cloth')
  tube([end-7*d,end-3*d,end],[9.5,9.9,9.1],strap,'leather',n=26)
  tube([end-4.65*d,end-2.91*d],10.,pad,'leather',n=26)
  tube([end-1*d,end+3*d],8.12,black,'leather',n=26)
  ell(end+d*3.86,(7.76,6.58,6.51),leather,'leather',n=26,p=.7)
  for j in range(4):
   if s==1:
    x,y,z=(22.51,18.5+j*3.55,49.36)
    tube([(x+6,y,z-5.21),(x+1,y,z),(x-2,y,z+.2),(x-7.31,y,z-4.1)],[2.,1.75,1.71,1.33],pad,'leather',steps=8,n=10)
   else:
    x,y,z=(-24.34+3.51*j,24,70.61-j*1.66)
    tube([(x,y-5.88,z-6),(x+.2,y+1,z+.18),(x+1.7,y+5.4,z+.3),(x+2.9,y+7,z-2)],[2.,1.94,1.89,1.57],pad,'leather',steps=10,n=10)
    ell((x+.67,y+1,z+1.24),(1.42,1.56,.83),leather,'black',n=10)
  tube([end+d*3+[-s*3,1,0],end+d*4+[-s*7,4,0],end+d*5+[-s*7,8,1]],2.87,leather,'leather',n=12,steps=8)
  for j in range(4):
   if s==1:
    ell((22.8,18.5+j*3.55,49.92),(2.67,1.28,1.31),'554839','leather',n=12,p=.6)
   else:
    ell((-24.34+3.51*j,22.8,71.01-j*1.66),(1.55,2.66,1.52),'4a433b','leather',n=12,p=.6)
  inset((s*34.12,20,27.5 if s==1 else 30),(4.11,4.16,3.2),strap,'cloth',(0,s*16,0))
 done(tag+'_sleeves')
def firstperson(pig):
 team(pig)
 start=np.array((-37,-49,13))
 end=np.array((-11,-11,41))
 d=unit(end-start)
 U=unit(np.cross(d,[0,1,0]));W=np.cross(d,U)
 tt=np.linspace(0,1,55)[:,None,None]
 a=np.arange(48)[None,:,None]*2*pi/48
 v=start+(end-start)*tt+(U*sin(a)+W*cos(a))*(13.5+sin(tt*4.6)-tt*4.82+sin(tt*39+sin(a*3)*2)*.76+.35*cos(a*8))
 surface(v,jacketcolor,'cloth')
 for j in range(3):
  tube([end-(8-j*2)*d,end-(6-j*2)*d],9.51-.33*j,strap if j==1 else pad,'cloth',n=32)
 tube([end-3*d,end+1.7*d],8.65,leather,'leather',n=28)
 inset((-17.3,-11.8,39.41),(3.8,2.7,3.5),buckle,'steel',(0,24,-33))
 ell((-6.45,-7.17,44.41),(7.69,6.94,9.35),leather,'leather',rot=(0,12,-21),n=32,p=.72)
 for j in range(4):
  z=39.04+j*3.81
  tube([(-9,-7,z),(-8.4,-2,z+1.36),(-7.7,3,z+1.97),(-5.65,5.21,z+2.33),(-3,5.53,z+2.47)],[2.37,2.04,1.91,1.67,.9],pad,'leather',steps=12,n=12)
  ell((-9.8,-.56,z+1.22),(1.68,2.6,1.48),strap,'black',rot=(12,0,-8),n=16,p=.6)
  stitch((-10.04,-4.37,z+1.11),(-9.54,3.6,z+2.6),seam,.121,6)
 tube([(-7.,-10.,39.),(-1.,-7.,40.),(6.,-4.,41.),(7.,3.,39.)],[3.71,3.66,3.25,1.06],leather,'leather',n=16,steps=16)
 ell((6,-11,-3),(7,8.5,9),pad,'leather',n=26,p=.7)
 for j in range(4):
  tube([(8,-16+3.42*j,-1),(7,-16+3.42*j,5),(3,-16+3.42*j,7),(-2,-16+3.42*j,6)],1.85,strap,'leather',n=12,steps=9)
 done(tag+'_hands')
if __name__=='__main__':
 for pig in (False,True):
  head(pig)
  trunk(pig)
  leg(pig)
  arms(pig)
  firstperson(pig)


