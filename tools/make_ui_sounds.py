"""Synthesise the four short menu sounds. No recorded audio is used.

    python tools/make_ui_sounds.py

Each clip is a quick transient plus a short tonal tail, so a click never masks
the next one. Samples are tapered at both ends to avoid a click at the seam.
"""
import math
import os
import random
import struct
import wave

RATE = 22050
OUT = os.path.join(os.path.dirname(os.path.dirname(__file__)), "assets", "audio", "sfx")


def render(name, duration, voice, noise=0.0):
    path = os.path.join(OUT, name + ".wav")
    random.seed(1337)
    frames = bytearray()
    total = int(RATE * duration)
    for i in range(total):
        t = i / RATE
        u = i / max(1, total - 1)
        attack = min(1.0, u * 40.0)
        tail = (1.0 - u) ** 2.2
        sample = voice(t) * tail * attack
        sample += random.uniform(-1.0, 1.0) * noise * math.exp(-t * 70.0)
        sample = max(-1.0, min(1.0, sample))
        frames.extend(struct.pack("<h", int(sample * 26000)))
    with wave.open(path, "wb") as wav:
        wav.setnchannels(1)
        wav.setsampwidth(2)
        wav.setframerate(RATE)
        wav.writeframes(bytes(frames))
    print("wrote", path)


render(
    "ui_click",
    0.07,
    lambda t: math.sin(2 * math.pi * 780 * t) * 0.5
    + math.sin(2 * math.pi * 1560 * t) * 0.18,
    noise=0.25,
)
render(
    "ui_confirm",
    0.2,
    lambda t: math.sin(2 * math.pi * 660 * t) * 0.4
    + (math.sin(2 * math.pi * 880 * t) * 0.32 if t > 0.05 else 0.0),
    noise=0.05,
)
render(
    "ui_back",
    0.18,
    lambda t: math.sin(2 * math.pi * (520 - 170 * t) * t) * 0.4,
    noise=0.04,
)
render(
    "ui_error",
    0.16,
    lambda t: math.sin(2 * math.pi * 190 * t) * 0.5
    + math.sin(2 * math.pi * 240 * t) * 0.2,
    noise=0.12,
)
