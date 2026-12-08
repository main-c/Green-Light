#!/usr/bin/env python3
"""Generates every sound effect of the app (no third-party audio, no copyright).

Pure standard library: additive / FM synthesis, envelopes, pitch sweeps and
filtered noise. Output: small mono 16-bit WAV files in app/assets/sounds/.

    python3 -I tools/make_sounds.py
"""
import math
import os
import random
import struct
import wave

RATE = 22050
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'app',
                   'assets', 'sounds')
TAU = 2 * math.pi
rng = random.Random(42)  # deterministic output


# --------------------------------------------------------------- helpers

def buf(seconds):
    return [0.0] * int(seconds * RATE)


def midi(n):
    return 440.0 * 2 ** ((n - 69) / 12)


def mix(dst, src, at=0.0, gain=1.0):
    start = int(at * RATE)
    if start + len(src) > len(dst):
        dst.extend([0.0] * (start + len(src) - len(dst)))
    for i, v in enumerate(src):
        dst[start + i] += v * gain
    return dst


def env_adsr(n, a=0.005, d=0.08, s=0.6, r=0.1):
    """Attack/decay/sustain/release envelope over n samples."""
    a, d, r = int(a * RATE), int(d * RATE), int(r * RATE)
    out = []
    for i in range(n):
        if i < a:
            v = i / max(a, 1)
        elif i < a + d:
            v = 1 - (1 - s) * (i - a) / max(d, 1)
        else:
            v = s
        if i > n - r:
            v *= max(0.0, (n - i) / max(r, 1))
        out.append(v)
    return out


def env_perc(n, attack=0.003, decay=6.0):
    """Percussive envelope: fast attack, exponential decay (decay = 1/s)."""
    a = int(attack * RATE)
    return [i / a if i < a else math.exp(-decay * (i - a) / RATE)
            for i in range(n)]


def bell(freq, seconds, decay=7.0, bright=1.0, fm=True):
    """Bell / chime: sine + inharmonic partials + light FM shimmer."""
    n = int(seconds * RATE)
    env = env_perc(n, 0.002, decay)
    partials = [(1.0, 1.0), (2.0, 0.35 * bright), (3.01, 0.12 * bright),
                (4.2, 0.06 * bright)]
    out = []
    for i in range(n):
        t = i / RATE
        mod = (0.8 * math.exp(-12 * t) * math.sin(TAU * freq * 3.5 * t)
               if fm else 0.0)
        v = 0.0
        for ratio, amp in partials:
            # upper partials die faster: brighter attack, softer tail
            v += amp * math.exp(-decay * (ratio - 1) * 0.6 * t) * math.sin(
                TAU * freq * ratio * t + mod)
        out.append(v * env[i])
    return out


def tone(freq_fn, seconds, harmonics, env):
    """Additive tone with a time-varying frequency freq_fn(t)."""
    n = int(seconds * RATE)
    phase, out = 0.0, []
    for i in range(n):
        phase += TAU * freq_fn(i / RATE) / RATE
        v = sum(a * math.sin(k * phase) for k, a in harmonics)
        out.append(v * env[i])
    return out


def svf_noise(seconds, cutoff_fn, q=0.6, env=None):
    """White noise through a state-variable band-pass with moving cutoff."""
    n = int(seconds * RATE)
    low = band = 0.0
    out = []
    for i in range(n):
        f = 2 * math.sin(math.pi * min(cutoff_fn(i / RATE), RATE / 6) / RATE)
        x = rng.uniform(-1, 1)
        low += f * band
        high = x - low - q * band
        band += f * high
        out.append(band * (env[i] if env else 1.0))
    return out


def lowpass(sig, cutoff):
    a = 1 - math.exp(-TAU * cutoff / RATE)
    y, out = 0.0, []
    for v in sig:
        y += a * (v - y)
        out.append(y)
    return out


def click(freqs, seconds=0.03, noise=0.5, decay=180.0):
    """Mechanical click: noise burst + decaying resonances."""
    n = int(seconds * RATE)
    out = []
    for i in range(n):
        t = i / RATE
        e = math.exp(-decay * t)
        v = noise * rng.uniform(-1, 1) * math.exp(-decay * 2.5 * t)
        v += sum(math.sin(TAU * f * t) for f in freqs) / len(freqs)
        out.append(v * e)
    return out


def finish(sig, peak=0.85, fade_in=0.001, fade_out=0.006):
    """Soft-clip, normalise, and fade both ends to avoid clicks."""
    sig = [math.tanh(1.2 * v) for v in sig]
    m = max(abs(v) for v in sig) or 1.0
    sig = [v * peak / m for v in sig]
    for f, idx in ((int(fade_in * RATE), lambda i: i),
                   (int(fade_out * RATE), lambda i: -1 - i)):
        for i in range(min(f, len(sig))):
            sig[idx(i)] *= i / f
    return sig


def save(name, sig, peak=0.85):
    sig = finish(sig, peak)
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, name + '.wav')
    with wave.open(path, 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b''.join(
            struct.pack('<h', int(max(-1, min(1, v)) * 32767)) for v in sig))
    print(f'{name + ".wav":18} {len(sig) / RATE:5.2f} s  '
          f'{os.path.getsize(path) / 1024:5.1f} KB')


# ---------------------------------------------------------------- sounds

# Major pentatonic so every combo step sounds pleasant: C5 D5 E5 G5 A5 C6 D6 E6
COMBO_SCALE = [72, 74, 76, 79, 81, 84, 86, 88]


def correct(step):
    """Bright two-note chime, a fifth apart; rises with the combo."""
    n = COMBO_SCALE[step]
    s = buf(0.43)
    mix(s, bell(midi(n), 0.2, decay=14), 0.0, 0.8)
    mix(s, bell(midi(n + 7), 0.36, decay=12), 0.065, 1.0)
    return s


def wrong():
    """Soft low "bonk": rounded tone gliding down, quick decay."""
    n = int(0.32 * RATE)
    env = env_perc(n, 0.004, 11)
    s = tone(lambda t: 95 + 110 * math.exp(-18 * t), 0.32,
             [(1, 1.0), (2, 0.25), (3, 0.08)], env)
    # a tiny wooden knock on the attack
    mix(s, click([420, 640], 0.025, noise=0.2, decay=140), 0, 0.35)
    return lowpass(s, 1400)


def heart_break():
    """Glass crack, then a sad sliding three-note descent."""
    s = buf(0.75)
    crack = svf_noise(0.06, lambda t: 5200 - 30000 * t, q=0.3,
                      env=env_perc(int(0.06 * RATE), 0.001, 60))
    mix(s, crack, 0, 0.7)
    mix(s, click([2400, 3700], 0.04, noise=0.6, decay=90), 0.02, 0.5)
    for k, (note, at, dur) in enumerate([(74, 0.07, 0.17), (69, 0.22, 0.17),
                                         (65, 0.37, 0.36)]):
        f0 = midi(note)
        bend = 0.06 if k == 2 else 0.02
        n = int(dur * RATE)

        def fn(t, f0=f0, dur=dur, bend=bend):
            vib = 1 + 0.012 * math.sin(TAU * 6 * t)
            return f0 * vib * (1 - bend * (t / dur) ** 2)
        e = env_adsr(n, 0.01, 0.05, 0.7, 0.08 if k < 2 else 0.25)
        mix(s, tone(fn, dur, [(1, 1.0), (3, 0.18), (5, 0.06)], e), at, 0.6)
    return lowpass(s, 4200)


def tick(high=False):
    f = [2600, 4100] if high else [1900, 3200]
    return click(f, 0.05, noise=0.4, decay=150)


def tick_fast():
    """Two higher ticks half a second apart: the clock speeds up."""
    s = buf(0.56)
    mix(s, tick(True), 0.0)
    mix(s, tick(True), 0.5, 0.9)
    return s


def whoosh():
    n = int(0.36 * RATE)
    env = [math.sin(math.pi * (i / n)) ** 1.6 for i in range(n)]
    return svf_noise(0.36, lambda t: 350 + 2600 * math.sin(math.pi * t / 0.36)
                     ** 2, q=0.9, env=env)


def chip(freq, seconds, duty=0.25):
    """Soft "8-bit" pulse note (band-limited: a few harmonics only)."""
    n = int(seconds * RATE)
    harm = [(k, math.sin(math.pi * k * duty) / k) for k in range(1, 9)]
    return tone(lambda t: freq * (1 + 0.006 * math.sin(TAU * 5.5 * t)),
                seconds, harm, env_adsr(n, 0.004, 0.06, 0.55, 0.06))


def jingle():
    """Short end-of-game jingle: C E G C arpeggio, last note rings."""
    s = buf(1.0)
    notes = [(72, 0.0, 0.11), (76, 0.1, 0.11), (79, 0.2, 0.11),
             (84, 0.3, 0.5)]
    for n_, at, dur in notes:
        mix(s, chip(midi(n_), dur), at, 0.55)
        mix(s, bell(midi(n_ + 12), dur + 0.15, decay=10, bright=0.5), at,
            0.25)
    return lowpass(s, 6000)


def brass(freq, seconds, sustain=0.75):
    """Brass-like tone: bright saw-ish harmonics, slow-ish attack, vibrato."""
    n = int(seconds * RATE)
    harm = [(k, 1 / k ** 1.1) for k in range(1, 10)]

    def fn(t):
        return freq * (1 + 0.008 * min(1, t * 4) * math.sin(TAU * 5.2 * t))
    return lowpass(tone(fn, seconds, harm,
                        env_adsr(n, 0.025, 0.08, sustain, 0.12)), 3200)


def fanfare():
    """Victory fanfare: ta-ta-ta TAAA with harmony and a final chord."""
    s = buf(1.6)
    lead = [(67, 0.0, 0.12), (67, 0.13, 0.12), (67, 0.26, 0.12),
            (72, 0.40, 0.25), (76, 0.66, 0.14), (79, 0.82, 0.75)]
    for n_, at, dur in lead:
        mix(s, brass(midi(n_), dur), at, 0.5)
        mix(s, brass(midi(n_ - 5 if n_ != 79 else n_ - 3), dur), at, 0.28)
    # final C major chord underneath + sparkle
    for n_ in (60, 64, 67):
        mix(s, brass(midi(n_), 0.75, 0.6), 0.82, 0.18)
    mix(s, bell(midi(91), 0.6, decay=6, bright=0.6), 0.82, 0.25)
    return s


def level_up():
    """Bright "ding" with a quick upward shimmer."""
    s = buf(0.8)
    for k, n_ in enumerate((84, 88, 91)):
        mix(s, bell(midi(n_), 0.25, decay=16, bright=0.6), 0.035 * k, 0.35)
    mix(s, bell(midi(96), 0.7, decay=5.5), 0.11, 0.9)
    mix(s, bell(midi(103), 0.5, decay=8, bright=0.3), 0.11, 0.25)
    return s


def horn():
    """Friendly double "beep-beep" of a small car: two-tone horn."""
    s = buf(0.48)
    for at, dur in ((0.0, 0.13), (0.2, 0.24)):
        n = int(dur * RATE)
        e = env_adsr(n, 0.012, 0.03, 0.85, 0.04)
        for f, g in ((523, 0.6), (659, 0.5)):  # C5 + E5: cheerful major third
            harm = [(k, (1 / k) * (1 if k % 2 else 0.35)) for k in range(1, 10)]
            mix(s, tone(lambda t, f=f: f * (0.97 + 0.03 * min(1, t * 40)),
                        dur, harm, e), at, g)
    return lowpass(lowpass(s, 2600), 3500)


def turn_signal():
    """Car indicator relay: "tic ... tac" twice."""
    s = buf(1.1)
    for k in range(2):
        mix(s, click([1350, 2900], 0.04, noise=0.55, decay=120), 0.66 * k)
        mix(s, click([900, 2100], 0.04, noise=0.45, decay=120),
            0.66 * k + 0.33, 0.8)
    return s


def main():
    for i in range(len(COMBO_SCALE)):
        save(f'correct_{i}', correct(i))
    save('wrong', wrong(), peak=0.6)
    save('heart_break', heart_break(), peak=0.75)
    save('tick', tick(), peak=0.55)
    save('tick_fast', tick_fast(), peak=0.6)
    save('whoosh', whoosh(), peak=0.55)
    save('jingle', jingle(), peak=0.75)
    save('fanfare', fanfare(), peak=0.8)
    save('level_up', level_up(), peak=0.75)
    save('horn', horn(), peak=0.7)
    save('turn_signal', turn_signal(), peak=0.6)
    total = sum(os.path.getsize(os.path.join(OUT, f))
                for f in os.listdir(OUT) if f.endswith('.wav'))
    print(f'total: {total / 1024:.1f} KB')


if __name__ == '__main__':
    main()
