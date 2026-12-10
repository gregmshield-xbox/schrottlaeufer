"""Aufheben-Klang aus tests/pickup_vorlage.mp3: Stille am Anfang weg (sofortige Rückmeldung), auf normale Lautstärke gebracht.
Aufruf: python3 make_pickup.py <ausgabeordner>"""
import sys, os, subprocess, numpy as np, scipy.io.wavfile as wf
OUT = sys.argv[1]; SR = 44100
here = os.path.dirname(os.path.abspath(__file__))
raw = subprocess.run(['ffmpeg', '-loglevel', 'error', '-i', os.path.join(here, 'pickup_vorlage.mp3'), '-ac', '1', '-ar', str(SR), '-f', 's16le', '-'], capture_output=True, check=True).stdout
x = np.frombuffer(raw, np.int16).astype(float) / 32768
a = np.abs(x); m = a.max()
i0 = max(0, int(np.argmax(a > m * 0.04)) - int(0.004 * SR))
y = x[i0:].copy()
end = len(y) - int(np.argmax(np.abs(y[::-1]) > m * 0.01)) + int(0.03 * SR)
y = y[:min(len(y), end)]
f = int(0.02 * SR); y[-f:] *= np.linspace(1, 0, f)
y = y / np.abs(y).max() * 0.8
wf.write(os.path.join(OUT, 'pickup.wav'), SR, (y * 32000).astype(np.int16))
print('pickup', round(len(y) / SR, 2), 's, Anfang ab', round(i0 / SR, 3), 's')
