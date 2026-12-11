#!/usr/bin/env python3
"""Provider-reported Codex token usage per session (no estimates).

    python3 tools/agents/codex_usage.py THREAD_ID[:label] ...   -> JSON list on stdout

Looks the session rollout up under ~/.codex-account*/sessions and reports the LAST `token_count` event
(total_token_usage: input, cached input, output, reasoning) plus the cache-hit ratio = cached / input.
A session without a token_count event is reported as "unavailable" — never estimated."""
import json
import sys
from pathlib import Path


def find(thread):
    # all ~/.codex-account*/sessions symlink to one shared history, so the account is not derivable from the path;
    # the caller's label records which account ran the session
    seen = set()
    for acct in sorted(Path.home().glob(".codex-account*")):
        root = (acct / "sessions").resolve()
        if root in seen:
            continue
        seen.add(root)
        for f in root.rglob(f"*{thread}*.jsonl"):
            return None, f
    return None, None


def usage(thread):
    acct, f = find(thread)
    if f is None:
        return {"thread": thread, "status": "unavailable", "reason": "rollout not found"}
    last, turns, model = None, 0, None
    for line in f.open():
        if '"token_count"' in line:
            try:
                info = json.loads(line)["payload"]["info"]
            except Exception:
                continue
            if info:
                last = info["total_token_usage"]
        if '"turn_context"' in line:
            turns += 1
            try:
                model = json.loads(line)["payload"].get("model", model)
            except Exception:
                pass
    if not last:
        return {"thread": thread, "status": "unavailable", "reason": "no token_count event"}
    inp, cached = last["input_tokens"], last["cached_input_tokens"]
    return {"thread": thread, "model": model, "turn_contexts": turns, "status": "ok",
            "input_tokens": inp, "cached_input_tokens": cached, "output_tokens": last["output_tokens"],
            "reasoning_output_tokens": last.get("reasoning_output_tokens"), "cache_hit_ratio": round(cached / inp, 4) if inp else None,
            "rollout": str(f)}


if __name__ == "__main__":
    out = []
    for arg in sys.argv[1:]:
        thread, _, label = arg.partition(":")
        u = usage(thread)
        u["label"] = label or thread
        out.append(u)
    print(json.dumps(out, indent=1))
