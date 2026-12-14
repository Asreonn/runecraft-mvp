#!/usr/bin/env python3
"""Ear — an independent listening critic for the SFX V2 work (Claude, 14 Dec 2026).

User (14 Dec): "Find another multimodal sound AI on OpenRouter; let them progress iteratively." Neon makes a sound,
Ear listens to it (actual audio, plus the matching VFX frame when there is one) and returns a short structured
critique against the SFX_V2 brief; Neon revises and asks again. Ear never sees older sounds.

    python3 tools/audio_factory/v2/listen.py SOUND.ogg --id fire_hit --brief "text of the SFX_V2 entry" \
        [--image FRAME.png] [--model qwen/qwen3.8-omni-flash] [--out REVIEW.json]

Prints JSON: {"score": 1-10, "natural": 1-10, "matches_visual": 1-10 | null, "electronic_feel": bool,
"hears": "...", "issues": [...], "fixes": [...], "verdict": "keep" | "revise" | "redo"}.
Every call is appended to tests/artifacts/audio_v2/ear_log.jsonl (model, sound sha, verdict). The OpenRouter key is
read from ~/.pi/agent/auth.json and never printed.
"""
from __future__ import annotations

import argparse
import base64
import hashlib
import json
import os
import subprocess
import sys
import time
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
LOG = ROOT / "tests" / "artifacts" / "audio_v2" / "ear_log.jsonl"
SCRATCH = ROOT / "tests" / "artifacts" / "audio_v2" / "ear_tmp"
DEFAULT_MODEL = "qwen/qwen3.8-omni-flash"        # native audio understanding, ~$0.0005 a review
FALLBACK_MODEL = "nvidia/nemotron-3-nano-omni-30b-a3b-reasoning:free"   # OpenRouter still needs >= $0.50 balance for audio

SYSTEM = """You are Ear, a strict sound-design critic for a cozy-but-punchy voxel tower defense game (RuneCraft).
House rules for every sound: natural and acoustic (recorded sources: stone, wood, water, fire, ice, wind, cloth,
metal, glass, voices of creatures; acoustic instruments) — NOT electronic, no synth zaps, no sci-fi lasers, no
8-bit, no obvious oscillator tones. Short, readable, layered (transient + body + tail), matched to what the player
sees. Judge ONLY the audio you hear (and the image, when given) against the brief. Be concrete: name what you hear
(e.g. "dry wood knock, then a high hiss"), what is wrong, and how to fix it in production terms (EQ bands in Hz,
lengths in ms, which layer to add/remove, pitch in semitones). Never praise vaguely.
Reply with ONLY a JSON object, no prose around it:
{"score": int 1-10, "natural": int 1-10, "matches_visual": int 1-10 or null, "electronic_feel": bool,
 "hears": str, "issues": [str], "fixes": [str], "verdict": "keep"|"revise"|"redo"}
"keep" needs score >= 8, natural >= 8 and electronic_feel false."""


def _key() -> str:
    auth = json.loads((Path.home() / ".pi" / "agent" / "auth.json").read_text())
    return str(auth["openrouter"]["key"])


def _wav_b64(path: Path) -> str:
    SCRATCH.mkdir(parents=True, exist_ok=True)
    out = SCRATCH / (hashlib.sha1(str(path).encode()).hexdigest()[:12] + ".wav")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(path), "-ac", "1", "-ar", "24000", str(out)], check=True)
    data = base64.b64encode(out.read_bytes()).decode()
    out.unlink(missing_ok=True)
    return data


def _img_b64(path: Path) -> str:
    return base64.b64encode(path.read_bytes()).decode()


def ask(sound: Path, sid: str, brief: str, image: Path | None, model: str) -> dict:
    content: list = [{"type": "text", "text": f"Sound id: {sid}\nBrief (SFX_V2):\n{brief}\n\nListen to the attached "
                                             "sound" + (" and look at the frame of the visual it plays with." if image else ".")}]
    content.append({"type": "input_audio", "input_audio": {"data": _wav_b64(sound), "format": "wav"}})
    if image is not None:
        content.append({"type": "image_url", "image_url": {"url": "data:image/png;base64," + _img_b64(image)}})
    body = {"model": model, "temperature": 0.2, "max_tokens": 900,
            "messages": [{"role": "system", "content": SYSTEM}, {"role": "user", "content": content}]}
    req = urllib.request.Request("https://openrouter.ai/api/v1/chat/completions", data=json.dumps(body).encode(),
                                 headers={"Authorization": "Bearer " + _key(), "Content-Type": "application/json",
                                          "X-Title": "sfx-review"})
    resp = json.load(urllib.request.urlopen(req, timeout=180))
    text = resp["choices"][0]["message"]["content"] or ""
    if isinstance(text, list):
        text = "".join(p.get("text", "") for p in text if isinstance(p, dict))
    s, e = text.find("{"), text.rfind("}")
    review = json.loads(text[s:e + 1])
    review["model"] = model
    return review


def main(argv) -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("sound")
    ap.add_argument("--id", required=True)
    ap.add_argument("--brief", required=True)
    ap.add_argument("--image")
    ap.add_argument("--model", default=DEFAULT_MODEL)
    ap.add_argument("--out")
    a = ap.parse_args(argv)
    sound = Path(a.sound)
    image = Path(a.image) if a.image else None
    review = None
    for model in (a.model, FALLBACK_MODEL):
        for attempt in range(2):
            try:
                review = ask(sound, a.id, a.brief, image, model)
                break
            except Exception as exc:  # network / parse: retry once, then the fallback model
                print(f"ear: {model} attempt {attempt + 1} failed: {type(exc).__name__}: {str(exc)[:160]}", file=sys.stderr)
                time.sleep(3)
        if review is not None:
            break
    if review is None:
        return 1
    LOG.parent.mkdir(parents=True, exist_ok=True)
    with LOG.open("a") as f:
        f.write(json.dumps({"t": time.time(), "id": a.id, "file": str(sound), "sha": hashlib.sha256(sound.read_bytes()).hexdigest()[:16],
                            "model": review.get("model"), "score": review.get("score"), "verdict": review.get("verdict")}) + "\n")
    out = json.dumps(review, ensure_ascii=False, indent=1)
    if a.out:
        Path(a.out).write_text(out + "\n")
    print(out)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
