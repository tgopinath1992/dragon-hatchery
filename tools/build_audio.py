#!/usr/bin/env python3
"""Makes every sound in the game. Original work, no samples used."""
import math, random, struct, wave, pathlib
R = 22050; OUT = pathlib.Path(__file__).resolve().parent.parent / "audio"; random.seed(4)
def write(name, s, peak=0.8):
    m = max(abs(x) for x in s) or 1
    with wave.open(str(OUT / f"{name}.wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R)
        w.writeframes(b"".join(struct.pack("<h", int(x / m * peak * 32767)) for x in s))
def noise(n, cut):
    y = 0; o = []
    for _ in range(n): y += cut * (random.uniform(-1, 1) - y); o.append(y)
    return o
def bells(notes, d, gap, parts=((1,1),(2.01,.4),(3.9,.15))):
    n = int((d+gap*len(notes))*R); o = [0.0]*n
    for k, f in enumerate(notes):
        st = int(k*gap*R)
        for i in range(int(d*R)):
            if st+i < n: o[st+i] += sum(a*math.sin(2*math.pi*f*m*i/R) for m, a in parts)*math.exp(-i/R*(5/d))*min(1, i/80)
    return o
def sweep(d, f0, f1, hiss=0.3):
    n = int(d*R); ns = noise(n, .2); ph = 0; o = []
    for i in range(n):
        t = i/n; ph += 2*math.pi*f0*(f1/f0)**t/R
        o.append((math.sin(ph)*.6 + ns[i]*hiss*3)*math.sin(math.pi*t)**1.5)
    return o
def pad(name, chord, bells_at, secs=16, level=.5):
    """A quiet loop. Whole-number cycles keep the join silent."""
    L = secs*R; o = [0.0]*L
    for k, f in enumerate(chord):
        f = round(f*secs)/secs; lfo = k % 3 + 1
        for i in range(L): o[i] += (.5/(k+1))*math.sin(2*math.pi*f*i/R)*(.6+.4*math.sin(2*math.pi*lfo*i/L + k))
    for _ in range(12):
        st = random.randrange(L); f = random.choice(bells_at)
        for i in range(int(2.2*R)): o[(st+i) % L] += .08*math.sin(2*math.pi*f*i/R)*math.exp(-i/R*2.4)*min(1, i/300)
    write(name, o, level)

n = int(.35*R); ns = noise(n, .2)
write("warm", [(ns[i]*1.5 + math.sin(2*math.pi*(170+120*i/n)*i/R)*.4)*math.sin(math.pi*i/n)**1.3 for i in range(n)], .45)
n = int(.12*R)
write("eat", [math.sin(2*math.pi*(380+620*i/n)*i/R)*math.sin(math.pi*i/n) for i in range(n)], .5)
n = int(.5*R); ns = noise(n, .6)
write("crack", [ns[i]*sum(math.exp(-abs(i/n-c)*w) for c, w in ((.04, 90), (.2, 70), (.42, 40)))*1.2 for i in range(n)], .55)
write("buy", bells([587, 880], .25, .06), .5)
write("good", bells([587, 740, 880, 1175], .9, .1), .6)
write("no", bells([196, 165], .25, .1, ((1,1),(2,.3))), .5)
pad("air", (82.4, 123.5, 164.8, 207.7, 246.9), (659.25, 739.99, 987.77, 1108.7), 20, .4)
