"""Präzisionsgewehr aus Gregs Aufnahme tests/sniper_vorlage.mp3 (Original: C:\\Godot\\Biblotheken\\Sounds\\sniper.mp3).
gun_sn – der Schuss mit seinem echten Nachhall, Stille vorn und hinten abgeschnitten.
Das Nachladen (Kammerverschluss) bleibt der eigene Klang mech_bolt.
Aufruf: python3 make_sniper.py <ausgabeordner>"""
import sys, os, subprocess, wave, numpy as np
OUT = sys.argv[1]; SR = 44100
here = os.path.dirname(os.path.abspath(__file__))
raw = subprocess.run(['ffmpeg', '-loglevel', 'error', '-i', os.path.join(here, 'sniper_vorlage.mp3'), '-ac', '1', '-ar', str(SR), '-f', 's16le', '-'], capture_output=True, check=True).stdout
x = np.frombuffer(raw, np.int16).astype(float) / 32768
# Anfang: erste Stelle, an der die Lautstärke über -50 dB steigt, 2 ms davor
lim = 10 ** (-50 / 20)
a = max(0, int(np.argmax(np.abs(x) > lim)) - int(0.002 * SR))
# Ende: letzte Stelle über -70 dB, dann sanft ausblenden
idx = np.nonzero(np.abs(x) > 10 ** (-70 / 20))[0]
b = min(len(x), int(idx[-1]) + int(0.05 * SR))
y = x[a:b].copy()
f = int(0.25 * SR); y[-f:] *= np.linspace(1, 0, f) ** 2
y = y / (np.max(np.abs(y)) + 1e-9) * 0.9
with wave.open(os.path.join(OUT, 'gun_sn.wav'), 'wb') as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes((y * 32000).astype(np.int16).tobytes())
print('gun_sn', round(len(y) / SR, 3), 's ab', round(a / SR, 3))
