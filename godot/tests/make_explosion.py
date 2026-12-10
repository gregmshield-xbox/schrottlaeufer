"""Explosionen aus den Vorlagen:
nuke.wav  – tests/nuke_vorlage.mp3, dazu ein langer, dunkler Nachhall, damit die Zwischensequenz nicht abrupt still wird
explo.wav – tests/explosion_vorlage.mp3, wenn ein Ernter/eine Drohne zerstört wird
Aufruf: python3 make_explosion.py <ausgabeordner>"""
import sys, os, subprocess, numpy as np, scipy.io.wavfile as wf, scipy.signal as ss
OUT = sys.argv[1]; SR = 44100
here = os.path.dirname(os.path.abspath(__file__))
def load(n):
    raw = subprocess.run(['ffmpeg', '-loglevel', 'error', '-i', os.path.join(here, n), '-ac', '1', '-ar', str(SR), '-f', 's16le', '-'], capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.int16).astype(float) / 32768
def save(n, y, peak):
    f = int(0.08 * SR); y = y.copy(); y[-f:] *= np.linspace(1, 0, f)
    y = y / (np.max(np.abs(y)) + 1e-9) * peak
    wf.write(os.path.join(OUT, n + '.wav'), SR, (y * 32000).astype(np.int16))
    print(n, round(len(y) / SR, 2), 's')
# Atombombe
x = load('nuke_vorlage.mp3')
rng = np.random.default_rng(3)
L = int(5.0 * SR); t = np.arange(L) / SR
ir = rng.standard_normal(L) * np.exp(-t / 1.1)
b, a = ss.butter(2, 450 / (SR / 2)); ir = ss.lfilter(b, a, ir); ir /= np.sqrt(np.sum(ir ** 2))
wet = ss.fftconvolve(x, ir)
y = np.zeros(len(wet)); y[:len(x)] += x
y += wet * 0.55
save('nuke', y, 0.97)
# Zerstörung
save('explo', load('explosion_vorlage.mp3'), 0.95)
