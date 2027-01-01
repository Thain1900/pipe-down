import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt, resample_poly
from pathlib import Path
base=Path("work/game/sfx")
def fx(name,layers):
    out=np.zeros(17100)
    for file,at,speed,gain,cut in layers:
        sr,x=wavfile.read(base/(file+".wav"))
        x=resample_poly(x.astype(float),100,speed)
        x=sosfilt(butter(2,cut,btype="high",fs=sr,output="sos"),x)
        x=x[:min(len(x),len(out)-at)]
        x*=np.minimum(1.,np.arange(len(x))[::-1]/310.)
        out[at:at+len(x)]+=gain*x/np.max(abs(x))
    wavfile.write(base/(name+".wav"),24000,(out*26800/np.max(abs(out))).astype("<i2"))
fx("mag_out",[("latch",0,137,1.,370),("crawl0",1760,152,.28,650),("latch",4650,85,.5,240)])
fx("mag_in",[("door",0,232,1.,330),("latch",1240,124,.68,880),("latch",6230,164,.78,560),("door",8590,197,.74,670)])
