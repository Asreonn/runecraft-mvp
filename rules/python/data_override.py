"""Read-only balance overlays. Dicts merge recursively; arrays/scalars replace.

Set RUNECRAFT_BALANCE_OVERRIDE before importing resolver. Accepted shapes:
{data/file.json: patch}, {files: {data/file.json: patch}}, or a bare mechanics
patch. No file writes, deletion semantics or array-index merging.
"""
from __future__ import annotations

import copy
import json
import os
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
ENV = "RUNECRAFT_BALANCE_OVERRIDE"


def deep_merge(base, patch):
    if isinstance(base, dict) and isinstance(patch, dict):
        result = copy.deepcopy(base)
        for key, value in patch.items():
            result[key] = deep_merge(result.get(key), value)
        return result
    return copy.deepcopy(patch)


def patches(path=None):
    name = path or os.environ.get(ENV)
    if not name:
        return {}
    def invalid(value):
        raise ValueError(f"Non-finite override number: {value}")
    value = json.loads(Path(name).read_text(encoding="utf-8"), parse_constant=invalid)
    if not isinstance(value, dict):
        raise ValueError("Override must be a JSON object")
    if "files" in value:
        if set(value) != {"files"}:
            raise ValueError("files cannot be mixed with other override keys")
        value = value["files"]
    elif not any(k.startswith("data/") for k in value):
        value = {"data/rune_mechanics_v1.json": value}
    if not isinstance(value, dict):
        raise ValueError("files must be an object")
    for key, patch in value.items():
        if (not key.startswith("data/") or len(Path(key).parts) != 2
                or Path(key).suffix != ".json" or not (ROOT / key).is_file()
                or not isinstance(patch, dict)):
            raise ValueError(f"Invalid override target: {key}")
    return value


def load_data(path, override=None):
    path = Path(path)
    data = json.loads(path.read_text(encoding="utf-8"))
    changes = patches(override)
    try:
        key = path.resolve().relative_to(ROOT).as_posix()
    except ValueError:
        return data
    return deep_merge(data, changes[key]) if key in changes else data
