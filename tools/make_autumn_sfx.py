"""Synthesise the dry leaf-crunch steps for the cider mill's autumn pocket.

    python tools/make_autumn_sfx.py

Nothing is recorded: each step is filtered noise with a few short crack
impulses, so the two clips can alternate without sounding like a loop.
"""
import math
import os
import random
import struct
import wave

RATE = 22050
OUT = os.path.join(os.path.dirname(os.path.dirname(__file__)), "assets", "audio", "sfx")


def render(name, seed):
    path = os.path.join(OUT, name + ".wav")
    rng = random.Random(seed)
    duration = 0.22
    count = int(RATE * duration)
    low = [0.0]
    frames = bytearray()

    # Random crack moments, each a very short bright burst.
    cracks = sorted(rng.uniform(0.02, 0.16) for _ in range(4))

    for i in range(count):
        t = i / RATE
        u = i / max(1, count - 1)
        noise = rng.uniform(-1.0, 1.0)
        low[0] += 0.35 * (noise - low[0])  # one-pole low pass: the dry rustle
        sample = low[0] * math.exp(-t * 14.0) * 1.7

        for moment in cracks:
            d = t - moment
            if 0.0 <= d < 0.012:
                envelope = math.exp(-d * 420.0)
                sample += rng.uniform(-1.0, 1.0) * envelope * 0.55

        # Quiet taper at both ends so the step does not click.
        taper = min(1.0, u * 40.0, (1.0 - u) * 30.0)
        sample = max(-1.0, min(1.0, sample * taper))
        frames.extend(struct.pack("<h", int(sample * 22000)))

    with wave.open(path, "wb") as wav:
        wav.setnchannels(1)
        wav.setsampwidth(2)
        wav.setframerate(RATE)
        wav.writeframes(bytes(frames))
    print("wrote", path)


render("leaf_step_a", 4181)
render("leaf_step_b", 7739)
