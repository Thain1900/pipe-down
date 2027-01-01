import numpy as np
from scipy.ndimage import zoom, gaussian_filter
from pathlib import Path
rng=np.random.default_rng(31)
w=2048
x,y=np.ogrid[0:w,0:w]
def grain(d):
 return zoom(rng.standard_normal((w//d,w//d),dtype=np.float32),d,order=1,mode='grid-wrap',grid_mode=True)
def blur(a,r):
 return gaussian_filter(a,r,mode='wrap')
def save(name,h,col,rough):
 nx=(np.roll(h,1,axis=0)-np.roll(h,-1,axis=0))/2
 ny=(np.roll(h,1,axis=1)-np.roll(h,-1,axis=1))/2
 tex=np.stack((col,.5+nx*.5,.5+ny*.5,rough),axis=-1)
 (Path("work/atelier")/(name+'.rgba')).write_bytes(np.uint8(np.clip(tex*255,0,255)).tobytes())
a,b,c,d,e,f,g=[grain(i) for i in (1,2,4,8,16,64,128)]
pores=np.maximum(0,blur(a,1.35)*4-1.44)
hairlines=np.exp(-np.abs(b*.32+c*.36+d+e*.73+f)*12)
freck=blur(np.maximum(0,a-3.),1.54)*22
h=(a*.033+b*.102+c*.096+d*.169+e*.19+f*.32-pores*.96-hairlines*.19)
save('dermis',h,.61+.03*b+.045*c+.017*d+.049*e+.045*f+.055*g-.16*freck-.126*pores,.51+.06*c+.13*f+.11*pores)
u=(x+.7*d+e*.55)*np.pi/4
v=(y+.66*d+e*.62)*np.pi/4
weave=(np.cos(u)*np.cos(v)>0)*np.abs(np.sin(v*2))+(np.cos(u)*np.cos(v)<=0)*np.abs(np.sin(u*2))
h=weave*.92+.094*a+.135*b+.09*d+.5*f
save('canvas',h,.47+weave*.17+.042*a+.026*b+.03*d+.064*f+.074*g,.72+.18*weave+.093*b)
wear=np.clip((c*.38+.45*e+f+g-1.36)*1.36,0,1)
scratches=np.clip((np.sin(.8*x+.1*y+.37*d+.61*f)-.92)*17,0,1)*np.maximum(0,d+.32*g-1.)
h=a*.044+b*.078+c*.09+e*.074+wear*.67+scratches*.58
save('patina',h,.54+.045*a+.038*c+.036*d+.066*g+.042*f+.21*wear+.271*scratches,.48+.132*d+.09*g-.34*wear)

