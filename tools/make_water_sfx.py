"""Synthesise short water sounds for wading. No recordings are used.

    python tools/make_water_sfx.py
"""
import math
import os
import random
import struct
import wave

RATE = 22050
OUT = os.path.join(os.path.dirname(os.path.dirname(__file__)), "assets", "audio", "sfx")


def render(name, duration, body, noise=0.0):
    path = os.path.join(OUT, name + ".wav")
    random.seed(90210)
    frames = bytearray()
    count = int(RATE * duration)
    for i in range(count):
        t = i / RATE
        u = i / max(1, count - 1)
        attack = min(1.0, u * 30.0)
        tail = (1.0 - u) ** 1.6
        sample = body(t) * tail * attack
        sample += random.uniform(-1.0, 1.0) * noise * tail
        sample = max(-1.0, min(1.0, sample))
        frames.extend(struct.pack("<h", int(sample * 24000)))
    with wave.open(path, "wb") as wav:
        wav.setnchannels(1)
        wav.setsampwidth(2)
        wav.setframerate(RATE)
        wav.writeframes(bytes(frames))
    print("wrote", path)


render(
    "water_enter",
    0.5,
    lambda t: math.sin(2 * math.pi * (160 - 90 * t) * t) * 0.35
    + math.sin(2 * math.pi * 320 * t) * 0.12,
    noise=0.45,
)
render(
    "water_step",
    0.22,
    lambda t: math.sin(2 * math.pi * (260 - 120 * t) * t) * 0.3,
    noise=0.35,
)
render(
    "water_exit",
    0.38,
    lambda t: math.sin(2 * math.pi * (220 + 140 * t) * t) * 0.28,
    noise=0.3,
)


def render_loop(name, duration, body):
    """A seamless loop: crossfade the tail's extra samples onto the head."""
    path = os.path.join(OUT, name + ".wav")
    random.seed(4711)
    count = int(RATE * duration)
    fade = int(RATE * 0.2)
    raw = [body(i / RATE) for i in range(count + fade)]
    frames = bytearray()
    for i in range(count):
        sample = raw[i]
        if i < fade:
            w = i / fade
            sample = sample * w + raw[count + i] * (1.0 - w)
        sample = max(-1.0, min(1.0, sample))
        frames.extend(struct.pack("<h", int(sample * 24000)))
    with wave.open(path, "wb") as wav:
        wav.setnchannels(1)
        wav.setsampwidth(2)
        wav.setframerate(RATE)
        wav.writeframes(bytes(frames))
    print("wrote", path)


# Low, muffled bed played only while the player is in the water. One-pole
# filtered noise keeps it below the splash sounds rather than covering them.
_lowpass = [0.0]


def _under_body(t):
    noise = random.uniform(-1.0, 1.0)
    _lowpass[0] += 0.02 * (noise - _lowpass[0])
    return _lowpass[0] * 2.6 + 0.09 * math.sin(2 * math.pi * 48 * t)


render_loop("water_under", 4.0, _under_body)
