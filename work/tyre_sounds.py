from pathlib import Path
import wave,random,math,array
rng=random.Random(149)
root=Path('work/game')
for sound in ["spray","rumble","crunch"]:
 samples=array.array('h')
 fast=0;slow=0;deep=0
 for j in range(44100):
  x=rng.uniform(-1.,1.)
  fast+=.31*(x-fast);slow+=.058*(x-slow);deep+=.013*(x-deep)
  t=j/22050.
  if sound=="spray":value=(fast-.61*slow+.22*x)*(.56+.082*math.sin(21*math.pi*t)+.102*math.cos(31*math.pi*t))
  elif sound=="rumble":value=.79*(2.9*deep+.84*slow+.15*fast)*(.87+.12*math.sin(41*math.pi*t))
  else:value=(5*deep+1.75*fast)*math.exp(-t*11)+.41*math.sin(t*385-t*t*279)*math.exp(-t*8)
  samples.append(int(30000*max(-1,min(1,value))))
 with wave.open(str(root/'sfx'/(sound+'.wav')),'wb') as f:
  f.setparams((1,2,22050,0,'NONE','not compressed'));f.writeframes(samples.tobytes())
