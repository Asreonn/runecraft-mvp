#!/usr/bin/env python3
"""Self-check for the SFX V2 work (Claude, 14 Dec 2026). User: "then let Neon iterate by itself" (the OpenRouter
listener needs credit). Neon judges each of its own sounds from what this prints and draws, revises, and checks again.

    python3 tools/audio_factory/v2/self_check.py SOUND.ogg [--target-ms 300] [--out-dir tests/artifacts/audio_v2/self]

Writes <out-dir>/<name>_spec.png (log-frequency spectrogram, 0–24 kHz) and <name>_wave.png (waveform), prints JSON:
duration_ms, peak_dbfs, true_peak_dbtp, lufs_i, attack_ms (start → peak), tail_ms (peak → −40 dB), centroid_hz,
flatness (0 tonal … 1 noisy, median over frames), tonal_ratio (energy share of the strongest narrow spectral line),
steady_tone_ms (longest run in which one narrow line stays within ±1 % pitch — a sustained pure tone is the typical
"electronic" tell), sample_rate, channels, and "flags": the house-rule checks that failed.
"""
from __future__ import annotations

import argparse
import json
import re
import subprocess
import sys
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[3]
SR = 48000


def _probe(path: Path) -> dict:
    out = subprocess.run(["ffprobe", "-v", "error", "-select_streams", "a:0", "-show_entries",
                          "stream=sample_rate,channels", "-of", "json", str(path)], capture_output=True, text=True).stdout
    s = json.loads(out or "{}").get("streams", [{}])[0]
    return {"sample_rate": int(s.get("sample_rate", 0) or 0), "channels": int(s.get("channels", 0) or 0)}


def _decode(path: Path) -> np.ndarray:
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(path), "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, dtype=np.float32).copy()


def _loudness(path: Path) -> tuple[float, float]:
    err = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-i", str(path), "-af", "ebur128=peak=true", "-f", "null", "-"],
                         capture_output=True, text=True).stderr
    i = re.findall(r"I:\s+(-?[\d.]+|-inf) LUFS", err)
    tp = re.findall(r"Peak:\s+(-?[\d.]+|-inf) dBFS", err)
    f = lambda v: float(v) if v not in ("-inf", "") else -120.0
    return (f(i[-1]) if i else -120.0, f(tp[-1]) if tp else -120.0)


def _pictures(path: Path, out_dir: Path) -> tuple[str, str]:
    out_dir.mkdir(parents=True, exist_ok=True)
    spec = out_dir / f"{path.stem}_spec.png"
    wave = out_dir / f"{path.stem}_wave.png"
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(path), "-lavfi",
                    "showspectrumpic=s=1024x512:mode=combined:scale=log:fscale=log:legend=1", str(spec)], check=True)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(path), "-lavfi",
                    "showwavespic=s=1024x200:split_channels=0:colors=white", str(wave)], check=True)
    return str(spec.relative_to(ROOT)) if spec.is_relative_to(ROOT) else str(spec), \
        str(wave.relative_to(ROOT)) if wave.is_relative_to(ROOT) else str(wave)


def analyse(path: Path, target_ms: float | None, out_dir: Path) -> dict:
    x = _decode(path)
    info = _probe(path)
    res: dict = {"file": str(path), **info, "duration_ms": round(len(x) / SR * 1000.0, 1)}
    if len(x) == 0:
        res["flags"] = ["empty"]
        return res
    a = np.abs(x)
    peak_i = int(np.argmax(a))
    peak = float(a[peak_i]) or 1e-9
    res["peak_dbfs"] = round(20 * np.log10(peak), 2)
    lufs, tp = _loudness(path)
    res["lufs_i"], res["true_peak_dbtp"] = lufs, tp
    env = np.convolve(a, np.ones(240) / 240, mode="same")                       # 5 ms envelope
    start = int(np.argmax(env > peak * 0.03))
    res["attack_ms"] = round((peak_i - start) / SR * 1000.0, 1)
    after = np.nonzero(env[peak_i:] > peak * 0.01)[0]                           # −40 dB
    res["tail_ms"] = round((after[-1] if len(after) else 0) / SR * 1000.0, 1)
    # frames: 2048 / hop 512
    n, hop = 2048, 512
    if len(x) < n:
        x = np.pad(x, (0, n - len(x)))
    frames = np.lib.stride_tricks.sliding_window_view(x, n)[::hop] * np.hanning(n)
    mag = np.abs(np.fft.rfft(frames, axis=1)) + 1e-12
    freqs = np.fft.rfftfreq(n, 1 / SR)
    energy = (mag ** 2).sum(axis=1)
    live = energy > energy.max() * 1e-3
    if not live.any():
        live[:] = True
    m = mag[live]
    res["centroid_hz"] = round(float(((m * freqs).sum(axis=1) / m.sum(axis=1)).mean()), 0)
    flat = np.exp(np.log(m).mean(axis=1)) / m.mean(axis=1)
    res["flatness"] = round(float(np.median(flat)), 3)
    p = m ** 2
    top = p.argmax(axis=1)
    line = np.array([p[i, max(0, t - 2):t + 3].sum() for i, t in enumerate(top)])
    res["tonal_ratio"] = round(float((line / p.sum(axis=1)).mean()), 3)
    f0 = freqs[top]
    strong = (line / p.sum(axis=1)) > 0.35
    best = run = 0
    for i in range(1, len(f0)):
        if strong[i] and strong[i - 1] and abs(f0[i] - f0[i - 1]) <= 0.01 * max(f0[i], 1.0):
            run += 1
            best = max(best, run)
        else:
            run = 0
    res["steady_tone_ms"] = round(best * hop / SR * 1000.0, 1)
    res["spectrogram"], res["waveform"] = _pictures(path, out_dir)
    flags = []
    if info["sample_rate"] and info["sample_rate"] != 48000: flags.append(f"sample_rate {info['sample_rate']} (want 48000)")
    if tp > -1.0: flags.append(f"true peak {tp} dBTP (want <= -1)")
    if res["steady_tone_ms"] >= 150: flags.append(f"steady pure tone {res['steady_tone_ms']} ms (electronic tell)")
    if res["tonal_ratio"] >= 0.5 and res["flatness"] < 0.05: flags.append("one narrow line dominates (synth-like)")
    if res["attack_ms"] > 80 and (target_ms or 1000) <= 400: flags.append(f"soft attack {res['attack_ms']} ms for a short event")
    if target_ms and abs(res["duration_ms"] - target_ms) > max(80.0, target_ms * 0.35):
        flags.append(f"length {res['duration_ms']} ms vs target {target_ms:.0f} ms")
    if len(after) and env[-1] > peak * 0.05: flags.append("ends abruptly (no tail fade)")
    res["flags"] = flags
    return res


def main(argv) -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("sound")
    ap.add_argument("--target-ms", type=float)
    ap.add_argument("--out-dir", default=str(ROOT / "tests" / "artifacts" / "audio_v2" / "self"))
    a = ap.parse_args(argv)
    print(json.dumps(analyse(Path(a.sound), a.target_ms, Path(a.out_dir)), ensure_ascii=False, indent=1))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
