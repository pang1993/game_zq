"""Compile the northern apron and the Han fairway using the original projection."""
from pathlib import Path
import sys
import numpy as np
from PIL import Image
from build_region import OUT, CENTER, SCALE, X, Z, lines, smooth, source


def run(cache):
    cache.mkdir(exist_ok=True, parents=True)
    # Original grid starts at z=-246. Preserve all of it byte for byte.
    north = 430
    tiles = np.empty((3*256, 6*256))
    for x in range(204, 210):
        for y in range(101, 104):
            url = f'https://elevation-tiles-prod.s3.amazonaws.com/terrarium/8/{x}/{y}.png'
            with Image.open(source(cache / f't{x}-{y}.png', url)) as tile:
                a = np.asarray(tile, dtype=float)
            i, j = (y-101)*256, (x-204)*256
            tiles[i:i+256, j:j+256] = a[:,:,0]*256 + a[:,:,1] + a[:,:,2]/256 - 32768
    lon = CENTER[0]+np.arange(-X,X+1)/SCALE[0]
    lat = CENTER[1]+np.arange(-north,-Z)/SCALE[1]
    u = ((lon+180)/360*256-204)*256-0.5
    v = ((1-np.arcsinh(np.tan(np.radians(lat)))/np.pi)*128-101)*256-0.5
    j, i = u.astype(int), v.astype(int)
    row = tiles[:,j]*(1-u+j)+tiles[:,j+1]*(u-j)
    h = row[i]*(1-v+i)[:,None]+row[i+1]*(v-i)[:,None]
    dist = np.full_like(h,20.)
    for name, raw in lines(cache):
        line = smooth(raw)
        if name=='tributary' and np.linalg.norm(raw[0]-([111.478,32.568]-CENTER)*SCALE)<1:
            np.savetxt(OUT/'han.csv',line/SCALE+CENTER,fmt='%.6f',delimiter=',')
        for a,b in zip(line, line[1:]):
            x, z = np.floor(a).astype(int)
            x0,x1=max(0,x+X-15),min(2*X+1,x+X+16)
            y0,y1=max(0,z+north-15),min(north-Z,z+north+16)
            if x1<=x0 or y1<=y0: continue
            dy,dx = np.ogrid[y0-north:y1-north,x0-X:x1-X]
            vx,vy=b-a
            t=np.clip(((dx-a[0])*vx+(dy-a[1])*vy)/max(1e-12,vx*vx+vy*vy),0,1)
            d=np.hypot(dx-a[0]-t*vx,dy-a[1]-t*vy)
            patch=dist[y0:y1,x0:x1]
            np.minimum(patch,d*(1.85 if name=='tributary' else 1),out=patch)
    assert 1000<h.max()<5000 and h.min()>-50
    np.stack([h.clip(0),dist*100],axis=-1).round().astype('<u2').tofile(OUT/'north.bin')


if __name__=='__main__':
    run(Path(sys.argv[1]))
