"""Export the investigation trail of opencode sessions (tool calls + any visible text) as markdown.

Free-model review sessions that ran out of time leave no report, only their reads/greps (reasoning is encrypted).
The trail lets another model follow the same investigation and write the report (user, 10 Dec 2026).

    python3 tools/oc_trail_export.py OUT_DIR --model subq-savant --dir /home/asreonn/sandbox/repo [--min-tokens 1000000]
"""
from __future__ import annotations

import argparse
import json
import re
import sqlite3
from pathlib import Path

DB = Path.home() / ".local/share/opencode/opencode.db"
PREFIX = "/home/asreonn/sandbox/repo/"


def slug(s: str) -> str:
    return re.sub(r"[^a-z0-9]+", "_", s.lower()).strip("_")[:60] or "untitled"


def trail(con: sqlite3.Connection, sid: str, depth: int = 0) -> list[str]:
    out: list[str] = []
    for (raw,) in con.execute("select data from session_part where session_id=? order by time_created, ordinal", (sid,)):
        d = json.loads(raw)
        t = d.get("type")
        if t in ("text", "reasoning") and d.get("text", "").strip():
            out.append(f"\n**{t.upper()}:**\n\n{d['text'].strip()}\n")
        elif t == "tool":
            st = d.get("state", {})
            inp = {k: (v.replace(PREFIX, "") if isinstance(v, str) else v) for k, v in (st.get("input") or {}).items()}
            name = d.get("name")
            body = ""
            for c in st.get("content") or []:
                if c.get("type") == "text":
                    body += c.get("text", "")
            body = body.replace(PREFIX, "")
            if name == "read":
                first = body.splitlines()[0] if body else ""
                out.append(f"- READ `{inp.get('path') or inp.get('filePath')}` {first.split(',')[-1].strip() if ',' in first else ''}")
            else:
                lines = body.splitlines()
                shown = "\n".join(lines[:30]) + (f"\n… ({len(lines) - 30} more lines)" if len(lines) > 30 else "")
                out.append(f"- {name.upper()} `{json.dumps(inp, ensure_ascii=False)}`\n\n```\n{shown}\n```")
    for (child, title) in con.execute("select id, title from session_v2 where parent_id=? order by time_created", (sid,)):
        out.append(f"\n### Sub-session: {title}\n")
        out += trail(con, child, depth + 1)
    return out


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("out")
    ap.add_argument("--model", default="subq-savant")
    ap.add_argument("--dir", default="/home/asreonn/sandbox/repo")
    ap.add_argument("--min-tokens", type=int, default=1_000_000)
    a = ap.parse_args()
    out = Path(a.out)
    out.mkdir(parents=True, exist_ok=True)
    con = sqlite3.connect(f"file:{DB}?mode=ro", uri=True)
    rows = con.execute("select id, title, tokens_input + tokens_cache_read from session_v2 where directory=? and "
                       "parent_id is null and model like ? order by time_created", (a.dir, f"%{a.model}%")).fetchall()
    for sid, title, tok in rows:
        if tok < a.min_tokens:
            continue
        name = slug(title or sid)
        lines = [f"# Trail: {title}", f"session `{sid}`, about {tok / 1e6:.1f} M tokens read; no report was written.", ""]
        lines += trail(con, sid)
        (out / f"{name}.md").write_text("\n".join(lines))
        print(f"{name}.md {sum(len(x) for x in lines) // 1024} KB")


if __name__ == "__main__":
    main()
