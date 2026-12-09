"""Schrottläufer – Klänge, zweite Fassung: voller, dunkler, bedrohlicher.

Gegenüber der ersten Fassung:
- bandbegrenzte Oszillatoren (additiv) statt harter Rechteck/Sägezahn -> kein Kratzen
- Rauschen immer gefiltert, Höhen über ~9 kHz sanft abgesenkt
- tiefes Bassfundament (Sub-Schlag), dunkler, langer Hall wie in Ruinen
- sanfter Begrenzer statt harter tanh-Verzerrung
Aufruf: python3 render_audio2.py <ausgabeordner>
"""
import numpy as np, scipy.signal as ss, scipy.io.wavfile as wf, subprocess, sys, os

OUT = sys.argv[1]
SR = 44100
rng = np.random.default_rng(11)


# ---------- Grundbausteine ----------
def T(d, sr=SR):
    return np.arange(int(d * sr)) / sr


def noise(n):
    return rng.standard_normal(n) * 0.35


def lp(x, f, sr=SR, order=2):
    b, a = ss.butter(order, min(f, sr * 0.45) / (sr / 2), 'low')
    return ss.lfilter(b, a, x)


def hp(x, f, sr=SR, order=2):
    b, a = ss.butter(order, f / (sr / 2), 'high')
    return ss.lfilter(b, a, x)


def bp(x, f, q=2.0, sr=SR):
    w = f / (sr / 2)
    bw = w / q
    lo, hi = max(1e-4, w - bw / 2), min(0.99, w + bw / 2)
    b, a = ss.butter(2, [lo, hi], 'band')
    return ss.lfilter(b, a, x)


def sweep_lp(x, f0, f1, sr=SR, blk=128):
    """Tiefpass mit gleitender Grenzfrequenz (exponentiell)."""
    y = np.zeros_like(x)
    zi = None
    n = len(x)
    for s in range(0, n, blk):
        f = f0 * (f1 / f0) ** (s / max(1, n))
        b, a = ss.butter(2, min(f, sr * 0.45) / (sr / 2), 'low')
        if zi is None:
            zi = ss.lfilter_zi(b, a) * 0
        y[s:s + blk], zi = ss.lfilter(b, a, x[s:s + blk], zi=zi)
    return y


def env(n, a, d, sr=SR, curve=4.0):
    """Anstieg a s, dann exponentieller Abfall über den Rest."""
    na = max(1, int(a * sr))
    e = np.ones(n)
    e[:na] = np.linspace(0, 1, na) ** 1.5
    k = np.arange(n - na) / sr
    e[na:] = np.exp(-k / max(1e-4, d) * 1.0) if curve else 1
    return e


def phase(freq, sr=SR):
    return np.cumsum(freq) / sr


def saw(freq, sr=SR, fmax=7000.0):
    """Bandbegrenzter Sägezahn (additiv)."""
    ph = phase(freq, sr)
    K = int(max(1, fmax // max(20.0, float(np.max(freq)))))
    y = np.zeros(len(ph))
    for k in range(1, K + 1):
        y += np.sin(2 * np.pi * k * ph) / k
    return y * 0.55


def sqr(freq, sr=SR, fmax=7000.0):
    ph = phase(freq, sr)
    K = int(max(1, fmax // max(20.0, float(np.max(freq)))))
    y = np.zeros(len(ph))
    for k in range(1, K + 1, 2):
        y += np.sin(2 * np.pi * k * ph) / k
    return y * 0.7


def sine(freq, sr=SR):
    return np.sin(2 * np.pi * phase(freq, sr))


def glide(f0, f1, n, curve=1.0):
    k = (np.arange(n) / max(1, n)) ** curve
    return f0 * (f1 / f0) ** k


def metal(n, base, partials=(1.0, 2.32, 3.87, 5.41, 7.13), decay=0.5, sr=SR):
    """Inharmonischer Metallklang (Glocke, Blech, Klirren)."""
    t = np.arange(n) / sr
    y = np.zeros(n)
    for i, p in enumerate(partials):
        y += np.sin(2 * np.pi * base * p * t + rng.uniform(0, 6)) * np.exp(-t / (decay / (1 + i * 0.6))) / (1 + i * 0.7)
    return y


# Hall: dunkle, dichte Raumantwort mit Vorverzögerung (Ruinen, Beton)
def make_ir(sr, length=2.4, pre=0.018, dark=3200):
    n = int(length * sr)
    t = np.arange(n) / sr
    x = rng.standard_normal(n) * np.exp(-t / (length / 5.5))
    x = lp(x, dark, sr, 1)
    # frühe Reflexionen
    for d, g in [(0.011, .5), (0.023, .35), (0.037, .3), (0.052, .22), (0.071, .18)]:
        i = int(d * sr)
        if i < n:
            x[i] += g * 3
    x = np.concatenate([np.zeros(int(pre * sr)), x])
    return x / np.sqrt(np.sum(x ** 2))


IR = make_ir(SR)


def finish(dry, wet_amt, peak, sr=SR, ir=None, tail=True, maxlen=None):
    """Hall dazumischen, Höhen sanft absenken, DC entfernen, weich begrenzen, auf Spitzenpegel bringen."""
    ir = IR if ir is None else ir
    y = np.concatenate([dry, np.zeros(len(ir) if tail else 0)])
    if wet_amt > 0:
        w = ss.fftconvolve(dry, ir)[:len(y)]
        y[:len(w)] += w * wet_amt
    y = lp(y, 9500, sr, 2)
    y = hp(y, 28, sr, 2)
    m = np.max(np.abs(y)) + 1e-9
    y = y / m
    y = np.tanh(y * 1.25) / np.tanh(1.25)  # sanfter Begrenzer
    y = y * peak
    thr = np.where(np.abs(y) > 0.004)[0]
    if len(thr):
        y = y[:min(len(y), thr[-1] + int(0.04 * sr))]
    if maxlen:
        y = y[:int(maxlen * sr)]
    f = min(len(y), int(0.12 * sr) if maxlen else int(0.03 * sr))
    y[-f:] *= np.linspace(1, 0, f) ** 2
    return y


def save(name, y, sr=SR):
    wf.write(os.path.join(OUT, name + '.wav'), sr, (np.clip(y, -1, 1) * 32000).astype(np.int16))


def place(buf, t, sig, g=1.0):
    i = int(t * SR)
    n = min(len(sig), len(buf) - i)
    if n > 0:
        buf[i:i + n] += sig[:n] * g


# ---------- Waffen ----------
def gun(name, body_f, body_d, sub_f, sub_d, click_f, crack, tail, wet, peak, extra=None):
    n = int(1.4 * SR)
    b = np.zeros(n)
    # Knall: kurzer, gefilterter Rauschstoß
    x = noise(n)
    tr = bp(x, click_f, 1.6) * env(n, 0.0005, 0.012) * 2.2
    # Körper: tiefer Rauschanteil mit schnell schließendem Filter
    body = sweep_lp(noise(n), body_f, 420) * env(n, 0.001, body_d) * 3.0
    # Mitten: der „Punch“, den auch Handy-Lautsprecher wiedergeben
    mid = bp(noise(n), 850, 1.2) * env(n, 0.001, body_d * 0.9) * 3.2
    mid += bp(noise(n), 1600, 1.5) * env(n, 0.0008, body_d * 0.5) * 1.6
    # Sub-Schlag mit Tonhöhenabfall, leicht gesättigt (Obertöne lassen ihn kleiner Lautsprecher hören)
    sub = sine(glide(sub_f, 38, n, 0.35)) * env(n, 0.002, sub_d)
    sub = np.tanh(sub * 2.6) * 0.75
    # Mündungsknacken
    ck = hp(noise(n), 2500) * env(n, 0.0003, 0.006) * crack
    # Nachhall-Grollen in den Ruinen
    tl = lp(noise(n), 420) * env(n, 0.03, tail) * 0.9
    b += tr + body + mid + sub + ck + tl
    if extra is not None:
        b += extra(n)
    save(name, finish(b, wet, peak, maxlen=0.4 + tail * 1.6))


gun('gun_ar', 2400, 0.07, 150, 0.12, 1800, 0.5, 0.35, 0.28, 0.92)
gun('gun_smg', 3000, 0.05, 175, 0.08, 2200, 0.5, 0.22, 0.22, 0.85)
gun('gun_sg', 1600, 0.16, 95, 0.25, 1200, 0.35, 0.6, 0.4, 0.97,
    extra=lambda n: lp(noise(n), 900) * env(n, 0.004, 0.22) * 2.0)
gun('gun_sn', 2800, 0.12, 110, 0.32, 1500, 0.7, 0.9, 0.55, 0.98,
    extra=lambda n: sine(glide(60, 30, n)) * env(n, 0.01, 0.5) * 0.8)
# Schuss eines anderen Läufers (weiter weg, dumpfer)
n = int(1.4 * SR)
b = sweep_lp(noise(n), 1300, 300) * env(n, 0.001, 0.09) * 3 + bp(noise(n), 800, 1.2) * env(n, 0.001, 0.07) * 2.5 + sine(glide(130, 36, n, 0.4)) * env(n, 0.002, 0.14) * 1.1 + lp(noise(n), 300) * env(n, 0.04, 0.5) * 0.9
save('npc_shot', finish(b, 0.6, 0.8, maxlen=1.4))


# ---------- Mechanik (Nachladen, Waffenwechsel) ----------
def clack(n, f, d=0.03, g=1.0, thunk=180):
    return (bp(noise(n), f, 3.5) * env(n, 0.0004, d) * 2.5 + np.tanh(sine(glide(thunk * 1.6, thunk, n)) * 2) * env(n, 0.001, d * 1.2) * 0.4) * g


def mech(name, events, dur, peak, wet=0.12):
    n = int(dur * SR)
    b = np.zeros(n)
    for t, f, d, g, th in events:
        place(b, t, clack(int(0.25 * SR), f, d, g, th))
    save(name, finish(b, wet, peak, maxlen=dur + 0.25))


mech('mech_pump', [(0, 900, 0.04, 1, 140), (0.05, 1700, 0.02, .6, 220), (0.14, 1300, 0.035, 1, 160), (0.19, 2100, 0.018, .5, 260)], 0.5, 0.7)
mech('mech_bolt', [(0, 1900, 0.02, .9, 240), (0.05, 1100, 0.03, .8, 170), (0.2, 1500, 0.03, 1, 190), (0.24, 2300, 0.015, .5, 300)], 0.5, 0.68)
mech('reload_a', [(0, 1200, 0.035, 1, 150), (0.04, 2000, 0.015, .5, 240)], 0.3, 0.62)
mech('reload_b', [(0, 1600, 0.03, 1, 190), (0.06, 900, 0.04, .8, 120)], 0.3, 0.66)
mech('swap', [(0, 700, 0.06, .8, 110), (0.09, 1500, 0.025, 1, 200)], 0.4, 0.55)
mech('empty', [(0, 2200, 0.012, 1, 320)], 0.1, 0.5, wet=0.05)


# ---------- Ernter ----------
def enemy_w():
    # Kanone des Läufers: tiefer Stoß, Metallklang, absinkender Servo
    n = int(1.6 * SR)
    b = sweep_lp(noise(n), 1400, 120) * env(n, 0.001, 0.12) * 3
    b += sine(glide(95, 30, n, 0.4)) * env(n, 0.002, 0.3) * 1.6
    b += lp(saw(glide(140, 55, n, 0.6)), 900) * env(n, 0.003, 0.18) * 0.9
    b += metal(n, 173, decay=0.45) * 0.55
    b += bp(noise(n), 700, 1.3) * env(n, 0.001, 0.09) * 4.0
    b += np.tanh(lp(saw(glide(280, 110, n, 0.6)), 1800) * 2) * env(n, 0.002, 0.12) * 0.7
    b += lp(noise(n), 260) * env(n, 0.05, 0.6) * 0.8
    save('enemy_w', finish(b, 0.5, 0.95, maxlen=1.6))


def enemy_d():
    # Energieschuss der Drohne: tiefes Zischen nach unten, elektrisches Knistern
    n = int(1.2 * SR)
    f = glide(420, 70, n, 0.5)
    b = lp(saw(f) + saw(f * 1.012), 1800) * env(n, 0.002, 0.16) * 0.9
    b += sine(glide(160, 40, n, 0.4)) * env(n, 0.002, 0.18) * 1.2
    crk = bp(noise(n), 1400, 2) * env(n, 0.001, 0.05)
    crk *= (rng.random(n) < 0.08) * 3 + 0.3
    b += lp(crk, 4000) * 0.8
    b += bp(noise(n), 900, 1.3) * env(n, 0.001, 0.07) * 1.8
    b += lp(noise(n), 350) * env(n, 0.04, 0.4) * 0.5
    save('enemy_d', finish(b, 0.45, 0.88, maxlen=1.3))


def alert():
    # Alarm der Maschinen: tiefes, verstimmtes Horn, fallende kleine Sekunde, Radarton darüber
    n = int(1.4 * SR)
    b = np.zeros(n)
    for t0, fr, d in [(0.0, 110.0, 0.32), (0.3, 103.8, 0.6)]:
        m = int(d * SR)
        f = np.full(m, fr)
        s = sum(saw(f * 2 ** (c / 1200)) for c in (-9, 0, 8)) / 3
        s = sweep_lp(s, 2600, 1100) * env(m, 0.015, d * 0.9)
        s = np.tanh(s * 1.8)
        s += sine(f / 2) * env(m, 0.02, d) * 0.35
        place(b, t0, s, 1.0)
    ping = sine(np.full(int(0.5 * SR), 880.0)) * env(int(0.5 * SR), 0.003, 0.12) * 0.6
    place(b, 0.0, ping)
    # Mittenlage: zweite Stimme eine Oktave höher, damit der Alarm auch auf dem Handy durchdringt
    for t0, fr, d in [(0.0, 220.0, 0.3), (0.3, 207.6, 0.55)]:
        m = int(d * SR)
        v = np.tanh(lp(saw(np.full(m, fr)), 2400) * 2.2) * env(m, 0.01, d * 0.8)
        place(b, t0, v, 0.55)
    save('alert', finish(b, 0.55, 0.85, maxlen=1.8))


def hum():
    # Drohnen-Summen: tiefes Rotorbrummen, 2 s nahtlose Schleife
    n = SR * 2
    t = np.arange(n) / SR
    f = 78 + 3 * np.sin(2 * np.pi * 1.0 * t)
    s = saw(f) + 0.8 * saw(np.full(n, 79.5)) + 0.5 * sine(np.full(n, 39.0))
    am = 0.75 + 0.25 * np.sin(2 * np.pi * 23 * t)  # Rotorschlag (ganzzahlig -> nahtlos)
    s = lp(np.concatenate([s, s]), 600)[n:] * np.concatenate([am])
    whine = sine(np.full(n, 1170.0)) * 0.03
    y = s * 0.5 + whine
    y = y / np.max(np.abs(y)) * 0.55
    save('hum', y)


def boom():
    # Explosion: tiefer Druck, Grollen, Trümmer
    n = int(3.0 * SR)
    b = sweep_lp(noise(n), 3000, 60) * env(n, 0.002, 0.45) * 3.5
    b += sine(glide(70, 22, n, 0.3)) * env(n, 0.003, 0.7) * 2.2
    deb = bp(noise(n), 2200, 1.5) * env(n, 0.05, 0.35)
    deb *= (rng.random(n) < 0.02) * 4 + 0.15
    b += lp(deb, 5000) * 0.8
    b += lp(noise(n), 160) * env(n, 0.1, 1.2) * 1.4
    b += bp(noise(n), 500, 1.0) * env(n, 0.003, 0.3) * 2.5
    save('boom', finish(b, 0.65, 0.98, maxlen=3.2))


def impact():
    # Titel-Einschlag: tiefer, kinoartiger Schlag mit Blechhorn
    n = int(3.4 * SR)
    b = sine(glide(55, 24, n, 0.4)) * env(n, 0.003, 1.1) * 2.2
    b += sweep_lp(noise(n), 2200, 50) * env(n, 0.002, 0.6) * 2
    f = np.full(n, 55.0)
    horn = sum(saw(f * 2 ** (c / 1200)) for c in (-7, 0, 6, 1200)) / 4
    b += sweep_lp(horn, 900, 200) * env(n, 0.08, 1.4) * 1.1
    b += metal(n, 61, decay=1.4) * 0.25
    save('impact', finish(b, 0.8, 0.98))


def fog():
    # Nebel: tiefes Wehen, ferner Glockenschlag
    n = int(4.2 * SR)
    t = np.arange(n) / SR
    x = noise(n)
    fr = np.interp(t, [0, 1.6, 3.4, 4.2], [180, 900, 160, 140])
    y = np.zeros(n)
    blk = 256
    zi = np.zeros(2)
    for s in range(0, n, blk):
        b_, a_ = ss.butter(2, fr[s] / (SR / 2), 'low')
        y[s:s + blk], zi = ss.lfilter(b_, a_, x[s:s + blk], zi=zi)
    g = np.interp(t, [0, 1.4, 4.2], [0, 1, 0]) ** 1.5
    b = y * g * 2.2 + sine(np.full(n, 41.0)) * g * 0.5
    bell = metal(int(3 * SR), 220, partials=(1, 2.0, 2.76, 4.07, 5.4), decay=1.6) * 0.5
    place(b, 1.0, bell)
    save('fog', finish(b, 0.9, 0.85))


def breath():
    n = int(1.0 * SR)
    b = np.zeros(n)
    for t0, d, f, g in [(0, 0.38, 650, 1.0), (0.42, 0.32, 480, 0.7)]:
        m = int(d * SR)
        e = np.sin(np.pi * np.arange(m) / m) ** 1.5
        place(b, t0, bp(noise(m), f, 1.2) * e * 2 * g)
    save('breath', finish(lp(b, 2500), 0.08, 0.5, maxlen=1.0))


def hurt():
    n = int(0.6 * SR)
    b = sine(glide(120, 45, n, 0.5)) * env(n, 0.002, 0.14) * 1.6
    b += sweep_lp(noise(n), 900, 120) * env(n, 0.001, 0.08) * 2
    b += bp(noise(n), 600, 1.2) * env(n, 0.001, 0.06) * 1.5
    save('hurt', finish(b, 0.15, 0.85, maxlen=0.7))


def heal():
    # warmer, tiefer Akkord (Moll mit großer None) statt heller Pieptöne
    n = int(1.6 * SR)
    b = np.zeros(n)
    for i, fr in enumerate([196.0, 233.1, 293.7, 440.0]):
        m = int(1.2 * SR)
        s = (sine(np.full(m, fr)) + 0.3 * sine(np.full(m, fr * 2)) + 0.15 * lp(saw(np.full(m, fr)), 1200)) * env(m, 0.04, 0.5)
        place(b, i * 0.07, s * 0.5)
    save('heal', finish(b, 0.6, 0.6, maxlen=2.0))


def loot():
    # Metallisches Klirren beim Aufheben, kurz und satt
    n = int(0.9 * SR)
    b = metal(n, 520, decay=0.25) * 0.6
    place(b, 0.07, metal(int(0.8 * SR), 780, decay=0.22) * 0.45)
    b += clack(n, 1100, 0.03, 0.8, 160)
    save('loot', finish(b, 0.35, 0.62, maxlen=1.0))


def beep():
    n = int(0.4 * SR)
    b = sine(np.full(n, 660.0)) * env(n, 0.004, 0.09) + 0.3 * sine(np.full(n, 330.0)) * env(n, 0.004, 0.12)
    save('beep', finish(b, 0.4, 0.45, maxlen=0.8))


def win():
    # Entkommen: dunkler, aufsteigender Bläserakkord
    n = int(2.6 * SR)
    b = np.zeros(n)
    for i, fr in enumerate([98.0, 146.8, 196.0, 233.1, 293.7]):
        m = int(2.0 * SR)
        f = np.full(m, fr)
        s = sum(saw(f * 2 ** (c / 1200)) for c in (-6, 5)) / 2
        s = sweep_lp(s, 400, 1500) * np.interp(np.arange(m) / SR, [0, 0.4, 2.0], [0, 1, 0])
        place(b, i * 0.1, s * 0.45)
    save('win', finish(b, 0.7, 0.75))


def hits():
    # Treffermarker: dumpfes, kurzes Klopfen auf Metall statt hellem Zirpen
    for i in range(3):
        n = int(0.35 * SR)
        base = 900 + i * 140
        b = metal(n, base, partials=(1.0, 1.73, 2.41), decay=0.05) * 0.7
        b += sine(glide(220, 120, n)) * env(n, 0.001, 0.03) * 0.8
        b += bp(noise(n), 2400, 2) * env(n, 0.0004, 0.006) * 0.8
        save('hit_%d' % i, finish(b, 0.15, 0.55, maxlen=0.35))


for fn in [enemy_w, enemy_d, alert, hum, boom, impact, fog, breath, hurt, heal, loot, beep, win, hits]:
    fn()


# ---------- Menümusik: dunkles Ambient, 70 BPM, d-Moll, nahtlos ----------
MSR = 32000
bpm = 64
beat = 60 / bpm
L = beat * 4 * 16           # 16 Takte
N = int((L + 6) * MSR)
mus = np.zeros(N)
wet = np.zeros(N)
tt = np.arange(N) / MSR


def m_sine(f):
    return np.sin(2 * np.pi * np.cumsum(f) / MSR)


def m_saw(f, fmax=3500.0):
    ph = np.cumsum(f) / MSR
    K = int(max(1, fmax // float(np.max(f))))
    y = np.zeros(len(ph))
    for k in range(1, K + 1):
        y += np.sin(2 * np.pi * k * ph) / k
    return y * 0.55


def m_lp(x, f, order=2):
    b, a = ss.butter(order, f / (MSR / 2), 'low')
    return ss.lfilter(b, a, x)


def m_put(t, sig, g, rev):
    i = int(t * MSR)
    n = min(len(sig), N - i)
    mus[i:i + n] += sig[:n] * g
    wet[i:i + n] += sig[:n] * g * rev


def mtof(n):
    return 440 * 2 ** ((n - 69) / 12)


# Bordun: tiefes D mit Schwebung, langsam atmender Filter
drone = m_saw(np.full(N, mtof(26))) + m_saw(np.full(N, mtof(26) * 1.004)) + 0.6 * m_sine(np.full(N, mtof(14)))
lfo = 0.5 + 0.5 * np.sin(2 * np.pi * tt / (L / 2))
blk = 512
dr = np.zeros(N)
zi = np.zeros(2)
for s in range(0, N, blk):
    b_, a_ = ss.butter(2, (150 + 350 * lfo[s]) / (MSR / 2), 'low')
    dr[s:s + blk], zi = ss.lfilter(b_, a_, drone[s:s + blk], zi=zi)
m_put(0, dr, 0.32, 0.4)
# Akkordflächen: d-Moll, B-Dur, g-Moll, A-Dur (dunkel, tief)
CH = [[50, 53, 57], [46, 50, 53], [43, 46, 50], [45, 49, 52]]
bar = beat * 4
for k in range(8):
    ch = CH[k % 4]
    d = bar * 2
    m = int((d + 1.5) * MSR)
    s = np.zeros(m)
    for nn in ch:
        f = np.full(m, mtof(nn - 12))
        for c in (-7, 7):
            s += m_saw(f * 2 ** (c / 1200), 1800)
    s = m_lp(s, 700) * np.interp(np.arange(m) / MSR, [0, d * 0.4, d, d + 1.5], [0, 1, 0.7, 0])
    m_put(k * d, s, 0.06, 0.7)
# Herzschlag-Puls: tiefe Trommel auf 1 und 2-und
for b_i in range(16):
    for off, v in [(0, 1.0), (beat * 1.5, 0.6)]:
        t0 = b_i * bar + off
        m = int(0.7 * MSR)
        k = np.arange(m) / MSR
        f = 62 * (32 / 62) ** np.minimum(1, k / 0.25)
        s = m_sine(f) * np.exp(-k / 0.22)
        s += m_lp(rng.standard_normal(m) * np.exp(-k / 0.02), 900) * 0.3
        m_put(t0, s, 0.55 * v * (0.5 if b_i < 2 else 1.0), 0.25)
# fernes metallisches Klirren (Schrott), unregelmäßig
for t0 in [bar * 2.6, bar * 5.3, bar * 9.1, bar * 12.7, bar * 14.4]:
    m = int(2.5 * MSR)
    k = np.arange(m) / MSR
    base = rng.uniform(140, 260)
    s = sum(np.sin(2 * np.pi * base * p * k + rng.uniform(0, 6)) * np.exp(-k / (1.3 / (1 + i * 0.5))) / (1 + i)
            for i, p in enumerate((1, 2.41, 3.77, 5.93)))
    m_put(t0, s, 0.05, 1.0)
# tiefe Bläserrufe in der zweiten Hälfte
for t0, nn in [(bar * 8, 38), (bar * 12, 36), (bar * 14, 33)]:
    m = int(bar * 2 * MSR)
    f = np.full(m, mtof(nn))
    s = sum(m_saw(f * 2 ** (c / 1200), 2000) for c in (-5, 0, 6)) / 3
    env_ = np.interp(np.arange(m) / MSR, [0, bar * 0.6, bar * 1.5, bar * 2], [0, 1, 0.8, 0])
    s = m_lp(s, 900) * env_
    m_put(t0, s, 0.1, 0.8)
# leise Klavier-ähnliche Töne (Sinus-Teiltöne), Motiv in Moll
motif = [62, 65, 64, 60, 62, 57]
for i in range(16):
    if i % 2 == 1 and i >= 4:
        t0 = i * bar + beat * 2
        nn = motif[(i // 2) % len(motif)] + 12
        m = int(3 * MSR)
        k = np.arange(m) / MSR
        f = mtof(nn)
        s = (np.sin(2 * np.pi * f * k) + 0.4 * np.sin(2 * np.pi * f * 2 * k) * np.exp(-k / 0.4) + 0.15 * np.sin(2 * np.pi * f * 3.01 * k) * np.exp(-k / 0.2)) * np.exp(-k / 1.1)
        s *= np.minimum(1, k / 0.004)
        m_put(t0, s, 0.06, 0.9)
IRm = make_ir(MSR, 3.5, 0.03, 2500)
w = ss.fftconvolve(wet, IRm)[:N] * 0.5
y = mus + w
Ls = int(L * MSR)
loop = y[:Ls].copy()
loop[:N - Ls] += y[Ls:N]
loop = loop - np.mean(loop)
loop = loop / np.max(np.abs(loop)) * 0.9
loop = np.tanh(loop * 1.2) / np.tanh(1.2) * 0.88
tmp = os.path.join(OUT, '_music.wav')
wf.write(tmp, MSR, (loop * 30000).astype(np.int16))
subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', tmp, '-c:a', 'libvorbis', '-q:a', '5', os.path.join(OUT, 'music.ogg')], check=True)
os.remove(tmp)
print('fertig')
