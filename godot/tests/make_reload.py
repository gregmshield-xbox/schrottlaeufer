"""Nachladeklang aus der Vorlage (tests/reload_vorlage.mp3) für jede Waffe passend zur Nachladezeit.
Die einzelnen Geräusche bleiben unverändert, nur die Pausen dazwischen werden gekürzt.
Aufruf: python3 make_reload.py <ausgabeordner>"""
import sys, os, subprocess, numpy as np, scipy.io.wavfile as wf
OUT = sys.argv[1]; SR = 44100
here = os.path.dirname(os.path.abspath(__file__))
tmp = '/tmp/_rl.wav'
subprocess.run(['ffmpeg', '-loglevel', 'error', '-y', '-i', os.path.join(here, 'reload_vorlage.mp3'), '-ac', '1', '-ar', str(SR), tmp], check=True)
_, x = wf.read(tmp); x = x.astype(float) / 32768
ON = [0.57, 0.90, 1.28, 1.39, 1.85, 2.20, 2.52, 2.97]   # Anfänge der einzelnen Geräusche
END = 3.22
REL = {"rf": 2.0, "ar": 1.8, "smg": 1.5, "sg": 2.4, "sn": 2.6}
for wid, rel in REL.items():
    k = min(1.0, (rel - 0.15) / (ON[-1] - ON[0]))
    n = int((0.05 + (ON[-1] - ON[0]) * k + (END - ON[-1]) + 0.1) * SR)
    y = np.zeros(n)
    for i, a in enumerate(ON):
        b = ON[i + 1] if i + 1 < len(ON) else END
        keep = (b - a) * k if i + 1 < len(ON) else (b - a)
        keep = max(keep, min(b - a, 0.06))
        p = x[int((a - 0.012) * SR):int((a + keep) * SR)].copy()
        f = min(len(p), int(0.025 * SR))
        p[-f:] *= np.linspace(1, 0, f)
        p[:int(0.004 * SR)] *= np.linspace(0, 1, int(0.004 * SR))
        s = int((0.05 + (a - ON[0]) * k) * SR)
        y[s:s + len(p)] += p[:max(0, n - s)]
    y = y / (np.max(np.abs(y)) + 1e-9) * 0.85
    wf.write(os.path.join(OUT, 'reload_%s.wav' % wid), SR, (y * 32000).astype(np.int16))
    print(wid, round(len(y) / SR, 2), 's, letztes Geräusch bei', round(0.05 + (ON[-1] - ON[0]) * k, 2))
