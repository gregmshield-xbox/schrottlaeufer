"""PvP-Klänge aus Gregs Dateien (Original: C:\\Godot\\Biblotheken\\Sounds\\PVP\\, Quelle Voicy).
pvp_kill   – Kill an einem Mitspieler        (Voicy_Head shot sound effect.mp3)
pvp_double – 2. Kill ohne selbst zu sterben  (Voicy_ Double kill sound effect.mp3)
pvp_multi  – jeder weitere Kill              (Voicy_Multi kill sound effect.mp3)
pvp_musik  – Hintergrundmusik im PvP-Raid    (Voicy_Unreal tournament theme song.mp3), läuft in Schleife
Stille am Anfang wird abgeschnitten, damit der Klang sofort kommt.
Aufruf: python3 make_pvp_klang.py <ausgabeordner>   (assets/audio)"""
import sys, os, subprocess, wave, numpy as np
OUT = sys.argv[1]; SR = 44100
here = os.path.dirname(os.path.abspath(__file__))

def load(name, ch):
    raw = subprocess.run(['ffmpeg', '-loglevel', 'error', '-i', os.path.join(here, name), '-ac', str(ch), '-ar', str(SR), '-f', 's16le', '-'], capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.int16).astype(float).reshape(-1, ch) / 32768

def start(x):
    m = np.max(np.abs(x), axis=1)
    return max(0, int(np.argmax(m > 10 ** (-45 / 20))) - int(0.003 * SR))

for src, dst in [('pvp_kill_vorlage.mp3', 'pvp_kill'), ('pvp_double_vorlage.mp3', 'pvp_double'), ('pvp_multi_vorlage.mp3', 'pvp_multi')]:
    x = load(src, 1)[:, 0]
    y = x[start(x[:, None]):].copy()
    f = int(0.05 * SR); y[-f:] *= np.linspace(1, 0, f)
    y = y / (np.max(np.abs(y)) + 1e-9) * 0.9
    with wave.open(os.path.join(OUT, dst + '.wav'), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((y * 32000).astype(np.int16).tobytes())
    print(dst, round(len(y) / SR, 3), 's')

x = load('pvp_musik_vorlage.mp3', 2)
y = x[start(x):]
p = subprocess.run(['ffmpeg', '-loglevel', 'error', '-y', '-f', 's16le', '-ac', '2', '-ar', str(SR), '-i', '-', '-c:a', 'libvorbis', '-q:a', '5', os.path.join(OUT, 'pvp_musik.ogg')], input=(y * 32767).astype(np.int16).tobytes(), check=True)
print('pvp_musik', round(len(y) / SR, 3), 's')
