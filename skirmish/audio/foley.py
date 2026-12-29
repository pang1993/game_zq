"""Original nonmusical interface, field and river effects, offline at 24 kHz."""
from functools import partial
from synthesize import air, timeline, hit, save as write_wav, rng, RATE
import numpy as np
from numpy import pi, exp, sin

save = partial(write_wav, fade_in=RATE // 500)

def dust(t, width, life):
    return air(t,width)*exp(-t/life)*(1-exp(-t*750))

def wood(t, base):
    return hit(t,base,49)+.31*hit(t,base*2.71,75)+.23*dust(t,5,.012)

def bed(name, river):
    t=timeline(9)
    # A periodic noise bed with staggered gusts and isolated droplets.
    def breeze(n):
        return np.convolve(np.pad(rng.normal(size=t.size),n,mode='wrap'),np.hanning(2*n+1),'valid')/np.sqrt(n)
    y=.32*breeze(86)+.17*(breeze(21)-.38*breeze(80))
    if river:
        y+=.23*breeze(7)+.12*breeze(2)
        for _ in range(130):
            start=rng.integers(0,len(t)-4800)
            u=t[:4800]
            y[start:start+4800]+=rng.uniform(.15,.77)*sin(2*pi*rng.uniform(450,1280)*u*(1+u*2))*exp(-u*45)*(1-exp(-u*490))
    y*=.62+.14*sin(t*2*pi/9)+.18*sin(t*2*pi/3)
    y*=np.minimum(t*3,1)*np.minimum((9-t)*3,1)
    save(name,y)

if __name__=='__main__':
    t=timeline(.22)
    save("tick",wood(t,1120))
    save("seal",wood(t,195)+.5*hit(t,102,26)+.27*dust(t,3,.022))
    t=timeline(.52)
    save("page",air(t,7)*sin(t*pi/.52)**4*(.75+.17*sin(108*t))+.3*dust(t,2,.055))
    save("order",wood(t,388)+.83*np.roll(wood(t,288),int(RATE*.098))+.65*hit(t,99,11))
    save("bell",sum(sin(2*pi*f*t)*exp(-t*d) for f,d in [(936,9),(1488,15),(2214,17),(3620,29)])+.35*wood(t,496))
    t=timeline(.92)
    save("splash",(.42*air(t,4)+.8*air(t,29)+air(t,82))*exp(-4.9*t)*(1-exp(-t*49))+.8*hit(t,85,18))
    save("fire",air(t,24)*sin(pi*t/.92)**3+.32*dust(t,5,.18)+.14*air(t,1)*exp(-t*2))
    bed('wind',False)
    bed('current',True)

    # Non-musical landscape cues, triggered separately from the wind loop.
    t=timeline(2.8)
    v=air(t,105)*exp(-t*1.14)*(1-exp(-t*12))+.23*dust(t,22,.73)
    save('thunder',v+.74*np.roll(v,8500)+.49*np.roll(v,16200))
    t=timeline(2.)
    v=t*0
    for start,f in [(.05,1920),(.28,2510),(.67,1850),(.78,2220),(1.2,2240)]:
        u=np.maximum(0,t-start)
        v+=np.sin(2*pi*(u*f+u*u*1640+4*sin(33*u)))*np.sin(np.minimum(pi,u*16))**2
    save('lark',v)
    save('cricket',sin(2*pi*4400*t)*np.maximum(0,sin(2*pi*21*t))**2*np.maximum(0,sin(2*pi*3*t))**2)
    save('watch',hit(t,188,6)+.33*hit(t,470,5)+.23*hit(t,723,3))
    save('bazaar',.092*air(t,20)+sum(np.roll(wood(t,f),j*9765) for j,f in enumerate([520,430,720,520])))
    t=timeline(8.)
    v=air(t,4)+.8*air(t,34)
    for _ in range(380):
        i=rng.integers(0,len(t)-930)
        u=t[:930]
        v[i:i+930]+=2.4*air(u,2)*exp(-130*u)
    save('rain',v)
