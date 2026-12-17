"""Compile public GIS inputs into an offline terrain grid and river polyline.

Run python3 gorge/build_region.py <cache-directory> with NumPy and Pillow.
Inputs are numeric Terrarium DEM tiles, not visual map tiles. See SOURCES.md.
"""
from pathlib import Path
import struct, sys, zipfile, math, urllib.request
import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parent
CENTER = np.array([110.91, 30.71])
SCALE = np.array([111.32 * math.cos(math.radians(CENTER[1])), -111.13])
# Regular local grid in kilometres. X east, Z south. Pack elevation in m
# and distance to a watercourse for the real-time bank and water shaders.
X, Z = 320, 246


def source(path, url):
    if not path.exists():
        print("Getting", url)
        urllib.request.urlretrieve(url, path)
    return path


def dem(cache):
    grid = np.empty((4*256, 6*256))
    for x in range(204, 210):
        for y in range(103, 107):
            url = f'https://elevation-tiles-prod.s3.amazonaws.com/terrarium/8/{x}/{y}.png'
            with Image.open(source(cache / f't{x}-{y}.png', url)) as tile:
                assert tile.size == (256, 256)
                data = np.asarray(tile, dtype=float)
            row, col = (y-103)*256, (x-204)*256
            grid[row:row+256, col:col+256] = data[:, :, 0]*256 + data[:, :, 1] + data[:, :, 2]/256 - 32768
    lon = CENTER[0]+np.arange(-X,X+1)/SCALE[0]
    lat = CENTER[1]+np.arange(-Z,Z+1)/SCALE[1]
    xx = ((lon+180)/360*256-204)*256-0.5
    zz = ((1-np.arcsinh(np.tan(np.radians(lat)))/np.pi)*128-103)*256-0.5
    assert min(xx) >= 0 and max(xx) < grid.shape[1]-1
    assert min(zz) >= 0 and max(zz) < grid.shape[0]-1
    cols = xx.astype(int)
    rows = zz.astype(int)
    a = grid[:,cols]*(1-xx+cols)+grid[:,cols+1]*(xx-cols)
    return a[rows]*(1-zz+rows)[:,None]+a[rows+1]*(zz-rows)[:,None]


def lines(cache):
    url = 'https://naturalearth.s3.amazonaws.com/10m_physical/ne_10m_rivers_lake_centerlines.zip'
    with zipfile.ZipFile(source(cache/'rivers.zip', url)) as z:
        shp = z.read('ne_10m_rivers_lake_centerlines.shp')
    start = 100
    while start < len(shp):
        row, size = struct.unpack_from('>2i',shp,start)
        header = start+8
        start = header+size*2
        # Natural Earth 5.0.0. Connect Yangtze parts in downstream order.
        if row not in (764,746,553,541,540):
            continue
        num, total = struct.unpack_from('<ii', shp, header+36)
        parts = np.frombuffer(shp, '<i4', num, header+44)
        geo = np.frombuffer(shp, '<f8', total*2, header+44+num*4).reshape(-1,2)
        for p in np.split(geo, parts[1:]):
            xy = (p-CENTER)*SCALE
            if not ((abs(xy[:,0])<X+5) & (abs(xy[:,1])<Z+5)).any():
                continue
            if row==764 and p[0,0]<106:
                yield 'main', xy[np.flatnonzero(xy[:,0]<-X-5)[-1]:]
            else:
                yield 'yangtze' if row in (764,746) else 'tributary', xy


def smooth(p):
    for _ in range(2):
        q = p[:-1]*0.75+p[1:]*0.25
        r = p[:-1]*0.25+p[1:]*0.75
        p = np.vstack([p[:1],np.stack([q,r],axis=1).reshape(-1,2),p[-1:]])
    return p


def run(cache):
    cache.mkdir(exist_ok=True, parents=True)
    heights = dem(cache)
    dist = np.full_like(heights, 20.)
    for name, p in lines(cache):
        path = smooth(p)
        if name=='main':
            assert path[0,0]<-X and path[-1,0]>160
            np.savetxt(OUT/'changjiang.csv',path/SCALE+CENTER,fmt='%.6f',delimiter=',')
        for a,b in zip(path,path[1:]):
            if max(abs(a[0]),abs(b[0]))>X+35 or max(abs(a[1]),abs(b[1]))>Z+35:
                continue
            x,z = np.floor(a).astype(int)
            left,right=max(0,x+X-15),min(2*X+1,x+X+16)
            top,bottom=max(0,z+Z-15),min(2*Z+1,z+Z+16)
            if right<=left or bottom<=top:
                continue
            dz,dx = np.ogrid[top-Z:bottom-Z,left-X:right-X]
            vx,vz = b-a
            t=np.clip(((dx-a[0])*vx+(dz-a[1])*vz)/max(1e-12,vx*vx+vz*vz),0,1)
            d=np.hypot(dx-a[0]-t*vx,dz-a[1]-t*vz)
            v=dist[top:bottom,left:right]
            np.minimum(v,d*(1.85 if name=='tributary' else 1),out=v)
    print("Elevation bounds", heights.min(), heights.max(), "water",np.sum(dist<1.7))
    assert 2000 < heights.max() < 4500 and (heights<0).mean()<0.001
    np.stack([heights.clip(0),dist*100],axis=-1).round().astype('<u2').tofile(OUT/'relief.bin')


if __name__=='__main__':
    run(Path(sys.argv[1]))
