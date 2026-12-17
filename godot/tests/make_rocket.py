"""Raketenwerfer aus Gregs Aufnahme tests/rocket_vorlage.mp3 (geschickt im Projekt-Chat, 17.12.).
gun_rl – Abschuss mit Zischen, Stille vorn abgeschnitten, dazu ein kurzer dunkler Nachhall für mehr Wucht.
Die Aufnahme hat nur 8 kHz; sie wird auf 44,1 kHz gebracht.
Aufruf: python3 make_rocket.py <ausgabeordner>"""
import sys, os, subprocess, numpy as np, scipy.io.wavfile as wf, scipy.signal as ss
OUT = sys.argv[1]; SR = 44100
here = os.path.dirname(os.path.abspath(__file__))
raw = subprocess.run(['ffmpeg', '-loglevel', 'error', '-i', os.path.join(here, 'rocket_vorlage.mp3'), '-ac', '1', '-ar', str(SR), '-f', 's16le', '-'], capture_output=True, check=True).stdout
x = np.frombuffer(raw, np.int16).astype(float) / 32768
lim = 10 ** (-45 / 20)
a = max(0, int(np.argmax(np.abs(x) > lim)) - int(0.002 * SR))
idx = np.nonzero(np.abs(x) > 10 ** (-60 / 20))[0]
x = x[a:min(len(x), int(idx[-1]) + int(0.02 * SR))]
rng = np.random.default_rng(7)
L = int(1.2 * SR); t = np.arange(L) / SR
ir = rng.standard_normal(L) * np.exp(-t / 0.35)
b, aa = ss.butter(2, 380 / (SR / 2)); ir = ss.lfilter(b, aa, ir); ir /= np.sqrt(np.sum(ir ** 2))
wet = ss.fftconvolve(x, ir)
y = np.zeros(len(wet)); y[:len(x)] += x
y += wet * 0.4
f = int(0.3 * SR); y[-f:] *= np.linspace(1, 0, f) ** 2
y = y / (np.max(np.abs(y)) + 1e-9) * 0.95
wf.write(os.path.join(OUT, 'gun_rl.wav'), SR, (y * 32000).astype(np.int16))
print('gun_rl', round(len(y) / SR, 2), 's ab', round(a / SR, 3))
