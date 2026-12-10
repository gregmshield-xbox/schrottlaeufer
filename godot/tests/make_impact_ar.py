"""Treffer und Sturmgewehr aus den Vorlagen.
hit_0..2   – einzelne Einschläge aus tests/impact_vorlage.mp3
hit_h_0..2 – einzelne Einschläge aus tests/impact2_vorlage.mp3
ar_loop / ar_tail – Dauerfeuer des Sturmgewehrs aus tests/sturmgewehr_vorlage.mp3 (Schleife + letzter Schuss mit Nachhall)
gun_ar     – Einzelschuss (letzter Schuss der Aufnahme), falls nur ein Schuss fällt
Aufruf: python3 make_impact_ar.py <ausgabeordner>"""
import sys, os, subprocess, numpy as np, scipy.io.wavfile as wf, scipy.signal as ss
OUT = sys.argv[1]; SR = 44100
here = os.path.dirname(os.path.abspath(__file__))
def load(n):
    raw = subprocess.run(['ffmpeg', '-loglevel', 'error', '-i', os.path.join(here, n), '-ac', '1', '-ar', str(SR), '-f', 's16le', '-'], capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.int16).astype(float) / 32768
def onsets(x, rel=0.3, gap=0.035):
    w = int(0.003 * SR); e = np.sqrt(np.convolve(x ** 2, np.ones(w) / w, 'same'))
    pk, _ = ss.find_peaks(e, height=e.max() * rel, distance=int(gap * SR))
    out = []
    for p in pk:
        i = p
        while i > p - int(0.02 * SR) and e[i] > e[p] * 0.12:
            i -= 1
        out.append(max(0, i - int(0.002 * SR)))
    return out, e, pk
def save(n, y, peak):
    y = y / (np.max(np.abs(y)) + 1e-9) * peak
    wf.write(os.path.join(OUT, n + '.wav'), SR, (y * 32000).astype(np.int16))
def grab(x, a, b, fade=0.012):
    y = x[a:b].copy(); f = min(len(y) // 2, int(fade * SR))
    y[-f:] *= np.linspace(1, 0, f) ** 1.5
    return y
# --- Treffer: die drei kräftigsten Einschläge jeder Aufnahme, je bis kurz vor den nächsten ---
for src, name in [('impact_vorlage.mp3', 'hit_%d'), ('impact2_vorlage.mp3', 'hit_h_%d')]:
    x = load(src); on, e, pk = onsets(x)
    strength = [e[p] for p in pk]
    best = sorted(range(len(on)), key=lambda i: -strength[i])[:3]
    for k, i in enumerate(sorted(best)):
        a = on[i]
        b = on[i + 1] - int(0.002 * SR) if i + 1 < len(on) else a + int(0.35 * SR)
        b = max(b, a + int(0.06 * SR))
        b = min(b, a + int(0.18 * SR))
        save(name % k, grab(x, a, b), 0.85)
        print(name % k, round((b - a) / SR, 3), 's ab', round(a / SR, 3))
# --- Sturmgewehr ---
x = load('sturmgewehr_vorlage.mp3'); on, e, pk = onsets(x, 0.3, 0.05)
print('Sturmgewehr Schüsse', len(on), 'Abstand', round(float(np.mean(np.diff(on))) / SR, 4))
loop = x[on[1]:on[13]].copy()
xf = int(0.004 * SR)
loop[:xf] = loop[:xf] * np.linspace(0, 1, xf) + x[on[13]:on[13] + xf] * np.linspace(1, 0, xf)
last = x[on[-1]:].copy(); f = int(0.05 * SR); last[-f:] *= np.linspace(1, 0, f)
pkall = max(np.max(np.abs(loop)), np.max(np.abs(last)))
# Ende des Feuerstoßes: Ausklang des letzten Schusses ab 70 ms (der Knall selbst kam schon aus der Schleife)
tail = last[int(0.07 * SR):].copy(); fi = int(0.006 * SR); tail[:fi] *= np.linspace(0, 1, fi)
for n, y in [('ar_loop', loop), ('ar_tail', tail), ('gun_ar', last)]:
    wf.write(os.path.join(OUT, n + '.wav'), SR, (y / pkall * 0.9 * 32000).astype(np.int16))
print('Schleife', round(len(loop) / SR, 3), 's = 12 Schüsse')
