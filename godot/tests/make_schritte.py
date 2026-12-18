"""Schritte und Sprung aus Gregs Aufnahmen (seit 1.00080).
tests/laufen_vorlage.mp3 (Original laufen.mp3, 6 s Gehen) wird in einzelne Schritte
zerlegt: step_0.wav … step_N.wav. Das Spiel spielt bei jedem Schritt zufällig einen davon.
tests/jump_vorlage.mp3 (Original jump.mp3) wird zu jump.wav (Absprung).
Aufruf: python3 make_schritte.py <ausgabeordner>"""
import sys, os, subprocess, wave, numpy as np
OUT = sys.argv[1]; SR = 44100
here = os.path.dirname(os.path.abspath(__file__))

def load(name):
	raw = subprocess.run(['ffmpeg', '-loglevel', 'error', '-i', os.path.join(here, name), '-ac', '1', '-ar', str(SR), '-f', 's16le', '-'], capture_output=True, check=True).stdout
	return np.frombuffer(raw, np.int16).astype(float) / 32768

def save(name, y):
	with wave.open(os.path.join(OUT, name), 'wb') as w:
		w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
		w.writeframes((np.clip(y, -1, 1) * 32000).astype(np.int16).tobytes())

# --- Schritte ---
x = load('laufen_vorlage.mp3')
# Rumpeln unter 60 Hz weg (einfacher Hochpass)
y = x.copy(); k = np.exp(-2 * np.pi * 60 / SR)
for i in range(1, len(x)):
	y[i] = k * (y[i - 1] + x[i] - x[i - 1])
x = y
H = int(0.005 * SR)
env = np.array([np.sqrt(np.mean(x[i:i + H] ** 2)) for i in range(0, len(x) - H, H)])
thr = max(env) * 0.12
on = []
i = 0
while i < len(env):
	if env[i] > thr and (i == 0 or env[i - 1] <= thr):
		on.append(i); i += int(0.22 * SR / H)  # mind. 0,22 s bis zum nächsten Schritt
	else:
		i += 1
steps = []
for n, o in enumerate(on):
	a = max(0, o * H - int(0.01 * SR))
	nxt = on[n + 1] * H - int(0.01 * SR) if n + 1 < len(on) else len(x)
	L = min(int(0.32 * SR), nxt - a)
	s = x[a:a + L].copy()
	f = int(min(0.1, L / SR * 0.4) * SR); s[-f:] *= np.linspace(1, 0, f) ** 2
	s[:int(0.003 * SR)] *= np.linspace(0, 1, int(0.003 * SR))
	steps.append((np.max(np.abs(s)), s))
# die kräftigsten Schritte nehmen, alle etwa gleich laut
steps = [s for p, s in sorted(steps, key=lambda t: -t[0])[:8]]
for n, s in enumerate(steps):
	s = s / (np.max(np.abs(s)) + 1e-9) * 0.8
	save('step_%d.wav' % n, s)
	print('step_%d' % n, round(len(s) / SR, 3), 's')

# --- Sprung ---
j = load('jump_vorlage.mp3')
a = max(0, int(np.argmax(np.abs(j) > 10 ** (-40 / 20))) - int(0.002 * SR))
j = j[a:].copy()
f = int(0.15 * SR); j[-f:] *= np.linspace(1, 0, f) ** 2
j = j / (np.max(np.abs(j)) + 1e-9) * 0.85
save('jump.wav', j)
print('jump', round(len(j) / SR, 3), 's ab', round(a / SR, 3))
