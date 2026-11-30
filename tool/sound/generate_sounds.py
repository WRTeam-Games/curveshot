"""Synthesizes every CurveShot sound effect and the music loop.

All audio in the game is made by this script from plain maths (oscillators,
filtered noise, envelopes), so it is original work under the project's MIT
licence. Output is deterministic: the same script always writes the same
files.

Usage (from the repo root):
    python3 tool/sound/generate_sounds.py

Needs numpy (scipy makes it much faster but is optional). ffmpeg is used to encode the music loop as FLAC; without it the
loop is written as WAV.
"""

from __future__ import annotations

import pathlib
import shutil
import subprocess
import wave

import numpy as np

try:
    from scipy.signal import lfilter
except ImportError:  # pragma: no cover - optional speed-up
    lfilter = None

RATE = 44100
OUT = pathlib.Path(__file__).resolve().parents[2] / "assets" / "audio"
RNG = np.random.default_rng(20261127)


# ---------------------------------------------------------------------------
# Building blocks
# ---------------------------------------------------------------------------


def t_axis(seconds: float) -> np.ndarray:
    return np.arange(int(seconds * RATE)) / RATE


def env_ad(n: int, attack: float, decay_power: float = 2.0) -> np.ndarray:
    """Fast attack, curved decay to zero over n samples."""
    a = max(1, int(attack * RATE))
    env = np.ones(n)
    env[:a] = np.linspace(0, 1, a)
    rest = n - a
    if rest > 0:
        env[a:] = np.linspace(1, 0, rest) ** decay_power
    return env


def sweep_phase(f0: float, f1: float, n: int, curve: float = 1.0) -> np.ndarray:
    """Phase for a frequency sweep from f0 to f1 (Hz)."""
    x = np.linspace(0, 1, n) ** curve
    freq = f0 + (f1 - f0) * x
    return 2 * np.pi * np.cumsum(freq) / RATE


def sine(phase: np.ndarray) -> np.ndarray:
    return np.sin(phase)


def square(phase: np.ndarray, duty: float = 0.5) -> np.ndarray:
    return np.where((phase / (2 * np.pi)) % 1 < duty, 1.0, -1.0)


def saw(phase: np.ndarray) -> np.ndarray:
    return 2 * ((phase / (2 * np.pi)) % 1) - 1


def tri(phase: np.ndarray) -> np.ndarray:
    return 2 * np.abs(saw(phase)) - 1


def noise(n: int) -> np.ndarray:
    return RNG.uniform(-1, 1, n)


def one_pole_lp(x: np.ndarray, cutoff) -> np.ndarray:
    """One-pole low-pass. cutoff may be a scalar or a per-sample array (Hz)."""
    if np.isscalar(cutoff) and lfilter is not None:
        k = 1 - np.exp(-2 * np.pi * cutoff / RATE)
        return lfilter([k], [1, -(1 - k)], x)
    cut = np.broadcast_to(np.asarray(cutoff, dtype=float), x.shape)
    k = 1 - np.exp(-2 * np.pi * cut / RATE)
    y = np.empty_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc += k[i] * (x[i] - acc)
        y[i] = acc
    return y


def one_pole_hp(x: np.ndarray, cutoff) -> np.ndarray:
    return x - one_pole_lp(x, cutoff)


def bandpass(x: np.ndarray, low, high) -> np.ndarray:
    return one_pole_lp(one_pole_hp(x, low), high)


def soft_clip(x: np.ndarray, drive: float = 1.0) -> np.ndarray:
    return np.tanh(x * drive) / np.tanh(drive)


def normalize(x: np.ndarray, peak: float = 0.9) -> np.ndarray:
    m = np.max(np.abs(x))
    return x if m == 0 else x / m * peak


def fade_edges(x: np.ndarray, ms: float = 3.0) -> np.ndarray:
    n = int(ms / 1000 * RATE)
    y = x.copy()
    y[:n] *= np.linspace(0, 1, n)
    y[-n:] *= np.linspace(1, 0, n)
    return y


def write_wav(name: str, x: np.ndarray, peak: float = 0.9) -> None:
    data = (normalize(x, peak) * 32767).astype("<i2")
    path = OUT / name
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(data.tobytes())
    print(f"wrote {path.relative_to(OUT.parents[1])} ({len(x) / RATE:.2f}s)")


# ---------------------------------------------------------------------------
# Sound effects
# ---------------------------------------------------------------------------


def sfx_flip() -> np.ndarray:
    n = int(0.2 * RATE)
    cutoff = np.linspace(600, 5200, n) ** 1.0
    whoosh = one_pole_lp(one_pole_hp(noise(n), 300), cutoff)
    tone = 0.35 * sine(sweep_phase(260, 820, n, 0.6))
    return fade_edges((whoosh * 1.6 + tone) * env_ad(n, 0.025, 1.6))


def sfx_scrape_loop() -> np.ndarray:
    seconds = 1.0
    n = int(seconds * RATE)
    grit = bandpass(noise(n + RATE // 10), 1800, 6500)
    crackle = (RNG.random(n + RATE // 10) > 0.985) * RNG.uniform(-1, 1, n + RATE // 10)
    x = grit * 0.7 + bandpass(crackle, 2000, 9000) * 2.5
    hum = 0.15 * saw(2 * np.pi * 90 * np.arange(n + RATE // 10) / RATE)
    x = x + one_pole_lp(hum, 600)
    # Crossfade the tail into the head so it loops without a click.
    fade = RATE // 10
    body = x[:n].copy()
    ramp = np.linspace(0, 1, fade)
    body[:fade] = body[:fade] * ramp + x[n : n + fade] * (1 - ramp)
    return body


def sfx_bad_hit() -> np.ndarray:
    n = int(0.3 * RATE)
    thump = sine(sweep_phase(180, 45, n, 0.4)) * env_ad(n, 0.002, 3)
    crunch = bandpass(noise(n), 400, 4000) * env_ad(n, 0.001, 6)
    zap = square(sweep_phase(900, 120, n, 0.5), 0.3) * env_ad(n, 0.001, 4) * 0.35
    return soft_clip(thump * 1.2 + crunch * 0.9 + zap, 2.0)


def sfx_good_hit() -> np.ndarray:
    seg = int(0.22 * RATE)
    notes = [523.25, 392.0]  # C5 then G4: a little "aww"
    parts = []
    for f in notes:
        ph = sweep_phase(f, f * 0.97, seg)
        parts.append((tri(ph) * 0.7 + sine(ph * 2) * 0.15) * env_ad(seg, 0.01, 1.5))
    x = np.concatenate(parts)
    return fade_edges(one_pole_lp(x, 3500))


def sfx_prop_wood() -> np.ndarray:
    n = int(0.28 * RATE)
    x = bandpass(noise(n), 150, 1800) * env_ad(n, 0.001, 5)
    for delay in (0.0, 0.035, 0.08):
        d = int(delay * RATE)
        m = int(0.04 * RATE)
        knock = sine(sweep_phase(320, 160, m)) * env_ad(m, 0.001, 3)
        x[d : d + m] += knock * 0.8
    return soft_clip(x, 1.5)


def sfx_prop_glass() -> np.ndarray:
    n = int(0.5 * RATE)
    x = bandpass(noise(n), 3000, 12000) * env_ad(n, 0.001, 8) * 0.8
    for _ in range(9):
        start = int(RNG.uniform(0, 0.18) * RATE)
        m = int(RNG.uniform(0.08, 0.25) * RATE)
        f = RNG.uniform(2500, 6500)
        ping = sine(2 * np.pi * f * np.arange(m) / RATE) * env_ad(m, 0.001, 3)
        end = min(n, start + m)
        x[start:end] += ping[: end - start] * RNG.uniform(0.2, 0.5)
    return fade_edges(x)


def sfx_prop_metal() -> np.ndarray:
    n = int(0.6 * RATE)
    t = np.arange(n) / RATE
    ratios = [1.0, 2.76, 5.4, 8.93]
    x = sum(np.sin(2 * np.pi * 210 * r * t) / (i + 1) for i, r in enumerate(ratios))
    x = x * env_ad(n, 0.001, 3) + bandpass(noise(n), 800, 5000) * env_ad(n, 0.001, 10)
    return fade_edges(x)


def sfx_target() -> np.ndarray:
    n = int(0.7 * RATE)
    t = np.arange(n) / RATE
    bell = (
        np.sin(2 * np.pi * 1318.5 * t)
        + 0.5 * np.sin(2 * np.pi * 1318.5 * 2.01 * t)
        + 0.25 * np.sin(2 * np.pi * 1318.5 * 3.0 * t)
    )
    click = bandpass(noise(n), 2000, 8000) * env_ad(n, 0.0005, 20)
    return fade_edges(bell * env_ad(n, 0.002, 2.5) + click)


def sfx_shield_loss() -> np.ndarray:
    n = int(0.55 * RATE)
    ph = sweep_phase(220, 55, n, 0.7)
    buzz = soft_clip(saw(ph) + 0.6 * square(ph * 1.01), 3)
    buzz = one_pole_lp(buzz, np.linspace(4000, 500, n))
    boom = sine(sweep_phase(90, 30, n, 0.5)) * env_ad(n, 0.002, 2)
    return fade_edges((buzz * 0.6 + boom) * env_ad(n, 0.003, 1.4))


def sfx_combo_step() -> np.ndarray:
    n = int(0.12 * RATE)
    ph = sweep_phase(880, 1320, n, 0.3)
    x = (square(ph, 0.25) * 0.5 + sine(ph * 2) * 0.3) * env_ad(n, 0.002, 2)
    return fade_edges(one_pole_lp(x, 7000))


def sfx_milestone() -> np.ndarray:
    notes = [523.25, 659.25, 783.99, 1046.5]  # C E G C
    step = int(0.09 * RATE)
    n = step * len(notes) + int(0.5 * RATE)
    x = np.zeros(n)
    for i, f in enumerate(notes):
        m = n - i * step
        ph = 2 * np.pi * f * np.arange(m) / RATE
        voice = (square(ph, 0.5) * 0.3 + tri(ph) * 0.7) * env_ad(m, 0.003, 3)
        x[i * step :] += voice
    return fade_edges(one_pole_lp(x, 6000))


def sfx_shot() -> np.ndarray:
    """The opening gunshot: a sharp crack, a low boom and a short tail."""
    n = int(0.6 * RATE)
    crack = one_pole_hp(noise(n), 1500) * env_ad(n, 0.0005, 14)
    boom = sine(sweep_phase(160, 38, n, 0.35)) * env_ad(n, 0.001, 3)
    tail = bandpass(noise(n), 300, 2500) * env_ad(n, 0.004, 4) * 0.5
    return fade_edges(soft_clip(crack * 1.4 + boom * 1.1 + tail, 2.2))


def sfx_ui_click() -> np.ndarray:
    n = int(0.05 * RATE)
    x = sine(sweep_phase(1800, 900, n)) * env_ad(n, 0.0005, 4)
    return fade_edges(x, 1)


def sfx_ui_confirm() -> np.ndarray:
    seg = int(0.08 * RATE)
    a = tri(sweep_phase(660, 660, seg)) * env_ad(seg, 0.002, 2)
    b_len = int(0.18 * RATE)
    b = tri(sweep_phase(990, 990, b_len)) * env_ad(b_len, 0.002, 2)
    return fade_edges(np.concatenate([a, b]))


# ---------------------------------------------------------------------------
# Music: a 16-bar synthwave loop at 120 BPM (32 s), seamless.
# ---------------------------------------------------------------------------


def note_hz(midi: float) -> float:
    return 440.0 * 2 ** ((midi - 69) / 12)


def music_loop() -> np.ndarray:
    bpm = 120
    beat = 60 / bpm
    bars = 16
    total = int(bars * 4 * beat * RATE)
    out = np.zeros(total + RATE)  # tail room, folded back for the loop

    def place(start_s: float, sig: np.ndarray, gain: float) -> None:
        s = int(start_s * RATE)
        out[s : s + len(sig)] += sig * gain

    # Chords (root midi) per bar, 4-bar progression: Am F C G.
    prog = [57, 53, 48, 55]
    minor = {57}
    sixteenth = beat / 4

    for bar in range(bars):
        root = prog[bar % 4]
        third = 3 if root in minor else 4
        chord = [root, root + third, root + 7, root + 12]
        bar_t = bar * 4 * beat

        # Bass: driving eighth notes, low-passed saw.
        for i in range(8):
            n = int(beat / 2 * RATE * 0.9)
            ph = 2 * np.pi * note_hz(root - 24) * np.arange(n) / RATE
            sig = one_pole_lp(saw(ph) + 0.4 * square(ph), 700) * env_ad(n, 0.004, 0.8)
            place(bar_t + i * beat / 2, sig, 0.32)

        # Arpeggio: sixteenths over the chord, square lead, enters at bar 4.
        if bar >= 4:
            for i in range(16):
                f = note_hz(chord[i % 4] + 12)
                n = int(sixteenth * RATE * 0.8)
                ph = 2 * np.pi * f * np.arange(n) / RATE
                sig = one_pole_lp(square(ph, 0.3), 3200) * env_ad(n, 0.002, 2)
                place(bar_t + i * sixteenth, sig, 0.10)

        # Pad: soft detuned saws holding the chord.
        n = int(4 * beat * RATE)
        pad = np.zeros(n)
        for m in chord[:3]:
            for det in (-0.08, 0.08):
                ph = 2 * np.pi * note_hz(m + det) * np.arange(n) / RATE
                pad += saw(ph)
        pad = one_pole_lp(pad, 1200)
        pad_env = np.minimum(1, np.linspace(0, 8, n)) * np.minimum(1, np.linspace(8, 0, n))
        place(bar_t, pad * pad_env, 0.035)

        # Drums: kick on every beat, snare on 2 and 4, hats on off-beats.
        for b in range(4):
            kn = int(0.25 * RATE)
            kick = sine(sweep_phase(140, 40, kn, 0.3)) * env_ad(kn, 0.001, 3)
            place(bar_t + b * beat, kick, 0.55)
            if b in (1, 3) and bar >= 2:
                sn = int(0.18 * RATE)
                snare = bandpass(noise(sn), 900, 7000) * env_ad(sn, 0.001, 4)
                snare += 0.4 * sine(sweep_phase(220, 160, sn)) * env_ad(sn, 0.001, 6)
                place(bar_t + b * beat, snare, 0.28)
            hn = int(0.04 * RATE)
            hat = one_pole_hp(noise(hn), 7000) * env_ad(hn, 0.0005, 4)
            place(bar_t + b * beat + beat / 2, hat, 0.12)

    # Fold the tail into the start so the loop is seamless.
    tail = out[total:]
    out = out[:total]
    out[: len(tail)] += tail
    return soft_clip(out, 1.2)


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    sfx = {
        "flip.wav": sfx_flip,
        "scrape_loop.wav": sfx_scrape_loop,
        "bad_hit.wav": sfx_bad_hit,
        "good_hit.wav": sfx_good_hit,
        "prop_wood.wav": sfx_prop_wood,
        "prop_glass.wav": sfx_prop_glass,
        "prop_metal.wav": sfx_prop_metal,
        "target.wav": sfx_target,
        "shield_loss.wav": sfx_shield_loss,
        "combo_step.wav": sfx_combo_step,
        "milestone.wav": sfx_milestone,
        "shot.wav": sfx_shot,
        "ui_click.wav": sfx_ui_click,
        "ui_confirm.wav": sfx_ui_confirm,
    }
    for name, fn in sfx.items():
        write_wav(name, fn())

    music = music_loop()
    wav_path = OUT / "music_loop.wav"
    write_wav("music_loop.wav", music, peak=0.8)
    if shutil.which("ffmpeg"):
        flac = OUT / "music_loop.flac"
        subprocess.run(
            ["ffmpeg", "-y", "-loglevel", "error", "-i", str(wav_path),
             "-compression_level", "12", str(flac)],
            check=True,
        )
        wav_path.unlink()
        print(f"encoded {flac.name}")


if __name__ == "__main__":
    main()
