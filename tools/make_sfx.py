#!/usr/bin/env python3
"""Synthesise the sound effects in assets/sfx (all original, no samples)."""
import numpy as np, wave, os
R = 32000
out = os.path.join(os.path.dirname(__file__), "..", "assets", "sfx")
def t(d): return np.arange(int(R * d)) / R
def env(x, a=0.004, k=9.0): n = len(x); e = np.exp(-k * np.arange(n) / n); m = int(a * R); e[:m] *= np.linspace(0, 1, m); e[-200:] *= np.linspace(1, 0, 200); return x * e
def tone(f, d, k=7.0, h=(1, .35, .12)): x = t(d); return env(sum(a * np.sin(2 * np.pi * f * (i + 1) * x) for i, a in enumerate(h)), k=k)
def bell(f, d, k=5.0): x = t(d); return env(sum(a * np.sin(2 * np.pi * f * r * x) * np.exp(-q * x) for r, a, q in ((1, 1, 2), (2.01, .6, 4), (2.76, .5, 6), (5.4, .25, 10))), k=k)
def mix(parts):
    n = max(int(s * R) + len(x) for s, x in parts); o = np.zeros(n)
    for s, x in parts: i = int(s * R); o[i:i + len(x)] += x
    return o
def save(name, x, vol):
    x = x / np.max(np.abs(x)) * vol
    with wave.open(os.path.join(out, name + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x * 32767).astype("<i2").tobytes())
rng = np.random.default_rng(4)
save("tap", env(np.sin(2 * np.pi * (520 - 1800 * t(.05)) * t(.05)), .001, 6), .30)
save("buy", mix([(0, tone(660, .10)), (.07, bell(1320, .55)), (.13, bell(1760, .6) * .7)]), .5)
save("sell", mix([(i * .035, env(rng.normal(size=int(R * .03)), .001, 8) * .35 + tone(1900 + 260 * i, .03, h=(1,)) * .5) for i in range(5)] + [(.19, bell(990, .4))]), .42)
save("right", mix([(0, tone(587, .14)), (.09, tone(880, .32))]), .42)
save("wrong", mix([(0, tone(233, .16, h=(1, .5, .3))), (.12, tone(185, .28, h=(1, .5, .3)))]), .42)
save("bell", mix([(0, bell(880, 1.3)), (.16, bell(880, 1.3))]), .5)
save("win", mix([(i * .1, tone(f, .34, k=5)) for i, f in enumerate((523, 659, 784, 1047))] + [(.4, bell(1568, .8) * .5)]), .5)
save("news", mix([(0, tone(784, .1)), (.08, tone(784, .16))]), .28)
