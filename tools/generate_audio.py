#!/usr/bin/env python3
"""Synthesize original 24 kHz PCM sound assets using only the standard library."""
from array import array
from math import exp, pi, sin, tanh
from pathlib import Path
from random import Random
import sys
import wave

RATE = 24000
OUT = Path(__file__).resolve().parents[1] / "assets/audio"
OUT.mkdir(parents=True, exist_ok=True)


def source(name, length, seed):
    rng = Random(seed)
    samples = array("h")
    slow = low = grain = 0.0
    total = round(length * RATE)
    for i in range(total):
        t = i / RATE
        noise = rng.uniform(-1.0, 1.0)
        slow += (noise - slow) * .004
        low += (noise - low) * .061
        grain += (noise - grain) * .32
        if name == "surf":
            tide = .44 + .25 * sin(t * 1.28) + .21 * sin(t * .59 + .4)
            sample = (low * .95 + grain * .27) * tide
        elif name == "wash":
            tide = .48 + .43 * sin(t * 1.96 + sin(t * .73))
            sample = (grain * .08 + low * .22) * tide
        elif name == "wind":
            sample = (slow * 2.5 + low * .13) * (.61 + .3 * sin(t * .43))
        elif name == "palms":
            sample = grain * (.13 + .11 * sin(t * 2.8 + sin(t * 3.2))) * (.63 + .28 * sin(t * .5))
        elif name == "rain":
            sample = (noise * .16 + grain * .13 + low * .14) * (.83 + .15 * sin(t * 1.35))
        elif name == "falls":
            sample = slow * .64 + low * .51 + grain * .12
        elif name == "crickets":
            pulse = max(0.0, sin(t * 7.1)) ** 4
            sample = (sin(t * 14550 + .21 * sin(t * 110)) + .32 * sin(t * 21131)) * pulse * .069
        elif name == "music":
            sample = 0.0
            for n, frequency in enumerate((110, 164.81, 220, 277.18, 329.63, 440)):
                pulse = .48 + .47 * sin(t * (.19 + n*.07) + n * .71)
                sample += (sin(2*pi*frequency*t + .19 * sin(t * .7 + n)) +
                           sin(2*pi*frequency*1.003*t) * .43) * pulse * .022 / (1 + n*.23)
        elif name == "bird":
            pulse = max(0.0, sin(t * 17 - .7)) ** 2
            sample = sin(2*pi*(1380*t + 660*t*t + 30*sin(t*9))) * pulse * .18 * exp(-t*2)
        elif name == "thunder":
            sample = (slow * 3.0 + sin(t*166 + sin(t*10))*.20) * exp(-t*1.28) * (1-exp(-t*11))
        elif name == "rolling":
            sample = (low * .40 + grain*.12) * (.72 + .23 * sin(t * 24.0))
        elif name == "splash":
            sample = (grain * .28 + low * .70) * exp(-t * 4.5) * (1-exp(-t*70))
        elif name == "sand":
            sample = (grain * .32 + slow * .47) * exp(-t * 16.0)
        elif name == "stone":
            sample = (sin(t*810)*.22+grain*.48) * exp(-t*25.)
        else:
            pitch = {"click": 440., "chime": 660., "warn": 246.94}[name]
            attack = 1-exp(-t*170)
            sample = (sin(2*pi*pitch*t + .21*sin(2*pi*pitch*2*t))*.18 + sin(2*pi*pitch*1.5*t)*.06)
            sample *= attack*exp(-t*(6.1 if name=="click" else 3.5))
        fade = min(1., t * (7. if length>5 else 75.), (total-i)/RATE * (7. if length>5 else 30.))
        samples.append(round(tanh(sample) * fade * 30000))
    if sys.byteorder != "little":
        samples.byteswap()
    with wave.open(str(OUT / f"{name}.wav"), "wb") as writer:
        writer.setparams((1, 2, RATE, total, "NONE", "not compressed"))
        writer.writeframes(samples.tobytes())


if __name__ == "__main__":
    for seed, (name, duration) in enumerate({
        "surf": 18., "wash": 15.3, "wind": 17., "palms": 13.7, "rain": 15.9,
        "falls": 12.5, "crickets": 16.7, "music": 34., "bird": 1.2, "thunder": 3.6,
        "rolling": 3.3, "splash": .92, "sand": .34, "stone": .27, "click": .20,
        "chime": .67, "warn": .71
    }.items()):
        source(name, duration, 1723 + seed)
