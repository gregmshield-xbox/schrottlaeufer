"""Schrottläufer – Waffenklänge der Ernter (Laser, Raketen, Flammenwerfer, MG).
Nutzt die Bausteine aus render_audio2.py. Wuchtig: tiefer Sub-Schlag, gesättigte Mitten, dunkler Hall.
Aufruf: python3 render_audio3.py <ausgabeordner>
"""
import sys, os
src = open(os.path.join(os.path.dirname(__file__), 'render_audio2.py')).read()
exec(src[:src.index('# ---------- Waffen ----------')])


def laser_charge():
    # Aufladen: ansteigendes, schwebendes Surren mit Knistern (0,7 s)
    n = int(0.75 * SR)
    f = glide(90, 520, n, 1.6)
    b = lp(saw(f) + saw(f * 1.007) + 0.6 * saw(f * 0.5), 2600) * (np.linspace(0, 1, n) ** 1.3) * 0.7
    b += sine(f * 2) * (np.linspace(0, 1, n) ** 3) * 0.35
    crk = bp(noise(n), 3000, 2) * ((rng.random(n) < 0.03) * 3.0) * np.linspace(0.2, 1, n)
    b += lp(crk, 6000) * 0.5
    b += sine(np.full(n, 46.0)) * np.linspace(0, 1, n) * 0.6
    save('laser_charge', finish(b, 0.25, 0.7, maxlen=0.85))


def laser():
    # Laserschuss: harter Anschlag, greller Strahl nach unten, schwerer Sub-Druck
    n = int(1.1 * SR)
    f = glide(1800, 160, n, 0.35)
    b = np.tanh(lp(saw(f) + saw(f * 1.5), 5000) * 2.5) * env(n, 0.001, 0.12) * 0.8
    b += sine(glide(130, 32, n, 0.35)) * env(n, 0.001, 0.32) * 2.4
    b += bp(noise(n), 2600, 1.5) * env(n, 0.0005, 0.02) * 3
    b += bp(noise(n), 700, 1.1) * env(n, 0.001, 0.08) * 3
    b += lp(noise(n), 300) * env(n, 0.02, 0.4) * 0.9
    save('laser', finish(b, 0.5, 0.97, maxlen=1.3))


def rocket():
    # Raketenstart: dumpfer Ausstoß, dann fauchendes Triebwerk, das sich entfernt
    n = int(1.5 * SR)
    b = sine(glide(90, 30, n, 0.3)) * env(n, 0.002, 0.25) * 2.2
    b += sweep_lp(noise(n), 2500, 300) * env(n, 0.001, 0.1) * 3.0
    hiss = bp(noise(n), 1500, 0.8) + 0.6 * bp(noise(n), 450, 0.8)
    he = np.minimum(1, np.arange(n) / (0.05 * SR)) * np.exp(-np.arange(n) / (0.7 * SR))
    b += sweep_lp(hiss, 5000, 900) * he * 2.4
    b += lp(noise(n), 160) * env(n, 0.05, 0.6) * 1.2
    save('rocket', finish(b, 0.45, 0.92, maxlen=1.6))


def rocket_hit():
    # Raketeneinschlag: Knall, tiefer Druckstoß, Grollen, Splitter
    n = int(3.2 * SR)
    b = bp(noise(n), 1800, 1.2) * env(n, 0.0005, 0.03) * 4
    b += sweep_lp(noise(n), 4000, 50) * env(n, 0.001, 0.5) * 4.0
    b += np.tanh(sine(glide(85, 20, n, 0.25)) * 3) * env(n, 0.002, 0.9) * 1.8
    deb = bp(noise(n), 2500, 1.5) * env(n, 0.08, 0.5)
    deb *= (rng.random(n) < 0.015) * 5 + 0.1
    b += lp(deb, 6000) * 0.8
    b += lp(noise(n), 120) * env(n, 0.15, 1.5) * 1.8
    b += bp(noise(n), 400, 0.9) * env(n, 0.002, 0.35) * 3
    save('rocket_hit', finish(b, 0.7, 0.99, maxlen=3.4))


def mg():
    # MG-Schuss der Ernter: kurz, schwer, metallisch (für schnelle Folgen)
    n = int(0.5 * SR)
    b = bp(noise(n), 1300, 1.4) * env(n, 0.0005, 0.015) * 3.2
    b += sweep_lp(noise(n), 3000, 300) * env(n, 0.001, 0.05) * 2.6
    b += np.tanh(sine(glide(140, 45, n, 0.3)) * 2.2) * env(n, 0.001, 0.09) * 1.6
    b += metal(n, 310, decay=0.08) * 0.35
    b += bp(noise(n), 650, 1.2) * env(n, 0.001, 0.05) * 2.5
    save('mg', finish(b, 0.3, 0.9, maxlen=0.45))


def flame():
    # Flammenwerfer: tiefes Fauchen und Brausen, Knistern, 2 s nahtlose Schleife
    n = SR * 2
    x = noise(n * 2)
    roar = lp(x, 700) * 1.6 + bp(x, 1600, 0.7) * 0.7 + lp(x, 140) * 1.2
    roar = roar[n:]
    t = np.arange(n) / SR
    am = 0.8 + 0.12 * np.sin(2 * np.pi * 3 * t) + 0.08 * np.sin(2 * np.pi * 7 * t)
    crk = bp(noise(n), 2800, 2) * ((rng.random(n) < 0.004) * 6.0)
    y = roar * am + lp(crk, 6000) * 0.6
    y += sine(np.full(n, 41.0)) * 0.25
    # nahtlose Schleife: Ende in den Anfang überblenden
    f = int(0.25 * SR)
    m = n - f
    k = np.linspace(0, 1, f)
    y2 = y[:m].copy()
    y2[:f] = y[:f] * np.sqrt(k) + y[m:] * np.sqrt(1 - k)
    y = y2
    y = np.tanh(y / (np.max(np.abs(y)) + 1e-9) * 1.4) * 0.75
    save('flame', y)


def whiz():
    # Vorbeizischen einer Gewehrkugel: scharfer Überschallknall, kurzes Pfeifen mit Doppler
    n = int(0.45 * SR)
    b = np.zeros(n)
    k = int(0.004 * SR)
    b[:k] = np.linspace(1, -1, k) * 1.6
    b = hp(b, 600) if 'hp' in globals() else b
    b += bp(noise(n), 3500, 2.5) * env(n, 0.0005, 0.01) * 2.0
    f = glide(4200, 1300, n, 0.5)
    b += bp(noise(n), 3000, 1.2) * sine(f * 0.02) * 0 
    b += sine(f) * env(n, 0.002, 0.07) * 0.35
    b += bp(noise(n), 1800, 1.0) * env(n, 0.003, 0.09) * 1.2
    save('whiz', finish(b, 0.15, 0.8, maxlen=0.45))


for fn in [laser_charge, laser, rocket, rocket_hit, mg, flame, whiz]:
    fn()
print('fertig')
