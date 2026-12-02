"""Layered ambience extras: a rain bed and a wind gust.

Run: python tools/make_ambience_layers.py
Writes assets/audio/ambience/rain_layer.wav and wind_gust.wav.
Synthesised, like the rest of the project's audio.
"""

import math
import os
import random
import struct
import wave

RATE = 22050
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "audio", "ambience")


def low_pass(samples, alpha):
    out = []
    value = 0.0
    for s in samples:
        value += alpha * (s - value)
        out.append(value)
    return out


def write(name, samples, gain=0.5):
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, name)
    frames = bytearray()
    for value in samples:
        v = max(-1.0, min(1.0, value * gain))
        frames += struct.pack("<h", int(v * 32767))
    with wave.open(path, "wb") as wav:
        wav.setnchannels(1)
        wav.setsampwidth(2)
        wav.setframerate(RATE)
        wav.writeframes(bytes(frames))
    print("wrote", path)


def main():
    random.seed(20261116)

    # Rain: soft noise with a slow swell, so it reads as a bed rather than static.
    count = int(RATE * 6.0)
    raw = [random.uniform(-1.0, 1.0) for _ in range(count)]
    rain = low_pass(raw, 0.12)
    for i in range(count):
        t = i / RATE
        rain[i] *= 0.68 + 0.18 * math.sin(2.0 * math.pi * 0.11 * t)
        # Taper a few ms at both ends so the loop seam does not click.
        edge = min(i, count - 1 - i) / (RATE * 0.02)
        if edge < 1.0:
            rain[i] *= edge
    write("rain_layer.wav", rain, gain=0.5)

    # Gust: a slow rise and fall of filtered noise, 3.2 s.
    count = int(RATE * 3.2)
    raw = [random.uniform(-1.0, 1.0) for _ in range(count)]
    gust = low_pass(raw, 0.05)
    for i in range(count):
        t = i / count
        env = math.sin(math.pi * t) ** 2
        gust[i] *= env
    write("wind_gust.wav", gust, gain=0.6)


if __name__ == "__main__":
    main()
