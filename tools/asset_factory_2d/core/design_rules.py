"""Semantic checks on compiled art, using the checked-in design rules."""
import math
import re

from .errors import FactoryError, pointer

RUNE = re.compile(r"assets/ui/rune_[a-z0-9_]+_g[1-5]\.png")
MATERIAL = "primitive.material."
ORNAMENTS = {
    "decoration.rune_channel.": "channel",
    "decoration.keystone.": "keystones",
}


def octagon(face):
    corner = face.get("corner")
    chamfer = corner.get("chamfer", 0) if isinstance(corner, dict) else 0
    return face.get("type") == "rect" and 0 < chamfer < min(face["w"], face["h"]) / 2


def layers_at(layers, path="/layers", *, follow_refs=True):
    for index, layer in enumerate(layers):
        at = pointer(path, index)
        yield at, layer
        if follow_refs or "source_ref" not in layer:
            yield from layers_at(layer.get("layers", ()), pointer(at, "layers"), follow_refs=follow_refs)
        for key in ("layer", "clip", "mask"):
            if key in layer:
                yield from layers_at([layer[key]], pointer(at, key), follow_refs=follow_refs)


class DesignRules:
    def __init__(self, document, values=None):
        rules = document.get("rules", {})
        self.rules = ({rule["id"]: rule for rule in rules} if isinstance(rules, list) else rules)
        self.rune_ratio = (values or {}).get("slot.rune.render", 0.84)

    def check(self, id, state, size, layers, exceptions=()):
        if id.startswith("component."):
            self.material_role(id, state, layers)
        if id in {"component.slot.host", "component.slot.ability", "component.slot.layer",
                  "component.slot.craft_socket"} and "R_SHAPE_IDENTITY" in self.rules:
            socket = next((layer for _, layer in layers_at(layers)
                           if layer.get("source_ref") == MATERIAL + "socket"), {})
            face = next((layer for layer in socket.get("layers", [])
                         if layer.get("id") == "socket-face"), {})
            if not octagon(face):
                raise FactoryError("R_SHAPE_IDENTITY", "Craft rune sockets require an octagonal face", "/layers")
        if id in {"component.slot.artifact", "component.slot.artifact.large"} and "R_SHAPE_IDENTITY" in self.rules:
            path, face = next(((path, layer) for path, layer in layers_at(layers)
                               if layer.get("id") == "artifact-face"), ("/layers", {}))
            if (face.get("type") != "regular_polygon" or face.get("n") != 6
                    or face.get("rotation", -90) % 60 != 30):
                raise FactoryError("R_SHAPE_IDENTITY", "Artifact sockets require a pointed hexagonal face", path)
        if id == "component.card.tower" and "R_SHAPE_IDENTITY" in self.rules:
            path, face = next(((path, layer) for path, layer in layers_at(layers)
                               if layer.get("id") == "tower-portrait-face"), ("/layers", {}))
            if not octagon(face):
                raise FactoryError("R_SHAPE_IDENTITY", "Tower portraits require an octagonal face", path)
        if id in {"component.card.enemy", "component.bar.boss"} and "R_SHAPE_IDENTITY" in self.rules:
            path, frame = next(((path, layer) for path, layer in layers_at(layers)
                                if layer.get("source_ref") == MATERIAL + "redstone"), ("/layers", {}))
            face = next((layer for layer in frame.get("layers", []) if layer.get("id") == "enemy-frame-face"), {})
            if not octagon(face) or face.get("shape_class") != "enemy_redstone":
                raise FactoryError("R_SHAPE_IDENTITY", "Enemy portraits require the enemy redstone frame", path)
        if "R_BADGE_INSET" in self.rules:
            self.badge_inset(size, layers, exceptions)
        forbidden = self.rules.get("R_NO_TAILS", {}).get("values", ())
        if forbidden:
            for path, layer in layers_at(layers):
                if layer.get("id") in forbidden or layer.get("type") in forbidden:
                    raise FactoryError("R_NO_TAILS", "Forbidden ornament in the F design language", path)
        if id == "component.slot.rune" and "R_RUNE_RENDER" in self.rules:
            renders = [(path, layer) for path, layer in layers_at(layers) if layer.get("type") == "image"]
            if state in (None, "default", "filled", "hover", "selected", "emblem") and len(renders) != 1:
                raise FactoryError("R_RUNE_RENDER", "A filled rune socket needs exactly one voxel render", "/layers")
            for path, layer in renders:
                src = layer.get("src")
                if not isinstance(src, str) or not RUNE.fullmatch(src):
                    raise FactoryError("R_RUNE_RENDER", "A rune slot uses an authentic game render", pointer(path, "src"))
                if layer.get("postprocess") != "rune":
                    raise FactoryError("R_RUNE_RENDER", "Use the factory rune icon postprocess", pointer(path, "postprocess"))
                for axis in ("w", "h"):
                    dim = layer.get(axis)
                    if type(dim) not in (int, float) or not math.isclose(dim, size[axis] * self.rune_ratio):
                        raise FactoryError("R_RUNE_RENDER", f"Render size must be {self.rune_ratio:.0%} of the socket",
                                           pointer(path, axis))
        if id == "component.card.choice" and "R_RUNE_RENDER" in self.rules:
            for path, layer in layers_at(layers):
                src = layer.get("src")
                if (layer.get("type") == "image" and isinstance(src, str) and RUNE.fullmatch(src)
                        and layer.get("postprocess") != "rune"):
                    raise FactoryError("R_RUNE_RENDER", "Use the factory rune icon postprocess",
                                       pointer(path, "postprocess"))

    def badge_inset(self, size, layers, exceptions):
        rule = self.rules["R_BADGE_INSET"]
        for path, layer in layers_at(layers, follow_refs=False):
            kind = layer.get("rule_class")
            if kind in rule.get("exception_classes", ()):
                if (layer.get("source_ref") != "decoration.rarity_gem.inlay" or not any(
                        item["rule"] == "R_BADGE_INSET" and item.get("class") == kind and item["path"] == path
                        for item in exceptions)):
                    raise FactoryError("R_BADGE_INSET", "The decoration exception requires the matching rarity inlay", path)
        # An explicit badge on the component's own frame uses its local art bounds.
        for index, layer in enumerate(layers):
            if layer.get("rule_class") != rule["selector"]:
                continue
            x, y, w, h = (layer[key] for key in ("x", "y", "w", "h"))
            frame_stroke_half = 1
            margin = min(x, y, size["w"] - x - w, size["h"] - y - h)
            if margin - layer.get("stroke", {}).get("width", 0) / 2 - frame_stroke_half < rule["min_px"]:
                raise FactoryError("R_BADGE_INSET", "Badge must clear the parent frame's inner edge", pointer("/layers", index))

    def material_role(self, id, state, layers):
        roles = self.rules.get("R_MATERIAL_ROLE", {}).get("map", {})
        name = id.removeprefix("component.")
        if name.startswith("tab.") and state in (None, "default", "active", "inactive"):
            name = "tab.inactive" if state == "inactive" else "tab.active"
        role = next((key for key in sorted(roles, key=len, reverse=True)
                     if name == key or name.startswith(key + ".")), None)
        if role is None:
            return

        references = [layer["source_ref"] for _, layer in layers_at(layers) if "source_ref" in layer]
        main = next((ref.removeprefix(MATERIAL) for ref in references if ref.startswith(MATERIAL)), None)
        expected, *features = roles[role].split("+")
        actual = {kind for prefix, kind in ORNAMENTS.items() if any(ref.startswith(prefix) for ref in references)}
        # Modal corner pieces are allowed to use lightstone behind their accent.
        if main != expected or actual != set(features):
            want = roles[role]
            got = "+".join([main or "(no material)", *sorted(actual)])
            raise FactoryError("R_MATERIAL_ROLE", f"{role} requires {want}, got {got}", "/layers")
