"""Schrottläufer – Schussklang des Startgewehrs (Einzelschuss, trocken und kräftig).
Aufruf: python3 render_audio4.py <ausgabeordner>"""
import sys, os
src = open(os.path.join(os.path.dirname(__file__), 'render_audio2.py')).read()
exec(src[:src.index("gun('gun_ar'")])
gun('gun_rf', 2200, 0.1, 125, 0.18, 1500, 0.65, 0.55, 0.38, 0.95,
    extra=lambda n: sine(glide(70, 34, n)) * env(n, 0.005, 0.3) * 0.5)
print('fertig')
