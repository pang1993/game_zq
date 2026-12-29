"""Original mono field sounds. Rebuild offline with Python and NumPy."""
from pathlib import Path
import wave
import numpy as np
from numpy import exp, pi, sin

RATE = 24000
rng = np.random.default_rng(247)
target = Path(__file__).parent


def save(name, signal, fade_in=0):
    signal -= signal.mean()
    if fade_in:
        signal *= np.minimum(1, np.arange(len(signal)) / fade_in)
    signal *= np.minimum(1, (len(signal)-np.arange(len(signal)))/540)
    data = np.clip(signal * (26800 / np.abs(signal).max()), -30000, 30000)
    with wave.open(str(target / (name+".wav")), "wb") as wav:
        wav.setparams((1, 2, RATE, 0, 'NONE', 'not compressed'))
        wav.writeframes(data.astype("<i2").tobytes())


def timeline(seconds):
    return np.arange(int(seconds * RATE))/RATE


def air(t, band):
    noise = rng.normal(size=t.size)
    return np.convolve(noise, np.ones(band)/np.sqrt(band), "same")


def hit(t, freq, fall):
    phase = 2*pi*freq*(t+0.018*(1-exp(-t*45)))
    return (1-exp(-1000*t))*exp(-fall*t)*(sin(phase)+0.38*sin(phase*1.499)
             +0.18*sin(phase*2.34)+0.52*air(t, 8)*exp(-72*t))


def drum():
    t = timeline(1.0)
    save('drum',hit(t,75,6.3)+0.39*hit(t,114,9.6)+0.12*air(t,14)*exp(-t*11))


def horses():
    t = timeline(0.34)
    wave = hit(t,151,32)+0.42*hit(t,446,48)+0.19*air(t,5)*exp(-t*17)
    wave[1200:] += hit(t[:-1200],113,42)*0.72
    save('hoof',wave)


def brass():
    t = timeline(1.96)
    pitch = 147*(1-0.09*exp(-12*t)+0.005*sin(29*t)+0.5/(1+exp((0.69-t)*92)))
    phase = 2*pi*np.cumsum(pitch)/RATE
    tone = sum((0.79**h)*sin(h*phase+0.16*h*h) for h in range(1,13))
    envelope = (1-exp(-t*15))*np.clip((1.87-t)*1.65,0,1)*(1-0.7*exp(-420*(t-.67)**2))
    signal=(tone+0.046*air(t,6))*envelope
    signal[3840:]+=signal[:-3840]*0.223
    save('horn',signal)


def clash():
    t = timeline(0.69)
    steel = sum(sin(2*pi*t*f)*exp(-t*d) for f,d in
                [(928,14),(1517,8),(2110,12),(3090,17),(4541,21)])
    save('steel',steel*.31+air(t,2)*exp(-63*t)+hit(t,216,37))
    t=timeline(0.82)
    f=2850-2110*t
    save('arrows',(0.79*air(t,4)+sin(2*pi*t*f)*0.119)*sin(t/0.82*pi)**3)


def chorus():
    # A crowd of overlapping, slightly detuned voiced breaths. No sampled voices.
    t=timeline(1.84)
    voices=air(t,14)*0.52
    for _ in range(37):
        u=t-rng.uniform(0.02,0.54)
        pitch=rng.uniform(127,257)*(1+0.23*sin(4.56*u)+0.015*sin(39*u))
        a=2*pi*np.cumsum(pitch)/RATE
        formants=(763,1200,2530)
        burst=sum(sin(k*a+0.85*k)*sum(exp(-((pitch*k-f)/183)**2)
                  for f in formants)/k for k in range(1,18))
        voices+=(burst+0.121*air(t,8))*np.clip(u*9,0,1)*np.clip((rng.uniform(.56,1.26)-u)*3,0,1)
    save('rally',voices*np.sin(t/1.84*pi)**0.71)


if __name__ == '__main__':
    drum()
    horses()
    brass()
    clash()
    chorus()
