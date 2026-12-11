"""Schrottläufer – Klänge nach Vorbild (neu erzeugt, keine Aufnahmen übernommen):
reload_a / reload_b: Nachladen wie bei einem Sturmgewehr (Magazin raus / Magazin rein + Durchladen)
mg: Ernter-MG im Stil einer AK-47 (harter Knall, Bass-Druck, Echo im Freien)
hit_0..2, hit_h_0..2, hurt: wuchtiger Körpertreffer (dumpfer Schlag + Klatschen)
Aufruf: python3 render_audio7.py <ausgabeordner>"""
import sys, os
src = open(os.path.join(os.path.dirname(__file__), 'render_audio2.py')).read()
exec(src[:src.index("\ngun('gun_ar'")])   # nur die Bausteine, keine Klänge überschreiben
IRS = make_ir(SR, length=0.7, pre=0.004, dark=6000)

def modes(n, fr, dec, gains):
    """Gedämpfte Eigenschwingungen eines Metallteils."""
    t = np.arange(n) / SR
    y = np.zeros(n)
    for f, d, g in zip(fr, dec, gains):
        y += np.sin(2 * np.pi * f * t + rng.uniform(0, 6)) * np.exp(-t / d) * g
    return y

def tick(n, hard=1.0, f0=2600, body=320, ring=0.03):
    """Metallklick: Anschlag + Eigenschwingungen + Gehäuse."""
    b = hp(noise(n), 1500) * env(n, 0.00003, 0.0012) * 3.5 * hard
    fr = [f0, f0 * 1.47, f0 * 2.13, f0 * 2.9, f0 * 3.7]
    b += modes(n, fr, [ring, ring * .7, ring * .5, ring * .35, ring * .25], [.5, .45, .35, .25, .18]) * hard
    b += modes(n, [body, body * 1.6], [0.025, 0.015], [.7, .35]) * hard
    return b

def scrape(n, f=3000, dur=0.12, g=1.0):
    """Metall gleitet auf Metall: raues Reiben mit Stottern."""
    m = int(dur * SR)
    x = bp(noise(m), f, 1.4) + bp(noise(m), f * 0.45, 1.2) * 0.6
    t = np.arange(m) / SR
    am = np.interp(t, [0, dur * 0.15, dur * 0.85, dur], [0, 1, .8, 0]) * (0.6 + 0.4 * (rng.random(m) < 0.25))
    y = np.zeros(n); y[:m] = lp(x * am, 7000) * 1.6 * g
    return y

def reload_a():
    n = int(0.9 * SR)
    b = np.zeros(n)
    place(b, 0.00, tick(int(.2*SR), .55, 4200, 500, .012))          # Magazinhalter drücken
    place(b, 0.03, scrape(int(.3*SR), 2600, .14, 1.0))               # Magazin rutscht heraus
    place(b, 0.16, tick(int(.3*SR), .7, 1700, 260, .035))            # Magazin frei, klappert
    place(b, 0.20, tick(int(.2*SR), .35, 2300, 300, .02))
    place(b, 0.30, lp(noise(int(.25*SR)), 900) * env(int(.25*SR), .02, .06) * .6)   # Hand/Stoff
    save('reload_a', finish(b, 0.14, 0.72, ir=IRS, maxlen=0.95))

def reload_b():
    n = int(1.3 * SR)
    b = np.zeros(n)
    place(b, 0.00, scrape(int(.3*SR), 2400, .10, .9))                # neues Magazin gleitet hinein
    place(b, 0.10, tick(int(.3*SR), 1.2, 1500, 210, .05))            # rastet ein: satter „Klack“
    place(b, 0.112, tick(int(.2*SR), .6, 3300, 380, .02))
    # Durchladen: Hebel zurück (Federrasseln) ...
    place(b, 0.42, tick(int(.2*SR), .5, 3000, 340, .015))
    sp = scrape(int(.3*SR), 3600, .11, .8)
    t = np.arange(len(sp)) / SR
    sp += modes(len(sp), [880, 1320], [.08, .05], [.12, .08]) * np.interp(t, [0, .11, .3], [0, 1, 0])  # Feder
    place(b, 0.43, sp)
    place(b, 0.55, tick(int(.2*SR), .7, 2000, 260, .02))            # Anschlag hinten
    # ... und nach vorn schnellen lassen: harter „Tschak“
    place(b, 0.66, scrape(int(.1*SR), 3000, .03, .7))
    place(b, 0.69, tick(int(.4*SR), 1.6, 1250, 180, .07))
    place(b, 0.695, tick(int(.3*SR), .9, 2850, 420, .035))
    save('reload_b', finish(b, 0.16, 0.8, ir=IRS, maxlen=1.35))

def mg():
    n = int(0.9 * SR)
    x = noise(n)
    crack = hp(x, 900) * env(n, 0.00005, 0.0025) * 7.0                       # Überschallknall
    blast = sweep_lp(x, 5500, 700) * env(n, 0.0002, 0.022) * 5.5              # Mündungsknall „Pak“
    mid = bp(x, 520, 1.0) * env(n, 0.0003, 0.035) * 4.0                       # mittiger Druck
    bass = sine(glide(110, 42, n, 0.35)) * env(n, 0.0008, 0.05) * 3.0         # Bauchschlag
    act = np.zeros(n); place(act, 0.012, tick(int(.1*SR), .45, 2400, 300, .012))  # Verschluss
    dry = np.tanh((crack + blast + mid + bass) * 1.6) + act
    # Echo von Häusern/Wald im Freien
    ech = np.zeros(n)
    for d, g, f in [(0.11, .32, 2500), (0.19, .22, 1800), (0.31, .14, 1200), (0.46, .08, 900)]:
        place(ech, d, lp(dry, f) * g)
    tail = lp(noise(n), 500) * env(n, 0.01, 0.22) * 0.5
    save('mg', finish(dry + ech + tail, 0.18, 0.95, maxlen=0.9))

def body(name, i, peak, weight=1.0):
    n = int(0.45 * SR)
    x = noise(n)
    thud = sine(glide(135 - i * 15, 45, n, 0.45)) * env(n, 0.0006, 0.07) * 3.0 * weight
    punch = lp(x, 260) * env(n, 0.0008, 0.05) * 3.5 * weight
    slap = bp(x, 1300 + i * 250, 0.9) * env(n, 0.0002, 0.012) * 4.0               # Klatschen
    smack = hp(x, 2500) * env(n, 0.00005, 0.0025) * 2.5                           # Anschlag
    crunch = bp(x, 3200, 2.5) * env(n, 0.001, 0.02) * (rng.random(n) < .2) * 2.0   # Stoff/Knirschen
    y = np.tanh((thud + punch + slap + smack + crunch) * 1.4)                      # gepresst wie aufgenommen
    save(name, finish(y, 0.1, peak, ir=IRS, maxlen=0.45))

reload_a(); reload_b(); mg()
for i in range(3):
    body('hit_%d' % i, i, 0.72)
    body('hit_h_%d' % i, (i + 1) % 3, 0.75, 1.1)
body('hurt', 1, 0.9, 1.35)
print('fertig')
