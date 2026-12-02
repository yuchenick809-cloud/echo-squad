"""
Echo Squad - Procedural Tactical Audio & Foley Synthesizer (Pure Python stdlib)
Generates crisp, atmospheric AAA-inspired tactical WAV sound effects:
  - rifle_shot.wav      (punchy suppressed carbine crack + mechanical bolt click)
  - sniper_shot.wav     (thunderous high-caliber suppressed boom + sub-bass tail)
  - smg_shot.wav        (tight high-RPM suppressed tactical pop)
  - heavy_shot.wav      (deep rotary cannon thump)
  - shield_clang.wav    (metallic ballistic impact ricochet ping!)
  - breach_blast.wav    (concussive C4 / flashbang breach shockwave)
  - emp_pulse.wav       (sci-fi bass drop + electromagnetic zap)
  - time_rewind.wav     (Tenet-style reverse sweep + harmonic shimmer)
  - paradox_save.wav    (heroic crystalline synth chime for PARADOX SAVED!)
  - hack_tick.wav       (crisp UI / data core telemetry beep)
  - footsteps.wav       (tactical boot grit on concrete)
  - ambient_hum.wav     (dark moody black-site facility sub-drone loop)
"""

import os
import math
import wave
import struct
import random


OUT_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "assets", "audio", "sfx"))
SR = 44100


def write_wav(name: str, samples: list[float]) -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    path = os.path.join(OUT_DIR, name)
    peak = max((abs(x) for x in samples), default=1.0)
    scale = 0.88 / max(peak, 1e-5)
    with wave.open(path, "w") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        frames = bytearray()
        for s in samples:
            v = int(max(-1.0, min(1.0, s * scale)) * 32767)
            frames.extend(struct.pack("<h", v))
        wf.writeframes(bytes(frames))


def lowpass(data: list[float], cutoff_hz: float) -> list[float]:
    rc = 1.0 / (2.0 * math.pi * cutoff_hz)
    dt = 1.0 / SR
    a = dt / (rc + dt)
    out = [0.0] * len(data)
    prev = 0.0
    for i, x in enumerate(data):
        prev = prev + a * (x - prev)
        out[i] = prev
    return out


def gen_gunshot(dur: float, punch_hz: float, noise_decay: float, lp_hz: float, seed: int) -> list[float]:
    rng = random.Random(seed)
    n = int(SR * dur)
    raw = []
    for i in range(n):
        t = i / SR
        env_punch = math.exp(-t * 36.0)
        freq = punch_hz * math.exp(-t * 14.0) + 42.0
        body = math.sin(2.0 * math.pi * freq * t) * env_punch * 1.4
        crack = (rng.random() * 2.0 - 1.0) * math.exp(-t * noise_decay)
        mech = math.sin(2.0 * math.pi * 1650.0 * t) * math.exp(-abs(t - 0.025) * 280.0) * 0.25
        raw.append(body + crack + mech)
    return lowpass(raw, lp_hz)


def gen_shield_clang() -> list[float]:
    rng = random.Random(31)
    n = int(SR * 0.38)
    out = []
    modes = [(980.0, 1.0), (1490.0, 0.72), (2310.0, 0.55), (3410.0, 0.35), (4820.0, 0.22)]
    for i in range(n):
        t = i / SR
        v = (rng.random() * 2.0 - 1.0) * math.exp(-t * 95.0) * 0.9
        for f, amp in modes:
            v += math.sin(2.0 * math.pi * f * t) * math.exp(-t * (11.0 + f * 0.002)) * amp
        out.append(v)
    return out


def gen_breach_blast() -> list[float]:
    rng = random.Random(77)
    n = int(SR * 1.15)
    raw = []
    for i in range(n):
        t = i / SR
        sub = math.sin(2.0 * math.pi * (88.0 * math.exp(-t * 3.8) + 28.0) * t) * math.exp(-t * 3.4) * 1.8
        roar = (rng.random() * 2.0 - 1.0) * math.exp(-t * 4.5) * 1.3
        crack = (rng.random() * 2.0 - 1.0) * math.exp(-t * 45.0) * 1.6
        raw.append(sub + roar + crack)
    return lowpass(raw, 2600.0)


def gen_emp_pulse() -> list[float]:
    rng = random.Random(99)
    n = int(SR * 0.95)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / SR
        # Descending sci-fi bass drop + crackle
        f = 520.0 * math.exp(-t * 4.2) + 38.0
        phase += 2.0 * math.pi * f / SR
        drop = math.sin(phase) * math.exp(-t * 2.4) * 1.3
        zap = math.sin(2.0 * math.pi * (1800.0 + 700.0 * math.sin(t * 90.0)) * t) * math.exp(-t * 9.0) * 0.35
        static = (rng.random() * 2.0 - 1.0) * math.exp(-t * 14.0) * 0.45
        out.append(drop + zap + static)
    return out


def gen_time_rewind() -> list[float]:
    n = int(SR * 0.65)
    out = []
    phase1 = 0.0
    phase2 = 0.0
    for i in range(n):
        t = i / SR
        p = t / 0.65
        env = math.sin(math.pi * p) ** 1.4
        f1 = 220.0 + 960.0 * (p ** 1.8)
        f2 = 330.0 + 1440.0 * (p ** 2.1)
        phase1 += 2.0 * math.pi * f1 / SR
        phase2 += 2.0 * math.pi * f2 / SR
        wobble = 0.7 + 0.3 * math.sin(t * 70.0)
        out.append((math.sin(phase1) * 0.65 + math.sin(phase2) * 0.45) * env * wobble)
    return out


def gen_paradox_save() -> list[float]:
    n = int(SR * 0.85)
    out = []
    chord = [523.25, 659.25, 783.99, 1046.5]  # C5 major shimmering chord
    for i in range(n):
        t = i / SR
        v = 0.0
        for k, f in enumerate(chord):
            dt = max(0.0, t - k * 0.055)
            if dt > 0.0:
                v += math.sin(2.0 * math.pi * f * dt) * math.exp(-dt * 4.2) * (0.45 / (k * 0.3 + 1.0))
        out.append(v)
    return out


def gen_hack_tick() -> list[float]:
    n = int(SR * 0.11)
    out = []
    for i in range(n):
        t = i / SR
        v = math.sin(2.0 * math.pi * 1320.0 * t) * math.exp(-t * 42.0)
        v += math.sin(2.0 * math.pi * 1980.0 * t) * math.exp(-t * 58.0) * 0.5
        out.append(v)
    return out


def gen_footstep() -> list[float]:
    rng = random.Random(15)
    n = int(SR * 0.14)
    raw = []
    for i in range(n):
        t = i / SR
        thud = math.sin(2.0 * math.pi * 95.0 * t) * math.exp(-t * 38.0) * 0.9
        grit = (rng.random() * 2.0 - 1.0) * math.exp(-t * 32.0) * 0.5
        raw.append(thud + grit)
    return lowpass(raw, 1100.0)


def gen_ambient_hum() -> list[float]:
    """Seamless 4.0s dark tactical black-site sub-drone loop."""
    dur = 4.0
    n = int(SR * dur)
    out = []
    for i in range(n):
        t = i / SR
        # Exact integer cycles over 4.0s for click-free seamless looping
        v = 0.50 * math.sin(2.0 * math.pi * 55.0 * t)
        v += 0.28 * math.sin(2.0 * math.pi * 82.5 * t)
        v += 0.16 * math.sin(2.0 * math.pi * 110.0 * t + 0.4 * math.sin(2.0 * math.pi * 0.25 * t))
        v += 0.08 * math.sin(2.0 * math.pi * 165.0 * t) * (0.6 + 0.4 * math.sin(2.0 * math.pi * 0.5 * t))
        out.append(v * 0.35)
    return out


def main() -> None:
    print(f"[AUDIO] Synthesizing tactical SFX into {OUT_DIR}")
    write_wav("rifle_shot.wav", gen_gunshot(0.24, 210.0, 26.0, 3800.0, 1))
    write_wav("sniper_shot.wav", gen_gunshot(0.55, 145.0, 12.0, 4600.0, 2))
    write_wav("smg_shot.wav", gen_gunshot(0.16, 260.0, 38.0, 3200.0, 3))
    write_wav("heavy_shot.wav", gen_gunshot(0.28, 125.0, 18.0, 2200.0, 4))
    write_wav("shield_clang.wav", gen_shield_clang())
    write_wav("breach_blast.wav", gen_breach_blast())
    write_wav("emp_pulse.wav", gen_emp_pulse())
    write_wav("time_rewind.wav", gen_time_rewind())
    write_wav("paradox_save.wav", gen_paradox_save())
    write_wav("hack_tick.wav", gen_hack_tick())
    write_wav("footstep.wav", gen_footstep())
    write_wav("ambient_hum.wav", gen_ambient_hum())
    print("[AUDIO] Generated 12 procedural tactical WAV audio files!")


if __name__ == "__main__":
    main()
