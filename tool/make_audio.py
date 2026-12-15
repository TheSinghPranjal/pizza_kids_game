"""Synthesises every sound in the game. Run: python3 tool/make_audio.py"""
import os, wave
import numpy as np

SR = 22050
OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'audio')
rng = np.random.default_rng(7)

def t(d): return np.arange(int(SR * d)) / SR
def hz(n): return 440 * 2 ** ((n - 69) / 12)
def env(x, a=.01, r=.08):
    n = len(x); e = np.ones(n); i = max(1, int(a * SR)); j = min(n, int(r * SR))
    e[:i] = np.linspace(0, 1, i); e[-j:] *= np.linspace(1, 0, j) ** 2
    return x * e
def bell(f, d, decay=6):
    x = t(d)
    return env((np.sin(2*np.pi*f*x) + .35*np.sin(4*np.pi*f*x)*np.exp(-6*x)
                + .12*np.sin(2*np.pi*f*5.4*x)*np.exp(-18*x)) * np.exp(-decay*x), .004, .05)
def glide(f0, f1, d):
    f = np.geomspace(f0, f1, int(SR*d)); return np.sin(2*np.pi*np.cumsum(f)/SR)
def mix(parts, d):
    o = np.zeros(int(SR*d))
    for at, s, g in parts:
        i = int(at*SR); s = s[:max(0, len(o)-i)]; o[i:i+len(s)] += s*g
    return o
def save(name, x, peak=.5):
    x = x / max(1e-6, np.abs(x).max()) * peak
    with wave.open(os.path.join(OUT, name + '.wav'), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767).astype('<i2').tobytes())

def noise(d, smooth):
    n = rng.normal(size=int(SR*d)); return np.convolve(n, np.ones(smooth)/smooth, 'same')

def effects():
    save('door', mix([(0, bell(hz(88), .9), 1), (.16, bell(hz(84), .9), 1)], 1.1), .35)
    save('tap', env(glide(500, 820, .07), .003, .04), .35)
    save('pick', env(glide(380, 900, .13), .005, .07), .4)
    save('drop', mix([(0, env(glide(260, 120, .14), .002, .1), 1), (0, env(noise(.06, 8), .001, .05), .5)], .16), .45)
    save('right', mix([(i*.09, bell(hz(n), .7), 1) for i, n in enumerate([72, 76, 79, 84])], 1.1), .45)
    save('wrong', mix([(0, env(glide(330, 290, .16), .02, .08), 1), (.18, env(glide(290, 240, .22), .02, .12), 1)], .45), .3)
    save('star', mix([(0, bell(hz(86), .6), 1), (.07, bell(hz(91), .6), .8)], .7), .38)
    save('coin', mix([(0, bell(hz(83), .12, 10), 1), (.07, bell(hz(88), .45, 8), 1)], .55), .33)
    save('munch', mix([(i*.26, env(noise(.11, 5), .005, .08), 1) for i in range(4)]
                      + [(i*.26, env(glide(200, 130, .09), .005, .06), .9) for i in range(4)], 1.1), .35)
    save('bake', env(noise(1.4, 3) * (.6 + .4*np.sin(2*np.pi*5*t(1.4))), .2, .4), .16)
    tune = [(0,72),(.14,72),(.28,72),(.42,76),(.6,74),(.74,76),(.9,79),(.9,84),(.9,76)]
    save('level', mix([(a, bell(hz(n), 1.2, 4), 1) for a, n in tune], 2.1), .45)

# Made-up speech: a buzzy source through two vowel resonances.
VOW = {'a': (800, 1300), 'o': (480, 900), 'i': (320, 2300), 'e': (520, 1900), 'u': (350, 800)}
def syllable(v, f0, f1, d):
    x = t(d); ph = np.cumsum(np.linspace(f0, f1, len(x)) * (1 + .012*np.sin(2*np.pi*6*x))) / SR
    s = np.zeros(len(x))
    for k in range(1, 22):
        f = k * (f0+f1)/2
        if f > 5000: break
        g = sum(np.exp(-((f-c)/(130+c*.09))**2) * w for c, w in zip(VOW[v], (1, .6))) + .03
        s += g * np.sin(2*np.pi*k*ph)
    return env(s, .025, .07)
def voice(p, syl):
    parts, at = [], 0
    for v, a, b, d in syl:
        parts.append((at, syllable(v, p*a, p*b, d), 1)); at += d*.92
    return mix(parts, at + .06)

def voices():
    pitch = dict(panda=250, bunny=430, bear=170, cat=380, dog=230, turtle=205, fox=330, lion=150, penguin=400, mouse=520)
    for i, (who, p) in enumerate(pitch.items()):
        a, b = [('a','o'),('e','o'),('u','a'),('i','a'),('o','a')][i % 5]
        save(f'{who}_hello', voice(p, [(a, 1, 1.15, .16), (b, 1.3, 1.1, .26)]), .32)
        save(f'{who}_yay', voice(p, [(b, 1.1, 1.5, .14), (a, 1.5, 1.8, .14), ('a', 1.9, 1.5, .34)]), .36)
        save(f'{who}_hmm', voice(p, [('u', 1, .92, .2), ('u', .95, 1.25, .26)]), .28)

def music():
    """Two bouncy ukulele-and-bass loops, written to loop without a gap."""
    def pluck(f, d=.5):
        x = t(d); return env(sum(np.sin(2*np.pi*f*k*x)*np.exp(-(4+3*k)*x)/k for k in (1, 2, 3)), .003, .06)
    def song(name, bpm, chords, melody):
        b = 60/bpm; total = len(chords)*4*b; N = int(total*SR); o = np.zeros(N)
        def put(at, s, g):
            idx = (int(at*SR) + np.arange(len(s))) % N; np.add.at(o, idx, s*g)
        for bar, (root, third) in enumerate(chords):
            at = bar*4*b
            put(at, pluck(hz(root-12), .6), .7); put(at+2*b, pluck(hz(root-5), .6), .55)
            for beat in (1, 1.5, 2.5, 3):
                for k, n in enumerate((root+12, root+12+third, root+19)): put(at+beat*b+k*.012, pluck(hz(n), .35), .16)
            for beat in range(4): put(at+beat*b+b/2, env(noise(.04, 2), .001, .03), .05)
        for at, n in melody: put(at*b, bell(hz(n), .5, 7), .32)
        save(name, o, .4)
    M, m = 4, 3
    prog = [(48,M),(45,m),(53,M),(55,M)]
    mel1 = [(0,76),(1,79),(1.5,76),(2.5,72),(4,76),(5,81),(5.5,76),(6.5,72),(8,77),(9,81),(9.5,79),(10.5,77),(12,79),(13,74),(14,71),(15,74)]
    mel2 = [(0,84),(.5,83),(1,79),(2.5,76),(4,81),(4.5,79),(5,76),(6.5,72),(8,77),(8.5,79),(9,81),(10.5,84),(12,83),(13,79),(14,79),(14.5,81),(15,83)]
    song('music_shop', 108, prog*2, mel1 + [(a+16, n) for a, n in mel2])
    song('music_home', 96, [(53,M),(48,M),(55,M),(48,M)]*2,
         [(0,81),(1,77),(2,72),(3,77),(4,79),(5,76),(6,72),(8,74),(9,79),(10,83),(11,79),(12,84),(14,79)]
         + [(a+16, n) for a, n in [(0,84),(1,81),(2,77),(4,79),(4.5,81),(5,79),(6,76),(8,79),(9,74),(10,71),(11,74),(12,72)]])

os.makedirs(OUT, exist_ok=True); effects(); voices(); music()
print(len(os.listdir(OUT)), 'files')
