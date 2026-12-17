"""Schrotflinte aus Gregs Aufnahme tests/shotgun_vorlage.mp3 (Original: C:\\Godot\\Biblotheken\\Sounds\\shotgun.mp3).
gun_sg – der Schuss mit seinem Nachhall. Die Aufnahme grollt fast 8 Sekunden nach;
nach 3 Sekunden wird sanft ausgeblendet, damit sich schnelle Schüsse nicht stapeln.
Das Durchladen (Pumpe) bleibt der eigene Klang mech_pump.
Aufruf: python3 make_shotgun.py <ausgabeordner>"""
import sys, os, subprocess, wave, numpy as np
OUT = sys.argv[1]; SR = 44100
here = os.path.dirname(os.path.abspath(__file__))
raw = subprocess.run(['ffmpeg', '-loglevel', 'error', '-i', os.path.join(here, 'shotgun_vorlage.mp3'), '-ac', '1', '-ar', str(SR), '-f', 's16le', '-'], capture_output=True, check=True).stdout
x = np.frombuffer(raw, np.int16).astype(float) / 32768
# Anfang: erste Stelle über -40 dB, 2 ms davor
a = max(0, int(np.argmax(np.abs(x) > 10 ** (-40 / 20))) - int(0.002 * SR))
L = int(3.0 * SR)
y = x[a:a + L].copy()
f = int(1.2 * SR); y[-f:] *= np.linspace(1, 0, f) ** 2
y = y / (np.max(np.abs(y)) + 1e-9) * 0.9
with wave.open(os.path.join(OUT, 'gun_sg.wav'), 'wb') as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes((y * 32000).astype(np.int16).tobytes())
print('gun_sg', round(len(y) / SR, 3), 's ab', round(a / SR, 3))
