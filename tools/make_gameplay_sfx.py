"""Synthesise original gameplay SFX for The Hollow: gunshot, NPC voice blip,
enemy alert and boss roar. No samples are used, so there is no licence question
and the project keeps its "original audio only" rule.

Run from anywhere:  python tools/make_gameplay_sfx.py
Writes 22050 Hz 16-bit mono WAVs into assets/audio/sfx/.
"""

import math
import os
import random
import struct
import wave

RATE = 22050
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "audio", "sfx")


def envelope(index, count, attack=0.008, release=0.12):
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


def write(name, samples, gain=0.5):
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
    random.seed(20261211)

    # A service revolver: a sharp crack, a short low report and a dry tail.
    gunshot = mix(
        [v * 1.2 for v in noise(0.24, 0.6)],
        sweep(180.0, 60.0, 0.28, 8.0),
        [v * 0.35 for v in low_pass(noise(0.42, 0.05), 0.2)],
    )
    write("gunshot.wav", gunshot, gain=0.62)

    # Two soft, word-like syllables for villagers speaking. Deliberately
    # small and pitched high so repeated lines do not become tiresome.
    blip_a = [v * 0.5 for v in sweep(230.0, 300.0, 0.09, 4.0)]
    blip_b = [v * 0.42 for v in sweep(260.0, 210.0, 0.09, 4.0)]
    npc_blip = mix(blip_a + [0.0] * int(RATE * 0.05) + blip_b)
    write("npc_blip.wav", npc_blip, gain=0.18)

    # A low rising growl when a creature notices the player.
    enemy_alert = mix(
        sweep(90.0, 190.0, 0.42, 1.8),
        [v * 0.35 for v in low_pass(noise(0.42, 0.04), 0.28)],
    )
    write("enemy_alert.wav", enemy_alert, gain=0.34)

    # A deeper, longer rumble for bosses beginning an attack.
    boss_roar = mix(
        sweep(70.0, 130.0, 0.9, 1.5),
        [v * 0.5 for v in low_pass(noise(0.9, 0.03), 0.2)],
        [v * 0.25 for v in sweep(145.0, 80.0, 0.9, 2.0)],
    )
    write("boss_roar.wav", boss_roar, gain=0.42)


if __name__ == "__main__":
    main()
