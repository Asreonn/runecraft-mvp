"""Publish the factory's resolved tokens as raw Godot runtime data."""
from ..core.errors import FactoryError, write_json

FONT_FILES = {"eczar": "Eczar.ttf", "nunito": "Nunito.ttf"}


def _font_file(families, root):
    fonts = (root / "fonts").resolve()
    for family in [families] if isinstance(families, str) else families:
        name = FONT_FILES.get(family.casefold(), family.removeprefix("res://"))
        path = ((root if name.startswith("fonts/") else fonts) / name).resolve()
        if path.is_relative_to(fonts) and path.suffix.lower() in {".ttf", ".otf"} and path.is_file():
            return "res://" + path.relative_to(root.resolve()).as_posix()
    raise ValueError(f"No runtime font file for {families!r}")


def _rgba(channels):
    return "#" + "".join(f"{int(channel * 255 + 0.5):02X}" for channel in channels)


def _value(kind, value, root):
    if kind == "color":
        return _rgba(value)
    if kind == "typography":
        return {"family_file": _font_file(value["fontFamily"], root), "weight": value["fontWeight"],
                "size": value["fontSize"], "line_height": value["lineHeight"],
                "letter_spacing": value["letterSpacing"]}
    if kind in {"shadow", "border", "gradient"}:
        if isinstance(value, list):
            return [_value(kind, item, root) for item in value]
        return {**value, "color": _rgba(value["color"])}
    return value


def export(tokens, root, directory):
    values = {}
    for name, entry in tokens.entries.items():
        if entry.factory_only:
            continue
        try:
            values[name] = _value(entry.kind, tokens.values[name], root)
        except ValueError as exc:
            raise FactoryError("E_FONT", str(exc), entry.path, id=name, file=entry.file) from exc
    path = directory / "ui_tokens_v1.json"
    write_json(path, values)
    return path
