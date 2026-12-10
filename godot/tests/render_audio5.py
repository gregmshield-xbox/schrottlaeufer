"""Schrottläufer – Sirene, fallende Bombe, Atomexplosion.
Aufruf: python3 render_audio5.py <ausgabeordner>"""
import sys, os
src = open(os.path.join(os.path.dirname(__file__), 'render_audio2.py')).read()
exec(src[:src.index('# ---------- Waffen ----------')])


def siren():
    # Luftschutzsirene: an- und abschwellender Heulton (4 s)
    n = int(4.0 * SR)
    t = np.arange(n) / SR
    f = 260 + 330 * (0.5 - 0.5 * np.cos(2 * np.pi * t / 4.0))
    ph = 2 * np.pi * np.cumsum(f) / SR
    tone = np.sin(ph) + 0.45 * np.sin(2 * ph) + 0.25 * np.sin(3 * ph) + 0.12 * np.sin(5 * ph)
    tone = lp(tone, 2500)
    am = np.minimum(1, t / 0.4) * np.minimum(1, (4.0 - t) / 0.6)
    save('siren', finish(np.tanh(tone * 1.4) * am * 0.8, 0.6, 0.85, maxlen=4.2))


def nuke_fall():
    # Pfeifen der fallenden Bombe: hoch nach tief, wird lauter (2,6 s)
    n = int(2.6 * SR)
    t = np.arange(n) / SR
    f = glide(2400, 380, n, 1.2)
    w = sine(f) + 0.3 * sine(f * 2.01)
    w += bp(noise(n), 1800, 1.0) * 0.4
    am = (t / 2.6) ** 1.6
    save('nuke_fall', finish(w * am * 0.9, 0.3, 0.8, maxlen=2.7))


def nuke():
    # Atomexplosion: Knall, gewaltiger Druckstoß, langes Grollen und Nachrollen (7 s)
    n = int(7.0 * SR)
    b = bp(noise(n), 1500, 1.0) * env(n, 0.0005, 0.05) * 5
    b += sweep_lp(noise(n), 5000, 40) * env(n, 0.001, 1.2) * 5.0
    b += np.tanh(sine(glide(60, 18, n, 0.6)) * 3) * env(n, 0.003, 2.6) * 2.4
    rum = lp(noise(n), 90) * env(n, 0.2, 4.5) * 3.0
    rum += lp(noise(n), 200) * env(n, 0.6, 3.5) * 1.4
    b += rum
    deb = bp(noise(n), 2200, 1.4) * env(n, 0.3, 1.5)
    deb *= (rng.random(n) < 0.01) * 4 + 0.15
    b += lp(deb, 5000) * 0.7
    save('nuke', finish(b, 0.8, 0.99, maxlen=7.2))


for fn in [siren, nuke_fall, nuke]:
    fn()
print('fertig')
