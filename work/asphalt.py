"""Build the two road surfaces from periodic numerical height fields."""
from pathlib import Path
import numpy as np
from scipy import ndimage as ndi
from PIL import Image

N = 1024
out = Path(__file__).parent / "game" / "road"
out.mkdir(exist_ok=True)
rng = np.random.default_rng(47109)
y, x = np.mgrid[:N, :N].astype(np.float32)

def noise(radius=0, stretch=1):
    a = rng.standard_normal(x.shape, dtype=np.float32)
    if radius:
        a = ndi.gaussian_filter(a, (radius * stretch, radius), mode="wrap")
    return (a - a.mean()) / a.std()

def unit(a):
    return np.clip(a, 0, 1)

def fractures():
    # Displace the boundary between neighbouring stones at several scales.
    u, v = (a + noise(20)*6 + noise(4)*1.7 + noise(1)*.67 for a in (x,y))
    sites = rng.uniform(0,N,(26,2))
    nearest = np.full_like(x, 1e8)
    second = nearest.copy()
    for i,j in sites:
        r = ((u-i+N/2)%N-N/2)**2 + ((v-j+N/2)%N-N/2)**2
        second = np.minimum(second, np.maximum(r, nearest))
        nearest = np.minimum(r, nearest)
    d = np.sqrt(second)-np.sqrt(nearest)
    return np.exp(-d*.51)*unit(.38+.68*noise(28)+.17*noise(4))

def write(name, channel, data, quality):
    path = out / f"{name}_{channel}.jpg"
    Image.fromarray(np.clip(data, 0, 255).astype('uint8')).save(path, quality=quality, subsampling=0)
    print(path.name, path.stat().st_size)

def material(name, base, tint, luminance, height, roughness):
    rgb = np.array(base) + luminance[:,:,None] + tint[:,:,None]*[6.,1.,-5.]
    # Derivatives wrap across the tile. Positive green points up in OpenGL.
    dx = (np.roll(height,1,1)-np.roll(height,-1,1))*.5
    dy = (np.roll(height,-1,0)-np.roll(height,1,0))*.5
    normals = np.stack([dx,dy,np.ones_like(dx)],2)
    normals /= np.linalg.norm(normals, axis=2, keepdims=True)
    write(name, "Diffuse", rgb, 94)
    write(name, "nor_gl", (normals+1)*127.5, 94)
    write(name, "Rough", unit(roughness)*255., 86)

# Tar, pressed aggregate and intermittent fine fatigue cracks.
grain = noise()
chips = noise(.72)
marble = noise(7)+.6*noise(28)
flecks = unit((chips+.2*grain-1.13)*1.6)
pits = unit((-chips+noise()*.22-1.)*1.4)
split = fractures()
apron = ndi.gaussian_filter(split, 3., mode="wrap")
material("asphalt", [91,93,94], .41*noise(11),
         8*grain+39*flecks-26*pits+5.5*marble-46*split-26*apron,
         .105*grain+.164*chips+.17*flecks-.09*pits-1.54*split-.85*apron,
         .57+.046*marble+.038*grain+.067*chips-.12*flecks+.21*split)

# Damp, silty soil with dragged runnels, scattered gravel and embedded stones.
wash = .65*noise(20,1.8)+.42*noise(6,3.7)+.32*noise(1.6,6.)
clay = noise(3.4)+.55*noise(1)
stones = unit((noise(3.5)+.12*noise(.79)-1.63)*2.6)
gravel = unit((noise(1.17)-1.29+.2*clay)*1.95)
grain = noise()
lip = np.maximum(0,ndi.gaussian_filter(stones,1.3,mode="wrap")-stones)
material("dirt", [133,103,78], .77*noise(14)-1.9*stones-.96*gravel,
         13*wash+6*clay+37*stones+21*gravel+7*grain-58*lip,
         .12*grain+.54*wash+.35*clay+.45*gravel+1.53*stones-.38*lip,
         .68+.088*wash+.037*clay-.116*stones-.06*gravel+.04*grain)
