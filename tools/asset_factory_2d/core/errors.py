"""Shared diagnostics and JSON I/O."""
import json
import os
from dataclasses import asdict, dataclass
from pathlib import Path
from tempfile import NamedTemporaryFile

FACTORY = Path(__file__).resolve().parents[1]
ROOT = FACTORY.parents[1]
ARTIFACTS = ROOT / "tests/artifacts/factory2d"


def pointer(path, key):
    return path + "/" + str(key).replace("~", "~0").replace("/", "~1")


@dataclass(frozen=True)
class Diagnostic:
    code: str
    message: str
    path: str = ""
    id: str = ""
    file: str = ""
    hint: str = ""


class FactoryError(Exception):
    def __init__(self, code, message, path="", *, id="", file="", hint=""):
        self.errors = [Diagnostic(code, message, path, id, str(file), hint)]
        super().__init__(message)

    @classmethod
    def many(cls, errors):
        result = cls(errors[0].code, errors[0].message)
        result.errors = errors
        return result


def canonical(value):
    return json.dumps(value, sort_keys=True, separators=(",", ":"), ensure_ascii=True, allow_nan=False).encode()


def decode_json(source):
    def reject(value):
        raise ValueError(f"Invalid JSON number {value}")

    def pairs(entries):
        result = {}
        for name, value in entries:
            if name in result:
                raise ValueError(f"Duplicate JSON member {name!r}")
            result[name] = value
        return result

    def real(value):
        number = float(value)
        if not (-float("inf") < number < float("inf")):
            reject(value)
        return number

    return json.loads(source, parse_constant=reject, parse_float=real, object_pairs_hook=pairs)


def read_json(path, *, payload=None):
    try:
        return decode_json(path.read_bytes() if payload is None else payload)
    except (OSError, ValueError, RecursionError) as exc:
        raise FactoryError("E_JSON", str(exc), file=path) from exc


def atomic_write(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    with NamedTemporaryFile(dir=path.parent, delete=False) as pending:
        temporary = Path(pending.name)
        try:
            pending.write(data)
            pending.close()
            os.replace(temporary, path)
        finally:
            temporary.unlink(missing_ok=True)


def write_json(path, data):
    atomic_write(path, canonical(data) + b"\n")


def response_errors(exc):
    return [asdict(entry) for entry in exc.errors]
