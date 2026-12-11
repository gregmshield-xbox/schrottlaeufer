"""Schrottläufer – Fanfare (Senderteil gefunden / Sieg) und EMP (Aufladen, Impuls).
Aufruf: python3 render_audio8.py <ausgabeordner>"""
import sys, os
src = open(os.path.join(os.path.dirname(__file__), 'render_audio2.py')).read()
exec(src[:src.index("\ngun('gun_ar'")])   # nur die Bausteine, keine Klänge überschreiben
IRH = make_ir(SR, length=2.6, pre=0.02, dark=5200)   # großer Raum (Bahnsteig in Tiefstadt)

def brass(f, dur, vel=1.0):
    """Blechbläser-Ton: Sägezahn mit Vibrato, Filter öffnet beim Anblasen, leichtes Schwanken."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    vib = 1 + 0.004 * np.sin(2 * np.pi * 5.5 * t) * np.clip(t / 0.25, 0, 1)
    fr = f * vib * (1 + 0.012 * np.exp(-t / 0.03))          # kurzer Anblas-Schleifer
    y = saw(fr, fmax=9000) * 0.7 + saw(fr * 1.003, fmax=9000) * 0.5
    a = np.clip(t / 0.035, 0, 1) ** 1.3
    rel = np.clip((dur - t) / 0.09, 0, 1)
    amp = a * rel * (0.85 + 0.15 * np.exp(-t / 0.2))
    out = sweep_lp(y * amp, 4800 * vel, 2400 * vel)
    return out * amp * vel

def timp(f, dur, g=1.0):
    n = int(dur * SR)
    b = sine(glide(f * 1.15, f, n, 0.3)) * env(n, 0.002, 0.45) * 1.2
    b += lp(noise(n), 400) * env(n, 0.001, 0.08) * 0.8
    return b * g

def cym(dur, g=1.0, swell=False):
    n = int(dur * SR)
    x = hp(noise(n), 4000) * 0.6 + bp(noise(n), 7000, 1.2) * 0.4
    if swell:
        e = np.linspace(0, 1, n) ** 2
    else:
        e = env(n, 0.002, 0.7)
    return x * e * g

N = {"G4": 392.0, "C5": 523.25, "E5": 659.25, "G5": 783.99, "C6": 1046.5, "B4": 493.88, "D5": 587.33, "E4": 329.63, "C4": 261.63, "G3": 196.0}

def fanfare():
    L = 3.4
    b = np.zeros(int(L * SR))
    # „Ta-ta-ta-taaa“ – drei kurze Stöße, dann der lange Akkord
    for i, tt in enumerate([0.0, 0.16, 0.32]):
        place(b, tt, brass(N["G4"], 0.13, 0.9), 0.9)
        place(b, tt, brass(N["C5"], 0.13, 0.8), 0.55)
    place(b, 0.48, brass(N["C5"], 0.34, 1.0), 0.95)
    place(b, 0.48, brass(N["E5"], 0.34, 0.9), 0.6)
    place(b, 0.84, brass(N["G5"], 0.18, 1.0), 0.8)
    place(b, 0.84, brass(N["E5"], 0.18, 0.9), 0.5)
    # Schlussakkord C-Dur, breit
    for f, g in [(N["C5"], 0.8), (N["E5"], 0.6), (N["G5"], 0.65), (N["C6"], 0.45), (N["C4"], 0.55), (N["G3"], 0.4)]:
        place(b, 1.04, brass(f, 1.9, 1.0), g)
    for tt in [0.48, 1.04]:
        place(b, tt, timp(98.0, 1.2), 1.0)
    place(b, 0.9, cym(0.14, 0.4, True))
    place(b, 1.04, cym(1.6, 0.55))
    save('fanfare', finish(b, 0.32, 0.9, ir=IRH, maxlen=4.2))

def emp_charge():
    L = 4.0
    n = int(L * SR)
    t = np.arange(n) / SR
    f = glide(160, 2600, n, 1.6)
    trem = 0.6 + 0.4 * np.sin(2 * np.pi * np.cumsum(glide(6, 38, n, 1.2)) / SR)
    b = (sine(f) * 0.6 + saw(f * 0.5, fmax=6000) * 0.25) * trem
    b += sine(glide(40, 70, n)) * 0.6 * (t / L)
    # elektrisches Knistern, immer dichter
    x = np.zeros(n)
    dens = 40 + 900 * (t / L) ** 2
    pr = dens / SR
    hit = rng.random(n) < pr
    x[hit] = rng.uniform(-1, 1, hit.sum())
    b += bp(x, 3500, 0.8) * 2.2
    b *= np.clip(t / 0.4, 0, 1) * (0.35 + 0.65 * (t / L))
    save('emp_charge', finish(b, 0.15, 0.75, maxlen=4.2))

def emp_blast():
    L = 4.5
    n = int(L * SR)
    t = np.arange(n) / SR
    b = sine(glide(70, 24, n, 0.4)) * env(n, 0.003, 1.1) * 2.2                # tiefer Schlag
    b += lp(noise(n), 300) * env(n, 0.002, 0.6) * 1.6
    zap = hp(noise(n), 1500) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 95 * t)))  # Elektro-Brummen
    b += zap * env(n, 0.001, 0.35) * 1.4
    b += bp(noise(n), 5000, 1.0) * env(n, 0.0005, 0.05) * 2.0               # greller Anschlag
    # Abschalten: absinkender Ton, als gingen alle Maschinen aus
    pd = sine(glide(1800, 60, n, 0.55)) * 0.35 + saw(glide(900, 30, n, 0.55), fmax=5000) * 0.25
    b += pd * np.clip(t / 0.15, 0, 1) * np.exp(-t / 1.6)
    save('emp_blast', finish(b, 0.35, 0.95, ir=IRH, maxlen=4.8))

fanfare(); emp_charge(); emp_blast()
print('fertig')
