"""Compile the wide campaign from Terrarium z7 and Natural Earth 5.0.0."""
from pathlib import Path
import struct
import sys
import zipfile
import numpy as np
from PIL import Image
from build_region import OUT, SCALE, smooth, source

CENTER = np.array([112.65, 29.5])
STEP = SCALE * .46


def run(cache):
    grid = np.empty((7*256, 9*256))
    for x in range(100, 109):
        (cache/str(x)).mkdir(exist_ok=True, parents=True)
        for y in range(49, 56):
            url = f'https://elevation-tiles-prod.s3.amazonaws.com/terrarium/7/{x}/{y}.png'
            with Image.open(source(cache/f'{x}/{y}.png', url)) as tile:
                rgb = np.asarray(tile, float)
            j, i = (x-100)*256, (y-49)*256
            grid[i:i+256, j:j+256] = rgb[:,:,0]*256 + rgb[:,:,1] + rgb[:,:,2]/256 - 32768
    lon = CENTER[0]+np.arange(-480,481)/STEP[0]
    lat = CENTER[1]+np.arange(-430,247)/STEP[1]
    u = ((lon+180)/360*128-100)*256-.5
    v = ((1-np.arcsinh(np.tan(np.radians(lat)))/np.pi)*64-49)*256-.5
    assert u.min()>=0 and v.min()>=0
    j,i = u.astype(int),v.astype(int)
    row = grid[:,j]*(1-u+j)+grid[:,j+1]*(u-j)
    h = row[i]*(1-v+i)[:,None]+row[i+1]*(v-i)[:,None]
    dist = np.full_like(h,20.)
    url = 'https://naturalearth.s3.amazonaws.com/10m_physical/ne_10m_rivers_lake_centerlines.zip'
    with zipfile.ZipFile(source(cache/'rivers.zip',url)) as z:
        shp = z.read('ne_10m_rivers_lake_centerlines.shp')
    start = 100
    parts = {}
    while start<len(shp):
        number, words = struct.unpack_from('>2i',shp,start)
        header = start+8
        start = header+words*2
        if number not in (74,261,399,454,540,541,553,559,721,746,764):
            continue
        n,total = struct.unpack_from('<ii',shp,header+36)
        indices = np.frombuffer(shp,'<i4',n,header+44)
        geo = np.frombuffer(shp,'<f8',total*2,header+44+4*n).reshape(-1,2)
        for p in np.split(geo,indices[1:]):
            parts[number,len(p)] = p
    # Join the four reaches, reversing two of them at Dongting.
    yang = np.vstack([parts.pop((764,514)),parts.pop((764,44))[::-1],
                      parts.pop((746,50))[::-1],parts.pop((746,264))])
    rivers = [yang,parts.pop((553,228)),parts.pop((399,364)),parts.pop((541,458))]
    for k,raw in enumerate(rivers+list(parts.values())):
        line = smooth((raw-CENTER)*STEP)
        if k<4:
            np.savetxt(OUT/('realm%d.csv'%k),line/STEP+CENTER,fmt='%.6f',delimiter=',')
        for a,b in zip(line,line[1:]):
            x,z = np.floor(a).astype(int)
            left,right = max(-480,x-14),min(481,x+15)
            top,bottom = max(-430,z-14),min(247,z+15)
            if right<=left or bottom<=top:continue
            dy,dx = np.ogrid[top:bottom,left:right]
            vx,vy = b-a
            t = np.clip(((dx-a[0])*vx+(dy-a[1])*vy)/max(1e-12,vx*vx+vy*vy),0,1)
            d = np.hypot(dx-a[0]-t*vx,dy-a[1]-t*vy)
            patch = dist[top+430:bottom+430,left+480:right+480]
            np.minimum(patch,d*[1,1.85,1.65,1.65,2.4][min(k,4)],out=patch)
    np.stack([h.clip(0),dist*100],axis=-1).round().astype('<u2').tofile(OUT/'realm.bin')


if __name__=='__main__':
    run(Path(sys.argv[1]))
