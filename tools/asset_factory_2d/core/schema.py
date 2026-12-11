"""JSON Schema 2020-12 validation for the factory's supported vocabulary."""
import re
import unicodedata
from decimal import Decimal
from functools import lru_cache
from urllib.parse import unquote

from .errors import Diagnostic, FactoryError, pointer

TYPES = {
    "null": lambda v: v is None,
    "boolean": lambda v: type(v) is bool,
    "number": lambda v: type(v) in (float, int, Decimal),
    "integer": lambda v: (type(v) is int or (type(v) is float and v.is_integer())
                          or (type(v) is Decimal and v.is_finite() and v == v.to_integral_value())),
    "string": lambda v: isinstance(v, str),
    "array": lambda v: isinstance(v, list),
    "object": lambda v: isinstance(v, dict),
}


def equal(a, b):
    if type(a) is not type(b):
        return TYPES["number"](a) and TYPES["number"](b) and a == b
    if isinstance(a, dict):
        return a.keys() == b.keys() and all(equal(a[k], b[k]) for k in a)
    if isinstance(a, list):
        return len(a) == len(b) and all(equal(x, y) for x, y in zip(a, b))
    return a == b


@lru_cache(maxsize=16)
def _unicode_property(name, negate):
    aliases = {"Letter": "L", "Number": "N", "Decimal_Number": "Nd", "digit": "Nd",
               "Mark": "M", "Separator": "Z", "Punctuation": "P", "Symbol": "S", "Other": "C"}
    category = aliases.get(name, name)
    if category not in {"L", "Lu", "Ll", "Lt", "Lm", "Lo", "N", "Nd", "Nl", "No",
                        "M", "Mn", "Mc", "Me", "Z", "Zs", "Zl", "Zp", "P", "Pc", "Pd",
                        "Ps", "Pe", "Pi", "Pf", "Po", "S", "Sm", "Sc", "Sk", "So", "C",
                        "Cc", "Cf", "Cs", "Co", "Cn"}:
        raise ValueError(f"Unsupported Unicode regex property {name!r}")
    start = None
    ranges = []
    for code in range(0x110001):
        member = code <= 0x10FFFF and unicodedata.category(chr(code)).startswith(category) != negate
        if member and start is None:
            start = code
        elif not member and start is not None:
            low, high = fr"\U{start:08x}", fr"\U{code - 1:08x}"
            ranges.append(low if start + 1 == code else low + "-" + high)
            start = None
    return "".join(ranges)


WHITESPACE = r"\x09-\x0d\x20\xa0\u1680\u2000-\u200a\u2028\u2029\u202f\u205f\u3000\ufeff"


def _regex(pattern):
    # ECMA-262 shorthands use ASCII digits/word characters, and dot excludes
    # all four line terminators. Keep literal Unicode in authored patterns.
    pieces = []
    in_class = False
    index = 0
    while index < len(pattern):
        char = pattern[index]
        if char == "\\" and index + 1 < len(pattern):
            index += 1
            escaped = pattern[index]
            if escaped in "pP":
                match = re.match(r"\{([A-Za-z_]+)\}", pattern[index + 1:])
                if match is None:
                    raise ValueError("Expected a Unicode property in braces")
                chars = _unicode_property(match[1], escaped == "P")
                pieces.append(chars if in_class else f"[{chars}]")
                index += len(match[0])
            elif escaped == "c":
                index += 1
                if index >= len(pattern) or not re.fullmatch(r"[A-Za-z]", pattern[index]):
                    raise ValueError("Expected an ASCII control letter after \\c")
                pieces.append(fr"\x{ord(pattern[index]) % 32:02x}")
            elif escaped == "s":
                pieces.append(WHITESPACE if in_class else f"[{WHITESPACE}]")
            elif escaped == "S" and not in_class:
                pieces.append(f"[^{WHITESPACE}]")
            elif escaped in "dDwWbB":
                pieces.append("(?a:\\" + escaped + ")" if not in_class else {
                    "d": "0-9", "w": "A-Za-z0-9_", "D": r"\D", "W": r"\W",
                    "b": r"\b", "B": r"\B",
                }[escaped])
            else:
                pieces.append("\\" + escaped)
        elif char == "." and not in_class:
            pieces.append(r"[^\r\n\u2028\u2029]")
        elif char == "$" and not in_class:
            pieces.append(r"\Z")
        else:
            pieces.append(char)
            if char in "[]":
                in_class = char == "["
        index += 1
    return re.compile("".join(pieces))


class Validator:
    def __init__(self, schema):
        self.root = schema
        self.patterns = {}
        self.refs = {}
        self._check(schema, set())

    def _ref(self, ref):
        if ref in self.refs:
            return self.refs[ref]
        if not ref.startswith("#"):
            raise ValueError(f"Only document-local references are supported: {ref}")
        target = self.root
        fragment = unquote(ref[1:])
        if fragment and not fragment.startswith("/"):
            raise ValueError(f"Only JSON Pointer fragments are supported: {ref}")
        for part in fragment.split("/")[1:]:
            if re.search(r"~(?![01])", part):
                raise ValueError(f"Invalid JSON Pointer escape in {ref}")
            key = part.replace("~1", "/").replace("~0", "~")
            if isinstance(target, list):
                if not re.fullmatch(r"0|[1-9][0-9]*", key):
                    raise ValueError(f"Invalid array index in {ref}")
                target = target[int(key)]
            else:
                target = target[key]
        self.refs[ref] = target
        return target

    def _check(self, schema, visited):
        if id(schema) in visited:
            return
        visited.add(id(schema))
        if isinstance(schema, bool):
            return
        try:
            if not isinstance(schema, dict):
                raise ValueError("A schema must be an object or boolean")
            for key in ("type", "required"):
                if key not in schema:
                    continue
                values = schema[key]
                if key == "type" and isinstance(values, str):
                    values = [values]
                if (not isinstance(values, list) or (key == "type" and not values)
                        or any(not isinstance(v, str) for v in values) or len(values) != len(set(values))
                        or (key == "type" and any(v not in TYPES for v in values))):
                    raise ValueError(f"Invalid {key}")
            if "enum" in schema and not isinstance(schema["enum"], list):
                raise ValueError("enum must be an array")
            for key in ("minItems", "maxItems", "minLength", "maxLength"):
                if key in schema and (not TYPES["integer"](schema[key]) or schema[key] < 0):
                    raise ValueError(f"{key} must be a nonnegative integer")
            for key in ("minimum", "maximum", "exclusiveMinimum", "exclusiveMaximum"):
                if key in schema and not TYPES["number"](schema[key]):
                    raise ValueError(f"{key} must be numeric")
            if "pattern" in schema:
                self.patterns[schema["pattern"]] = _regex(schema["pattern"])
            for key in ("properties", "patternProperties", "$defs"):
                if key not in schema:
                    continue
                if not isinstance(schema[key], dict):
                    raise ValueError(f"{key} must be an object")
                for name, child in schema[key].items():
                    if key == "patternProperties":
                        self.patterns[name] = _regex(name)
                    self._check(child, visited)
            for key in ("prefixItems", "oneOf", "anyOf", "allOf"):
                if key in schema:
                    if not isinstance(schema[key], list) or not schema[key]:
                        raise ValueError(f"{key} must be a nonempty array")
                    for child in schema[key]:
                        self._check(child, visited)
            for key in ("items", "additionalProperties", "not"):
                if key in schema:
                    self._check(schema[key], visited)
            if "$ref" in schema:
                if not isinstance(schema["$ref"], str):
                    raise ValueError("$ref must be a string")
                self._check(self._ref(schema["$ref"]), visited)
        except (ValueError, TypeError, IndexError, KeyError, re.error) as exc:
            raise FactoryError("E_SCHEMA", str(exc)) from exc

    def validate(self, instance, *, id="", file="", path=""):
        return [
            Diagnostic("E_SCHEMA", message, where, id, str(file))
            for where, message in self._walk(self.root, instance, path, set())
        ]

    def _walk(self, schema, value, path, active):
        if schema is True:
            return
        if schema is False:
            yield path, "Value rejected by false schema"
            return
        marker = (id(schema), path)
        if marker in active:
            yield path, "Schema reference recurses without consuming input"
            return
        active.add(marker)
        try:
            yield from self._keywords(schema, value, path, active)
        finally:
            active.remove(marker)

    def _keywords(self, schema, value, path, active):
        if "$ref" in schema:
            yield from self._walk(self.refs[schema["$ref"]], value, path, active)
        if "type" in schema:
            types = schema["type"]
            if isinstance(types, str):
                types = [types]
            if not any(TYPES[t](value) for t in types):
                yield path, f"Expected {' or '.join(types)}"
        if "const" in schema and not equal(value, schema["const"]):
            yield path, "Value differs from const"
        if "enum" in schema and not any(equal(value, item) for item in schema["enum"]):
            yield path, "Value is outside enum"
        for key in ("allOf", "anyOf", "oneOf"):
            if key not in schema:
                continue
            if key == "allOf":
                for child in schema[key]:
                    yield from self._walk(child, value, path, active)
            else:
                failures = [list(self._walk(child, value, path, active)) for child in schema[key]]
                matches = sum(not errors for errors in failures)
                if not matches:
                    yield path, f"{key} matched no branches"
                    yield from min(failures, key=len)
                elif key == "oneOf" and matches != 1:
                    yield path, f"oneOf matched {matches} branches, expected one"
        if "not" in schema and not list(self._walk(schema["not"], value, path, active)):
            yield path, "Value matches forbidden schema"
        if isinstance(value, dict):
            props = schema.get("properties", {})
            patterns = schema.get("patternProperties", {})
            for name in schema.get("required", []):
                if name not in value:
                    yield pointer(path, name), "Required property is missing"
            for name, item in sorted(value.items()):
                matching = [child for regex, child in patterns.items() if self.patterns[regex].search(name)]
                if name in props:
                    matching.append(props[name])
                if not matching:
                    matching.append(schema.get("additionalProperties", True))
                for child in matching:
                    yield from self._walk(child, item, pointer(path, name), active)
        elif isinstance(value, list):
            yield from self._bounds(schema, path, len(value), "minItems", "maxItems")
            prefix = schema.get("prefixItems", [])
            for i, item in enumerate(value):
                child = prefix[i] if i < len(prefix) else schema.get("items", True)
                yield from self._walk(child, item, pointer(path, i), active)
        elif isinstance(value, str):
            yield from self._bounds(schema, path, len(value), "minLength", "maxLength")
            if "pattern" in schema and not self.patterns[schema["pattern"]].search(value):
                yield path, f"Value does not match {schema['pattern']!r}"
        elif TYPES["number"](value):
            yield from self._bounds(schema, path, value, "minimum", "maximum")
            if "exclusiveMinimum" in schema and value <= schema["exclusiveMinimum"]:
                yield path, f"Value must exceed {schema['exclusiveMinimum']}"
            if "exclusiveMaximum" in schema and value >= schema["exclusiveMaximum"]:
                yield path, f"Value must be below {schema['exclusiveMaximum']}"

    @staticmethod
    def _bounds(schema, path, value, minimum, maximum):
        if minimum in schema and value < schema[minimum]:
            yield path, f"{minimum} is {schema[minimum]}"
        if maximum in schema and value > schema[maximum]:
            yield path, f"{maximum} is {schema[maximum]}"
