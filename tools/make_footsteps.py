"""Synthesise surface footsteps for the Hollow: wood, stone and grass.

    python tools/make_footsteps.py

These are short, quiet cues on the SFX bus. Nothing is recorded and no outside
asset is used. Water and dry leaves already have their own clips.
"""
import math
import os
import random
import struct
import wave

RATE = 22050
OUT = os.path.join(os.path.dirname(os.path.dirname(__file__)), "assets", "audio", "sfx")


def render(name, seed, body):
    path = os.path.join(OUT, name + ".wav")
    rng = random.Random(seed)
    duration = 0.19
    count = int(RATE * duration)
    frames = bytearray()
    for i in range(count):
        t = i / RATE
        u = i / max(1, count - 1)
        sample = body(t, rng) * math.exp(-t * 18.0)
        taper = min(1.0, u * 50.0, (1.0 - u) * 35.0)
        sample = max(-1.0, min(1.0, sample * taper))
        frames.extend(struct.pack("<h", int(sample * 21000)))
    with wave.open(path, "wb") as wav:
        wav.setnchannels(1)
        wav.setsampwidth(2)
        wav.setframerate(RATE)
        wav.writeframes(bytes(frames))
    print("wrote", path)


def wood(t, rng):
    # A low knock with a short woody ring.
    knock = math.sin(2 * math.pi * 165 * t) * math.exp(-t * 42.0)
    ring = math.sin(2 * math.pi * 480 * t) * math.exp(-t * 26.0) * 0.35
    return (knock + ring) * 0.8 + rng.uniform(-1.0, 1.0) * 0.12


def stone(t, rng):
    # A brighter, tighter click with a little grit.
    click = math.sin(2 * math.pi * 720 * t) * math.exp(-t * 70.0)
    grit = rng.uniform(-1.0, 1.0) * math.exp(-t * 95.0)
    return click * 0.7 + grit * 0.45


def grass(t, rng):
    # Soft filtered noise: two low-pass states make a dry rustle.
    n = rng.uniform(-1.0, 1.0)
    slow = grass.state[0] + 0.18 * (n - grass.state[0])
    fast = grass.state[1] + 0.52 * (n - grass.state[1])
    grass.state[0] = slow
    grass.state[1] = fast
    return slow * 0.9 + fast * 0.35


grass.state = [0.0, 0.0]

render("step_wood", 811, wood)
render("step_stone", 911, stone)
render("step_grass", 1011, grass)
