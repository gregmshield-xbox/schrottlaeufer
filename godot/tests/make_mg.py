"""Ernter-MG aus der Vorlage (tests/mg_vorlage.mp3): 9 Schüsse im Abstand von 0,09 s.
Einzelschüsse mg_0..3: Anschlag aus verschiedenen Schüssen der Salve + natürlicher Nachhall des letzten Schusses.
Aufruf: python3 make_mg.py <ausgabeordner>"""
import sys, os, subprocess, numpy as np, scipy.io.wavfile as wf, scipy.signal as ss
OUT = sys.argv[1]; SR = 44100
here = os.path.dirname(os.path.abspath(__file__))
subprocess.run(['ffmpeg', '-loglevel', 'error', '-y', '-i', os.path.join(here, 'mg_vorlage.mp3'), '-ac', '1', '-ar', str(SR), '/tmp/_mg.wav'], check=True)
_, x = wf.read('/tmp/_mg.wav'); x = x.astype(float) / 32768
w = int(0.003 * SR); e = np.sqrt(np.convolve(x ** 2, np.ones(w) / w, 'same'))
pk, _ = ss.find_peaks(e, height=e.max() * 0.35, distance=int(0.04 * SR))
# genauer Anfang jedes Schusses: erster Punkt vor der Spitze über 10 % der Spitze
on = []
for p in pk:
    i = p
    while i > p - int(0.02 * SR) and e[i] > e[p] * 0.1:
        i -= 1
    on.append(i - int(0.002 * SR))
last = x[on[-1]:]
CUT = int(0.08 * SR); XF = int(0.012 * SR)
for k, src in enumerate([on[-1], on[2], on[4], on[6]]):
    y = last.copy()
    if src != on[-1]:
        a = x[src:src + CUT + XF].copy()
        fade = np.linspace(1, 0, XF)
        y[:CUT] = a[:CUT]
        y[CUT:CUT + XF] = a[CUT:CUT + XF] * fade + last[CUT:CUT + XF] * (1 - fade)
    f = int(0.05 * SR); y[-f:] *= np.linspace(1, 0, f)
    y = y / (np.max(np.abs(y)) + 1e-9) * 0.92
    wf.write(os.path.join(OUT, 'mg_%d.wav' % k), SR, (y * 32000).astype(np.int16))
print('Schüsse', len(on), 'Einzelschuss', round(len(last) / SR, 2), 's')

# Dauerfeuer wie in der Aufnahme: Schleife über 6 Schüsse (genau auf Schussanfängen geschnitten)
# und das Ende (letzter Schuss mit Nachhall) für das Ende des Feuerstoßes.
loop = x[on[1]:on[7]].copy()
xf = int(0.004 * SR)   # weicher Übergang an der Nahtstelle
loop[:xf] = loop[:xf] * np.linspace(0, 1, xf) + x[on[7]:on[7] + xf] * np.linspace(1, 0, xf)
pk_all = max(np.max(np.abs(loop)), np.max(np.abs(last)))
wf.write(os.path.join(OUT, 'mg_loop.wav'), SR, (loop / pk_all * 0.92 * 32000).astype(np.int16))
tail = last.copy(); f = int(0.05 * SR); tail[-f:] *= np.linspace(1, 0, f)
wf.write(os.path.join(OUT, 'mg_tail.wav'), SR, (tail / pk_all * 0.92 * 32000).astype(np.int16))
print('Schleife', round(len(loop) / SR, 3), 's =', 6, 'Schüsse')
