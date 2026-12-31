"""Bake the coastal cloud dome. Run from zero/ with python pipeline/marine_clouds.py.

R is optical coverage, G is premultiplied scattered sunlight, B carries a
high layer of wind-stretched ice clouds. The GPU can relight this from each
site's palette with one filtered lookup on a battery-powered machine.
"""
from pathlib import Path
import argparse
import numpy as np
from scipy import ndimage

DEFAULT = Path(__file__).resolve().parents[1] / 'game/world/marine_clouds.png'

def fade(x):
    v = np.clip(x, 0, 1)
    return v*v*(3-2*v)

def sample(field, *coord, order=1):
    return ndimage.map_coordinates(field, coord, order=order, mode='grid-wrap')

def bake(side, grid, layers):
    rng = np.random.default_rng(43964)
    w = np.arange(grid, dtype=np.float32) / grid
    z, x = np.meshgrid(w, w, indexing='ij')
    def field(width, depth, x=x, z=z):
        src = rng.standard_normal((depth,width), np.float32)
        return sample(src,z*depth,x*width,order=3)
    # Kilometres. Two scales of horizontal wind shear organise the decks.
    span = 10.
    dz = .49/layers
    qx = x + field(5, 6)*.021 + field(15, 18)*.0031
    qz = z + field(6, 5)*.019 + field(13, 21)*.0035
    sky = field(6,6)*.60 + field(11,15)*.32 + field(21,27)*.145
    bank = sample(sky, qz*grid,qx*grid)
    bank = (bank-bank.mean())/bank.std()
    top = fade((bank+.9)*.51)
    rain = field(15,17)
    scales = [(11,12,2,.21),(21,23,3,.194),(39,47,5,.16),
              (83,97,9,.097),(186,193,15,.057),(315,345,31,.029)]
    eddies = []
    for nx,nz,ny,ampl in scales:
        noise = rng.standard_normal((ny,nz,nx),np.float32)
        eddies.append((qx*nx,qz*nz,noise,ampl))
    sun = np.zeros_like(x)
    medium = np.empty((layers,2,grid,grid),np.float32)
    # Integrate direct light toward a low sun. Two extinction terms approximate
    # multiple scattering inside the denser heads and in their penumbra.
    for i in reversed(range(layers)):
        t = (i+.5)/layers
        puff = 0.
        for u,v,noise,a in eddies:
            j = t*float(noise.shape[0])
            f = fade(np.float32(j%1))
            p = (1-f)*noise[int(j)] + f*noise[(int(j)+1)%noise.shape[0]]
            puff += a*sample(p,v+t*t*noise.shape[1]*.018,u+t*noise.shape[2]*.012)
        body = (.57*top-.565+.071*bank)+puff
        depth = body - 1.13*(t-.45)**2-.166*t
        vapor = fade((depth+.115)*4.9) * fade((t-.044*rain)*10.)*fade((1.-t)*6.)
        density = vapor*dz*8.1
        sun = ndimage.shift(sun,(dz*grid*1.62/span,0),order=1,mode='grid-wrap')
        sunlight = .62*np.exp(-1.12*sun)+.38*np.exp(-.27*sun)
        medium[i,0] = density
        medium[i,1] = (.12+sunlight*.8+.105*t)*np.exp(-density*.57)
        sun = ndimage.gaussian_filter(sun+1.88*density,.68,mode='wrap')
    # Stereographic coordinates, horizon on the unit circle. In camera
    # space there is no longitude seam or pole singularity to filter.
    row = 2.*(np.arange(side,dtype=np.float32)+.5)/side-1.
    z,x = np.meshgrid(row,row,indexing='ij')
    rr = x*x+z*z
    y = (1.-rr)/(1.+rr)
    out = np.zeros((*y.shape,3),np.float32)
    mask = y>.034
    x,z,y = (a[mask] for a in (x,z,y))
    inv = 1./np.maximum(1.-rr[mask],.01)
    x*=2.*inv
    z*=2.*inv
    density = np.zeros_like(y)
    scatter = np.zeros_like(y)
    flow = np.ones_like(y)
    for i,sl in enumerate(medium):
        height = 1.36 + dz*(i+.5)
        scale = grid*height/span
        u = grid*.393+x*scale
        v = grid*.375+z*scale
        amount = sample(sl[0],v,u)
        light = sample(sl[1],v,u)
        here = (1.-np.exp(-amount/y))*flow
        haze = np.exp(-.062*height/y)
        density += here
        scatter += here*light*haze
        flow -= here
    # A much higher deck winds in a different direction.
    high = field(5,18)*.49 + field(16,41)*.24 + field(41,126)*.15 + field(138,327)*.08
    u = grid*.68+x*(grid*.124)
    v = grid*.1+z*(grid*.114)
    cirrus = sample(high, v+grid*.076*np.sin(u/grid*4.), u)
    taper = fade((y-.034)*10.)
    out[mask,0] = density*taper
    out[mask,1] = scatter*taper
    out[mask,2] = fade(cirrus*.653+.457)*taper
    return out

def main():
    from PIL import Image
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--side',type=int,default=2048)
    p.add_argument('--grid',type=int,default=960)
    p.add_argument('--layers',type=int,default=56)
    p.add_argument('--out',type=Path,default=DEFAULT)
    args = p.parse_args()
    data=bake(args.side,args.grid,args.layers)
    pixels = np.uint8(np.rint(np.clip(data,0.,1.)*255.))
    Image.fromarray(pixels).save(args.out,compress_level=7)
    print(args.out, args.out.stat().st_size, pixels.mean((0,1)), pixels.max((0,1)))

if __name__ == '__main__':
    main()
