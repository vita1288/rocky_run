"""Rocky Run sound effects, modern mobile-runner style (numpy only).

Bright, punchy and short, in the spirit of today's endless runners:
airy whooshes for jumps, a sparkly "bling" for bones (like coins), a rising
synth sweep for power-ups, a crunchy pop when the shield breaks a rock,
a rising jingle for combos and a bouncy thud when Rocky bumps into something.
Everything is synthesised from scratch: no samples, nothing copied.

The music (bgm.wav) and the puppy bark (bark.wav) come from tools/gen_audio.py
and are left untouched.

Usage:  python tools/gen_sfx.py assets/audio
"""
import os
import sys
import wave

import numpy as np

SR = 32000
OUT = sys.argv[1] if len(sys.argv) > 1 else "assets/audio"
os.makedirs(OUT, exist_ok=True)
RNG = np.random.default_rng(11)


# ---------------------------------------------------------------- helpers
def save(name, sig, peak=0.9):
    sig = np.asarray(sig, dtype=np.float64)
    sig -= np.mean(sig)
    sig = np.tanh(sig / (np.max(np.abs(sig)) or 1) * 1.2)  # soft limiter
    sig = sig / (np.max(np.abs(sig)) or 1) * peak
    n = min(len(sig), int(SR * 0.006))  # tiny fade-in/out: no clicks
    sig[:n] *= np.linspace(0, 1, n)
    sig[-n:] *= np.linspace(1, 0, n)
    with wave.open(os.path.join(OUT, name), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((sig * 32767).astype(np.int16).tobytes())
    print(f"{name:16s} {len(sig) / SR:5.2f}s")


def t_(dur):
    return np.arange(int(dur * SR)) / SR


def hz(note):
    names = {"C": 0, "C#": 1, "D": 2, "D#": 3, "E": 4, "F": 5, "F#": 6, "G": 7,
             "G#": 8, "A": 9, "A#": 10, "B": 11}
    return 440.0 * 2 ** ((12 * (int(note[-1]) + 1) + names[note[:-1]] - 69) / 12)


def env(n, a=0.004, d=0.12, s=0.0, r=0.05):
    """Attack / decay / sustain / release envelope over n samples."""
    e = np.full(n, s, dtype=np.float64)
    ai, di, ri = max(1, int(a * SR)), int(d * SR), int(r * SR)
    e[:ai] = np.linspace(0, 1, ai)
    seg = e[ai:ai + di]
    e[ai:ai + di] = np.linspace(1, s, len(seg))
    if ri and s > 0:
        e[-ri:] *= np.linspace(1, 0, min(ri, n))
    return e


def sweep(f0, f1, dur, shape="sine", curve=2.0):
    """Oscillator gliding from f0 to f1 (exponential-ish glide)."""
    t = t_(dur)
    k = (t / dur) ** (1 / curve)
    f = f0 * (f1 / f0) ** k
    ph = 2 * np.pi * np.cumsum(f) / SR
    if shape == "square":
        return np.tanh(np.sin(ph) * 4)
    if shape == "saw":
        return 2 * ((ph / (2 * np.pi)) % 1) - 1
    if shape == "tri":
        return 2 * np.abs(2 * ((ph / (2 * np.pi)) % 1) - 1) - 1
    return np.sin(ph)


def tone(f, dur, shape="sine"):
    return sweep(f, f, dur, shape)


def bp(x, lo, hi):
    """Band-pass in the frequency domain."""
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / SR)
    X *= 1 / np.sqrt(1 + (lo / np.maximum(f, 1)) ** 4) / np.sqrt(1 + (f / hi) ** 4)
    return np.fft.irfft(X, len(x))


def moving_bp(x, f_start, f_end, q=0.35, blocks=48):
    """Noise 'whoosh': a band-pass whose centre moves over time."""
    out = np.zeros_like(x)
    n = len(x)
    step = n // blocks + 1
    win = np.hanning(step * 2)
    for b in range(blocks + 1):
        i0 = max(0, b * step - step)
        seg = x[i0:i0 + step * 2]
        if len(seg) < 8:
            continue
        c = f_start * (f_end / f_start) ** min(1.0, b / blocks)
        y = bp(seg, c * (1 - q), c * (1 + q))
        out[i0:i0 + len(seg)] += y * win[:len(seg)]
    return out


def noise(dur):
    return RNG.uniform(-1, 1, int(dur * SR))


def bell(f, dur, bright=1.0):
    """Glassy bell / coin tone (inharmonic partials, fast decay)."""
    t = t_(dur)
    s = np.zeros_like(t)
    for ratio, amp, dec in ((1, 1.0, 9), (2.0, 0.5 * bright, 14), (3.01, 0.32 * bright, 18),
                            (4.2, 0.18 * bright, 26), (5.43, 0.1 * bright, 34)):
        s += amp * np.sin(2 * np.pi * f * ratio * t) * np.exp(-t * dec)
    return s * env(len(t), a=0.0015, d=dur, s=0)


def mix(*parts):
    n = max(len(p[0]) + int(p[1] * SR) for p in parts)
    out = np.zeros(n)
    for sig, at, g in parts:
        i = int(at * SR)
        out[i:i + len(sig)] += sig * g
    return out


def echo(x, delay=0.085, fb=0.32, taps=3):
    out = np.concatenate([x, np.zeros(int(delay * SR * taps))])
    d = int(delay * SR)
    for k in range(1, taps + 1):
        out[k * d:k * d + len(x)] += x * (fb ** k)
    return out


# ---------------------------------------------------------------- SFX
def sfx_jump():
    # airy upward whoosh + a soft rising "bwip"
    dur = 0.26
    w = moving_bp(noise(dur), 700, 3200) * env(int(dur * SR), a=0.01, d=0.24, s=0)
    blip = sweep(320, 760, 0.12, "tri") * env(int(0.12 * SR), a=0.003, d=0.11, s=0)
    return mix((w, 0, 0.9), (blip, 0, 0.55))


def sfx_double_jump():
    # higher, brighter whoosh + sparkle "ting"
    dur = 0.3
    w = moving_bp(noise(dur), 1200, 5200) * env(int(dur * SR), a=0.008, d=0.28, s=0)
    blip = sweep(520, 1250, 0.11, "tri") * env(int(0.11 * SR), a=0.003, d=0.1, s=0)
    ting = bell(hz("E6"), 0.35, 0.8)
    return mix((w, 0, 0.8), (blip, 0, 0.5), (ting, 0.05, 0.35))


def sfx_bone():
    # coin-style "bling": two quick bright notes, a touch of shimmer
    a = bell(hz("B5"), 0.18)
    b = bell(hz("E6"), 0.42)
    sq = tone(hz("E6"), 0.09, "square") * env(int(0.09 * SR), a=0.002, d=0.08, s=0)
    return mix((a, 0, 0.7), (b, 0.055, 0.9), (sq, 0.055, 0.12))


def sfx_milestone():
    # bright rising arpeggio with an echo tail
    notes = ["C6", "E6", "G6", "C7"]
    parts = [(bell(hz(n), 0.45), i * 0.06, 0.8) for i, n in enumerate(notes)]
    return echo(mix(*parts), 0.09, 0.28, 2)


def sfx_combo():
    # fast glissando up + chord sparkle: "you're on fire"
    up = sweep(hz("C5"), hz("C7"), 0.22, "square") * env(int(0.22 * SR), a=0.004, d=0.22, s=0)
    up = bp(up, 300, 7000)
    chord = sum(bell(hz(n), 0.6, 0.9) for n in ("E6", "G6", "B6"))
    shimmer = moving_bp(noise(0.5), 6000, 9000, 0.25) * env(int(0.5 * SR), a=0.02, d=0.48, s=0)
    return echo(mix((up, 0, 0.35), (chord, 0.18, 0.5), (shimmer, 0.18, 0.25)), 0.1, 0.25, 2)


def sfx_powerup():
    # rising filtered-saw sweep into a bright major stab
    dur = 0.42
    saw = sweep(hz("C4"), hz("C6"), dur, "saw", curve=1.4)
    t = t_(dur)
    # opening filter, done in blocks
    filt = moving_bp(saw, 500, 5000, 0.6, 32) * env(len(t), a=0.01, d=dur, s=0.6, r=0.04)
    stab = sum(tone(hz(n), 0.32, "square") for n in ("C6", "E6", "G6")) / 3
    stab = bp(stab, 400, 6000) * env(int(0.32 * SR), a=0.003, d=0.3, s=0)
    sparkle = sum(bell(hz(n), 0.4) for n in ("G6", "C7"))
    return echo(mix((filt, 0, 0.6), (stab, dur - 0.02, 0.55), (sparkle, dur, 0.3)), 0.09, 0.25, 2)


def sfx_smash():
    # satisfying crunchy pop: punchy low thump + crackle + glassy bits
    thump = sweep(180, 50, 0.16) * env(int(0.16 * SR), a=0.002, d=0.15, s=0)
    crack = bp(noise(0.18), 1500, 9000) * np.exp(-t_(0.18) * 24)
    grit = bp(noise(0.25), 300, 1800) * np.exp(-t_(0.25) * 16)
    glass = mix(*[(bell(f, 0.2, 1.2), 0.012 * i, 0.4)
                  for i, f in enumerate((2400, 3100, 3700, 4500))])
    return mix((thump, 0, 1.0), (crack, 0, 0.55), (grit, 0, 0.45), (glass, 0.01, 0.35))


def sfx_hurt():
    # bouncy "bonk": soft thud + falling cartoon "bwomp"
    thud = sweep(150, 60, 0.14) * env(int(0.14 * SR), a=0.002, d=0.13, s=0)
    bwomp = sweep(620, 210, 0.24, "tri") * env(int(0.24 * SR), a=0.004, d=0.23, s=0)
    dust = bp(noise(0.12), 400, 2500) * np.exp(-t_(0.12) * 30)
    return mix((thud, 0, 0.9), (bwomp, 0.02, 0.5), (dust, 0, 0.3))


def sfx_hit():
    # crash at game over: heavier thud, noise splash, low falling tone
    thud = sweep(140, 40, 0.3) * env(int(0.3 * SR), a=0.002, d=0.28, s=0)
    splash = bp(noise(0.45), 800, 8000) * np.exp(-t_(0.45) * 9)
    fall = sweep(420, 90, 0.5, "saw") * env(int(0.5 * SR), a=0.004, d=0.48, s=0)
    fall = bp(fall, 80, 2500)
    return mix((thud, 0, 1.0), (splash, 0, 0.45), (fall, 0.03, 0.35))


def sfx_game_over():
    # short descending synth phrase, friendly not sad
    notes = [("G5", 0), ("E5", 0.16), ("C5", 0.32), ("G4", 0.5)]
    parts = []
    for n, at in notes:
        d = 0.5 if n == "G4" else 0.2
        s = (tone(hz(n), d, "square") * 0.4 + tone(hz(n), d, "sine")) * env(int(d * SR), a=0.004, d=d, s=0)
        parts.append((bp(s, 150, 5000), at, 0.7))
    return echo(mix(*parts), 0.12, 0.22, 2)


if __name__ == "__main__":
    for name, fn in [("jump", sfx_jump), ("double_jump", sfx_double_jump), ("bone", sfx_bone),
                     ("milestone", sfx_milestone), ("combo", sfx_combo), ("powerup", sfx_powerup),
                     ("smash", sfx_smash), ("hurt", sfx_hurt), ("hit", sfx_hit),
                     ("game_over", sfx_game_over)]:
        # frequent / long sounds a little quieter so they never tire the ear
        peak = {"jump": 0.75, "double_jump": 0.8, "game_over": 0.72, "hurt": 0.82}.get(name, 0.9)
        save(f"{name}.wav", fn(), peak)
