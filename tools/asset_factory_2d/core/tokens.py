"""DTCG token loading, normalization and dependency tracking."""
import math
import re
from dataclasses import dataclass

from .errors import FactoryError, pointer, read_json
from .schema import TYPES, Validator

LAYERS = ("primitive", "semantic", "component")
SEGMENT = r"[a-z0-9_]+"
TOKEN_ID = rf"{SEGMENT}(?:\.{SEGMENT})*"
ALIAS = re.compile(r"\{(" + TOKEN_ID + r")\}")
REFERENCE = re.compile(r"@(" + TOKEN_ID + r")")
KINDS = frozenset({
    "color", "dimension", "number", "fontFamily", "fontWeight", "duration",
    "cubicBezier", "shadow", "border", "typography", "strokeStyle", "gradient",
})
WEIGHTS = {
    "thin": 100, "hairline": 100, "extra-light": 200, "ultra-light": 200,
    "light": 300, "normal": 400, "regular": 400, "book": 400, "medium": 500,
    "semi-bold": 600, "demi-bold": 600, "bold": 700, "extra-bold": 800,
    "ultra-bold": 800, "black": 900, "heavy": 900, "extra-black": 950,
    "ultra-black": 950,
}
STROKES = {"solid", "dashed", "dotted", "double", "groove", "ridge", "outset", "inset"}


def number(value):
    if not TYPES["number"](value):
        raise ValueError("Expected a finite number")
    try:
        value = float(value)
    except OverflowError as exc:
        raise ValueError("Number is outside the supported range") from exc
    if not math.isfinite(value):
        raise ValueError("Expected a finite number")
    return value


def quantity(value, unit, bare=False):
    if isinstance(value, str) and value.endswith(unit):
        return number(float(value[:-len(unit)]))
    if isinstance(value, dict) and value.get("unit") == unit:
        return number(value.get("value"))
    if bare:
        return number(value)
    raise ValueError(f"Expected a {unit} quantity")


def color(value):
    if isinstance(value, str) and re.fullmatch(r"#[0-9a-fA-F]{6}(?:[0-9a-fA-F]{2})?", value):
        rgba = value[1:].ljust(8, "f")
        return [int(rgba[i:i + 2], 16) / 255 for i in range(0, 8, 2)]
    if isinstance(value, dict) and value.get("colorSpace") == "srgb":
        value = [*value["components"], value.get("alpha", 1)]
    if isinstance(value, list) and len(value) == 4:
        return [interval(channel) for channel in value]
    raise ValueError("Expected #RRGGBB, #RRGGBBAA or sRGB color")


def interval(value):
    value = number(value)
    if not 0 <= value <= 1:
        raise ValueError("Expected a value between 0 and 1")
    return value


def sequence(value, length=None):
    if not isinstance(value, list) or not value or (length is not None and len(value) != length):
        raise ValueError(f"Expected a nonempty array{f' of length {length}' if length else ''}")
    return value


def composite(value, fields, convert, *, optional=()):
    if not isinstance(value, dict) or set(value) - fields.keys():
        raise ValueError(f"Expected an object with fields {', '.join(fields)}")
    if fields.keys() - value.keys() - set(optional):
        raise ValueError(f"Required fields: {', '.join(k for k in fields if k not in optional)}")
    return {key: convert(fields[key], entry, key) for key, entry in value.items()}


def normalize(kind, value, convert=None):
    """Convert authoring values; a resolver can supply typed nested aliases."""
    if convert is None:
        convert = lambda subtype, item, key: normalize(subtype, item)
    if kind == "color":
        return color(value)
    if kind == "number":
        return number(value)
    if kind == "dimension":
        return quantity(value, "px", bare=True)
    if kind == "duration":
        if isinstance(value, str) and value.endswith("s") and not value.endswith("ms"):
            return number(quantity(value, "s") * 1000)
        if isinstance(value, dict) and value.get("unit") == "s":
            return number(quantity(value, "s") * 1000)
        return quantity(value, "ms", bare=True)
    if kind == "fontFamily":
        families = [value] if isinstance(value, str) else sequence(value)
        if any(not isinstance(family, str) or not family.strip() for family in families):
            raise ValueError("Expected nonempty font family names or project font paths")
        return value
    if kind == "fontWeight":
        weight = WEIGHTS.get(value) if isinstance(value, str) else number(value)
        if weight is None or not 1 <= weight <= 1000 or int(weight) != weight:
            raise ValueError("Expected a font weight from 1 to 1000 or a standard name")
        return int(weight)
    if kind == "cubicBezier":
        x1, y1, x2, y2 = sequence(value, 4)
        return [interval(x1), number(y1), interval(x2), number(y2)]
    if kind == "shadow":
        fields = {"color": "color", "offsetX": "dimension", "offsetY": "dimension",
                  "blur": "dimension", "spread": "dimension", "inset": "boolean"}
        if isinstance(value, list):
            return [convert("shadow", item, i) for i, item in enumerate(sequence(value))]
        result = composite(value, fields, convert, optional=("inset",))
        if result["blur"] < 0:
            raise ValueError("Shadow blur cannot be negative")
        return result
    if kind == "border":
        result = composite(value, {"color": "color", "width": "dimension", "style": "strokeStyle"}, convert)
        if result["width"] < 0:
            raise ValueError("Border width cannot be negative")
        return result
    if kind == "typography":
        return composite(value, {"fontFamily": "fontFamily", "fontSize": "dimension",
                                "fontWeight": "fontWeight", "letterSpacing": "dimension",
                                "lineHeight": "number"}, convert)
    if kind == "strokeStyle":
        if isinstance(value, str) and value in STROKES:
            return value
        if isinstance(value, dict):
            result = composite(value, {"dashArray": "dashArray", "lineCap": "lineCap"}, convert)
            return result
        raise ValueError("Expected a stroke style name or dashArray/lineCap object")
    if kind == "dashArray":
        result = [convert("dimension", item, i) for i, item in enumerate(sequence(value))]
        if min(result) < 0 or not any(result):
            raise ValueError("Expected nonnegative dashes with a positive total length")
        return result
    if kind == "lineCap":
        if value in ("butt", "round", "square"):
            return value
        raise ValueError("Unknown lineCap")
    if kind == "boolean" and type(value) is bool:
        return value
    if kind == "gradient":
        stops = [
            convert("gradientStop", stop, i) for i, stop in enumerate(sequence(value))
        ]
        if len(stops) < 2 or any(a["position"] > b["position"] for a, b in zip(stops, stops[1:])):
            raise ValueError("Expected at least two gradient stops ordered by position")
        return stops
    if kind == "gradientStop":
        result = composite(value, {"color": "color", "position": "number"}, convert)
        interval(result["position"])
        return result
    raise ValueError(f"Unsupported {kind} value")


@dataclass(frozen=True)
class Entry:
    kind: str
    raw: object
    layer: str
    file: str
    path: str
    factory_only: bool = False


class Tokens:
    def __init__(self, directory, schema, *, allow_missing=False):
        self.entries = {}
        self.values = {}
        self.dependencies = {}
        self.files = {}
        paths = [directory / f"{layer}.tokens.json" for layer in LAYERS]
        if allow_missing and not any(path.exists() for path in paths):
            return
        validator = Validator(schema)
        for layer, path in zip(LAYERS, paths):
            if not path.is_file():
                raise FactoryError("E_TOKEN_FILE", f"Missing {layer} token file", file=path)
            raw = path.read_bytes()
            document = read_json(path, payload=raw)
            errors = validator.validate(document, file=path)
            if errors:
                raise FactoryError.many(errors)
            self.files[path] = raw
            self._collect(document, None, layer, str(path))
        for name in sorted(self.entries):
            self._resolve(name, [])

    def _collect(self, group, kind, layer, file, name="", path="", factory_only=False):
        kind = group.get("$type", kind)
        runecraft = group.get("$extensions", {}).get("runecraft", {})
        if isinstance(runecraft, dict) and "factory_only" in runecraft:
            factory_only = runecraft["factory_only"]
            if type(factory_only) is not bool:
                raise FactoryError("E_TOKEN_TYPE", "factory_only must be boolean",
                                   path + "/$extensions/runecraft/factory_only", id=name, file=file)
        if kind is not None and kind not in KINDS:
            raise FactoryError("E_TOKEN_TYPE", f"Unknown token type {kind!r}", pointer(path, "$type"),
                               id=name, file=file)
        if "$value" in group:
            if kind is None:
                raise FactoryError("E_TOKEN_TYPE", "Token has no declared or inherited type", path, id=name, file=file)
            if name in self.entries:
                raise FactoryError("E_DUP_ID", f"Token already defined in {self.entries[name].file}", path,
                                   id=name, file=file)
            self.entries[name] = Entry(kind, group["$value"], layer, file, pointer(path, "$value"), factory_only)
        else:
            for key in sorted(k for k in group if not k.startswith("$")):
                self._collect(group[key], kind, layer, file, f"{name}.{key}" if name else key,
                              pointer(path, key), factory_only)

    def _resolve(self, name, chain):
        if name in self.values:
            return self.values[name]
        entry = self.entries[name]
        if name in chain:
            raise FactoryError("E_TOKEN_CYCLE", " -> ".join([*chain, name]), entry.path, id=name, file=entry.file)
        self.dependencies[name] = set()

        def resolve(kind, value, location):
            alias = ALIAS.fullmatch(value) if isinstance(value, str) else None
            if alias:
                target = alias[1]
                if target not in self.entries:
                    raise FactoryError("E_TOKEN_MISSING", f"Missing token {target}", location, id=name, file=entry.file)
                other = self.entries[target]
                if LAYERS.index(other.layer) > LAYERS.index(entry.layer):
                    raise FactoryError("R_LAYER", f"{entry.layer} token cannot depend on {other.layer} token {target}",
                                       location, id=name, file=entry.file)
                if kind != other.kind:
                    raise FactoryError("E_TOKEN_TYPE", f"{target} has type {other.kind}, expected {kind}", location,
                                       id=name, file=entry.file)
                self.dependencies[name].add(target)
                return self._resolve(target, [*chain, name])
            try:
                return normalize(kind, value, lambda subtype, item, key: resolve(subtype, item, pointer(location, key)))
            except (ValueError, TypeError, KeyError, OverflowError) as exc:
                raise FactoryError("E_TOKEN_TYPE", f"Invalid {kind}: {exc}", location, id=name, file=entry.file) from exc

        self.values[name] = resolve(entry.kind, entry.raw, entry.path)
        return self.values[name]

    def get(self, name, *, exceptions=(), path="", id="", file=""):
        if name not in self.entries:
            raise FactoryError("E_TOKEN_MISSING", f"Missing token {name}", path, id=id, file=file)
        entry = self.entries[name]
        if entry.layer == "primitive" and not any(
            item["rule"] == "R_LAYER" and "/" + item["path"].lstrip("/") == path and item["reason"].strip()
            for item in exceptions
        ):
            raise FactoryError("R_LAYER", f"Use a semantic or component token for {name}", path, id=id, file=file)
        return self.values[name]

    def typed(self):
        return {name: {"type": entry.kind, "value": self.values[name]}
                for name, entry in sorted(self.entries.items())}

    def unused(self, roots):
        used = set()
        pending = list(roots)
        while pending:
            name = pending.pop()
            if name in used:
                continue
            used.add(name)
            pending.extend(self.dependencies.get(name, ()))
        return sorted(self.entries.keys() - used)
