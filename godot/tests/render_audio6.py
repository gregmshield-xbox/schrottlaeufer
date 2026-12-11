"""Schrottläufer – realistischere Trefferklänge.
hit_0..2: Geschoss auf Panzerblech (Ernter, Drohnen)
hit_h_0..2: Treffer auf Körper (Läufer)
hurt: dich selbst trifft es (Körpertreffer, dumpf und nah)
bimp_0..3: Einschlag im Boden/Beton (bimp_3 mit Abpraller)
Aufruf: python3 render_audio6.py <ausgabeordner>"""
import sys, os
src = open(os.path.join(os.path.dirname(__file__), 'render_audio2.py')).read()
exec(src[:src.index("\ngun('gun_ar'")])   # nur die Bausteine, keine Klänge überschreiben
IRS = make_ir(SR, length=0.9, pre=0.006, dark=5000)   # kurzer, naher Raum

def click(n, f=5000, d=0.0006, g=1.0):
    return hp(noise(n), f * 0.4) * env(n, 0.00005, d) * g

def crackle(n, t0, t1, dens, f, q=1.5):
    """Körnige Splitter: viele winzige Impulse (Kies, Beton, Späne)."""
    x = np.zeros(n)
    a, b = int(t0 * SR), int(t1 * SR)
    k = int(dens * (t1 - t0))
    pos = rng.integers(a, b, k)
    for p in pos:
        x[p] += rng.uniform(-1, 1) * np.exp(-(p - a) / ((b - a) * 0.5))
    return bp(x, f, q) * 3

def armor(i):
    n = int(0.5 * SR)
    base = [2150, 2480, 1890][i]
    b = click(n, 6000, 0.0005, 2.2)                                   # Aufprall-Knack
    b += metal(n, base, partials=(1.0, 1.37, 1.79, 2.21, 2.93, 3.6), decay=0.09) * 0.9   # helles Blech-„Tang“
    b += metal(n, base * 0.31, partials=(1.0, 1.52, 2.4), decay=0.05) * 0.6               # dicke Platte
    b += sine(glide(260, 110, n, 0.5)) * env(n, 0.0005, 0.02) * 0.9                       # Wucht
    b += crackle(n, 0.002, 0.06, 900, 4200, 1.2) * 0.5                                    # Abplatzer
    save('hit_%d' % i, finish(b, 0.25, 0.62, ir=IRS, maxlen=0.45))

def flesh(name, i, peak, low=1.0):
    n = int(0.45 * SR)
    b = sine(glide(115 - i * 12, 48, n, 0.6)) * env(n, 0.001, 0.055) * 1.8 * low        # dumpfer Schlag
    b += lp(bp(noise(n), 900 + i * 150, 1.1), 2500) * env(n, 0.0005, 0.018) * 2.2         # klatschen
    b += bp(noise(n), 2600, 1.8) * env(n, 0.0003, 0.006) * 1.2                            # Stoff reißt
    b += lp(noise(n), 300) * env(n, 0.002, 0.08) * 1.0 * low                              # Körperresonanz
    save(name, finish(b, 0.12, peak, ir=IRS, maxlen=0.4))

def ground(i):
    n = int(0.9 * SR)
    b = click(n, 4500, 0.0007, 2.0)
    b += lp(noise(n), 420) * env(n, 0.001, 0.035) * 2.0                                   # Erde wird getroffen
    b += sine(glide(150, 55, n, 0.5)) * env(n, 0.001, 0.03) * 0.8
    b += bp(noise(n), [2200, 3100, 1700, 2600][i], 1.3) * env(n, 0.0005, 0.03) * 1.6       # Beton-Splitter
    b += crackle(n, 0.01, [0.25, 0.32, 0.2, 0.25][i], 300, [3000, 3800, 2400, 3300][i]) * 0.7   # Kies rieselt
    if i == 3:   # Abpraller: singender Pfiff, der sich entfernt
        m = int(0.55 * SR)
        t = np.arange(m) / SR
        f = glide(3400, 1900, m, 0.7) * (1 + 0.012 * np.sin(2 * np.pi * 38 * t))
        w = (sine(f) + 0.25 * sine(f * 2.01)) * env(m, 0.004, 0.16) * np.interp(t, [0, 0.03, 0.55], [0, 1, 0.2])
        place(b, 0.012, lp(w, 6000) * 0.55)
    save('bimp_%d' % i, finish(b, 0.3, 0.55, ir=IRS, maxlen=0.9))

for i in range(3):
    armor(i)
    flesh('hit_h_%d' % i, i, 0.6)
flesh('hurt', 0, 0.85, low=1.4)
for i in range(4):
    ground(i)
print('fertig')
