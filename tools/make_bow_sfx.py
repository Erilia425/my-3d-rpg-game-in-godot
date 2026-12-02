"""Synthesise the short bow/crossbow/staff sounds for The Hollow.

Run from anywhere:  python tools/make_bow_sfx.py
Writes 22050 Hz 16-bit mono WAVs into assets/audio/sfx/.
No samples are used; every sound is generated here so there is no licence
question and the project keeps its "original audio only" rule.
"""

import math
import os
import random
import struct
import wave

RATE = 22050
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "audio", "sfx")


def envelope(index, count, attack=0.01, release=0.18):
    """A short fade-in and fade-out, so a sound never clicks at either end."""
    a = max(1, int(RATE * attack))
    r = max(1, int(RATE * release))
    if index < a:
        return index / a
    if index > count - r:
        return max(0.0, (count - index) / r)
    return 1.0


def low_pass(samples, alpha):
    out = []
    value = 0.0
    for s in samples:
        value += alpha * (s - value)
        out.append(value)
    return out


def noise(duration, alpha):
    count = int(RATE * duration)
    raw = [random.uniform(-1.0, 1.0) for _ in range(count)]
    return low_pass(raw, alpha)


def sweep(start, end, duration, decay=3.0):
    count = int(RATE * duration)
    out = []
    phase = 0.0
    for i in range(count):
        t = i / count
        freq = start + (end - start) * t
        phase += 2.0 * math.pi * freq / RATE
        out.append(math.sin(phase) * math.exp(-decay * t))
    return out


def mix(*tracks):
    count = max(len(t) for t in tracks)
    out = [0.0] * count
    for track in tracks:
        for i, value in enumerate(track):
            out[i] += value
    return out


def write(name, samples, gain=0.55):
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, name)
    frames = bytearray()
    for i, value in enumerate(samples):
        v = value * gain * envelope(i, len(samples))
        v = max(-1.0, min(1.0, v))
        frames += struct.pack("<h", int(v * 32767))
    with wave.open(path, "wb") as wav:
        wav.setnchannels(1)
        wav.setsampwidth(2)
        wav.setframerate(RATE)
        wav.writeframes(bytes(frames))
    print("wrote", path)


def main():
    random.seed(20261115)

    draw_noise = low_pass(noise(0.45, 0.02), 0.35)
    draw_tone = [v * 0.35 for v in sweep(150.0, 210.0, 0.45, 1.2)]
    draw_body = [v * 0.25 for v in sweep(92.0, 96.0, 0.45, 1.0)]
    write("bow_draw.wav", mix(draw_noise, draw_tone, draw_body), gain=0.32)

    release = mix(
        sweep(420.0, 80.0, 0.34, 5.0),
        [v * 0.5 for v in noise(0.34, 0.25)],
        [v * 0.35 for v in low_pass(noise(0.6, 0.06), 0.2)],
    )
    write("bow_release.wav", release, gain=0.5)

    crossbow = mix(
        [v * 1.2 for v in noise(0.26, 0.55)],
        sweep(110.0, 55.0, 0.26, 7.0),
        [v * 0.3 for v in sweep(620.0, 610.0, 0.4, 6.0)],
    )
    write("crossbow_release.wav", crossbow, gain=0.55)

    spore = mix(
        [v * 0.9 for v in noise(0.48, 0.12)],
        [v * 0.4 for v in sweep(240.0, 120.0, 0.48, 2.5)],
        [v * 0.3 for v in sweep(82.0, 78.0, 0.55, 1.5)],
    )
    write("spore_release.wav", spore, gain=0.4)

    # Impacts: a transient, a short body and a small tail. The projectile plays
    # one of these where it lands, so a hit is audible without a view model.
    arrow_hit = mix(
        [v * 0.9 for v in noise(0.18, 0.6)],
        [v * 0.55 for v in sweep(170.0, 70.0, 0.2, 9.0)],
    )
    write("arrow_impact.wav", arrow_hit, gain=0.5)

    bolt_hit = mix(
        [v * 1.1 for v in noise(0.22, 0.35)],
        sweep(120.0, 48.0, 0.24, 8.0),
        [v * 0.25 for v in sweep(300.0, 280.0, 0.18, 8.0)],
    )
    write("bolt_impact.wav", bolt_hit, gain=0.55)

    spore_hit = mix(
        [v * 0.8 for v in noise(0.4, 0.1)],
        [v * 0.35 for v in sweep(150.0, 90.0, 0.4, 3.0)],
    )
    write("spore_impact.wav", spore_hit, gain=0.4)

    # Melee and enemy reactions, layered the same way.
    swing = mix(
        [v * 0.6 for v in noise(0.22, 0.18)],
        [v * 0.22 for v in sweep(620.0, 180.0, 0.22, 4.0)],
    )
    write("sword_swing.wav", swing, gain=0.45)

    hit = mix(
        [v * 0.9 for v in noise(0.16, 0.5)],
        sweep(150.0, 60.0, 0.18, 8.0),
        [v * 0.2 for v in sweep(920.0, 880.0, 0.12, 10.0)],
    )
    write("melee_hit.wav", hit, gain=0.55)

    hurt = mix(
        [v * 0.55 for v in noise(0.2, 0.3)],
        [v * 0.3 for v in sweep(230.0, 140.0, 0.2, 5.0)],
    )
    write("enemy_hurt.wav", hurt, gain=0.4)

    death = mix(
        [v * 0.45 for v in noise(0.55, 0.08)],
        [v * 0.35 for v in sweep(160.0, 52.0, 0.55, 3.0)],
    )
    write("enemy_death.wav", death, gain=0.45)


if __name__ == "__main__":
    main()
