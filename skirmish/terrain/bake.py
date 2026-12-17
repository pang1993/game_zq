"""Bake original, seamless shader data for the battlefield. No source images."""
from pathlib import Path
import math
import random

import numpy as np
from PIL import Image, ImageDraw

OUT = Path(__file__).parent
N = 1024
rand = np.random.default_rng(3284)
rng = random.Random(145)
span = rng.uniform


def noise(n):
    grid = rand.standard_normal((n, n), dtype=np.float32)
    x = np.arange(N, dtype=np.float32)*n/N
    u = x.astype(int)
    v = (u+1) % n
    f = x-u
    f = (f*f*(3-2*f)).astype(np.float32)
    h = grid[:, u]*(1-f)+grid[:, v]*f
    return h[u, :]*(1-f[:, None])+h[v, :]*f[:, None]


def unit(x):
    return np.clip(x, 0, 1)


def gravel():
    # R is low-frequency relief, G is diffuse detail, BA encode slope in XZ.
    field = sum(noise(n)*scale for n, scale in [(4,.078),(8,.075),(16,.061),
                (32,.051),(64,.034),(128,.021),(256,.014),(512,.009)])
    coarse = noise(24)*.62+noise(61)*.28+noise(124)*.21
    sand = noise(156)*.51+noise(317)*.31+noise(927)*.36
    height = coarse*1.22+sand*.66
    shade = .49+coarse*.079+sand*.145+noise(734)*.05
    for _ in range(8700):
        x, z = rand.integers(N, size=2)
        size = 1.2+rng.random()**3*6
        w = math.ceil(size*1.7)
        p, q = np.mgrid[-w:w+1,-w:w+1]
        indices = ((p+z)%N, (q+x)%N)
        k = span(-.84,.84)
        r = np.hypot(q+p*k, p*span(.92,1.78))/size
        top = unit(1.32-r*1.28+sand[indices]*.085)
        height[indices] += top**.51*size*.74
        shade[indices] += span(.04,.44)*top - .19*np.exp(-((r-.95)*3.35)**2)
    grad = [unit(.5+.145*(np.roll(height,1,i)-np.roll(height,-1,i))) for i in (1,0)]
    data = np.stack((unit(.5+field),unit(shade),*grad),axis=2)
    Image.fromarray((data*255).astype('uint8')).save(OUT/'alluvium.png')


# Two branch cutout masks. Luminance and leaf/wood ID in R and G.
# Meshes orient these sprays in different planes around actual branching trunks.
def spray(pine):
    img = Image.new('RGBA',(512,512),(141,189,0,0))
    pen = ImageDraw.Draw(img)
    def wood(a,b,w):
        pen.line((a,b), (128,0,0,255), width=w)
    def leaflet(pos,a,length,width,tone):
        x,y = pos
        u,v = math.cos(a), math.sin(a)
        points = [(x+u*t*length+v*s*width,y+v*t*length-u*s*width)
                  for t,s in [(0,0),(.35,1),(.71,.77),(1,0),(.62,-.79),(.38,-.85)]]
        pen.polygon(points, (int(tone),255,0,255))
    p = (256,498)
    for i in range(16):
        f = (i+1)/16
        q = (256+16*math.sin(f*5),494-432*f)
        wood(p,q,int(9-7*f))
        s = 1 if i%2 else -1
        reach = (1-f*.73 if pine else math.sin(f*2.96)**.64)*span(131,183)
        end = (q[0]+s*reach,q[1]-span(36,115)*(1-f*.7))
        wood(q,end,4)
        for k in range(10):
            v = (k+1)*.1
            a = (q[0]+(end[0]-q[0])*v,q[1]+(end[1]-q[1])*v)
            b = (a[0]+s*span(9,29),a[1]+(-1 if k%2 else 1)*span(11,47))
            wood(a,b,2)
            shade = span(100,176)+42*f
            for j in range(16 if pine else 19):
                h = span(.01,1.26)
                t = (a[0]+(b[0]-a[0])*h,a[1]+(b[1]-a[1])*h)
                angle = math.atan2(b[1]-a[1],b[0]-a[0])+span(-1.32,1.32)
                leaflet(t,angle,span(10,27),span(1.3,3.4) if pine else span(4,10),shade+span(-39,36))
        p = q
    return img


if __name__=='__main__':
    gravel()
    for pine in [True,False]:
        spray(pine).save(OUT/('needle.png' if pine else 'leaf.png'))
