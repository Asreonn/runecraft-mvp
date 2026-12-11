"""Radial slot and channel layout for parameterized graft trees."""
import math

from .tokens import number


def polar(angle, radius):
    radians = math.radians(angle)
    return [radius * math.cos(radians), radius * math.sin(radians)]


def graft_layout(tree, config):
    """Flatten a tree into channel and slot records, ordered from inner to outer."""
    if not isinstance(tree, dict):
        raise ValueError("Grafts must map ability indices to donor nodes")
    angles = config["angles"]
    levels = config["levels"]
    slots, channels = [], []
    has_deeper = False

    def visit(node, angle, parent_radius, parent_size, level):
        nonlocal has_deeper
        if not isinstance(node, list) or len(node) != 3:
            raise ValueError("A donor is [family, grade, [[sigil, donor or null], ...]]")
        family, grade, branches = node
        if (not isinstance(family, str) or type(grade) is not int or not 1 <= grade <= 5
                or not isinstance(branches, list) or len(branches) > 5):
            raise ValueError("Invalid donor family, grade or branch count")
        if not branches:
            return
        settings = levels.get(str(level))
        if settings is None:
            has_deeper = True
            return
        radius, size, step, pad = (number(settings[key]) for key in ("radius", "size", "step", "pad"))
        start = angle - step * (len(branches) - 1) / 2
        channels.append({
            "level": level, "family": family, "angle": angle, "radius": radius,
            "stub_radius": parent_radius + parent_size / 2 - config["stub_inset"],
            "start": start - pad, "end": start + step * (len(branches) - 1) + pad,
            "width": settings["width"], "cap": settings["cap"],
        })
        for index, branch in enumerate(branches):
            if not isinstance(branch, list) or len(branch) != 2 or not isinstance(branch[0], str):
                raise ValueError("An ability branch is [sigil, donor or null]")
            sigil, donor = branch
            child_angle = start + index * step
            if donor is not None:
                visit(donor, child_angle, radius, size, level + 1)
            slots.append({
                "level": level, "position": polar(child_angle, radius),
                "angle": child_angle, "radius": radius, "size": size,
                "sigil": sigil, "owner": family, "node": donor,
            })

    ability_keys = {str(index) for index in range(len(angles))}
    if tree.keys() - ability_keys:
        raise ValueError("Graft ability index is outside the authored ability orbit")
    for index, angle in enumerate(angles):
        if str(index) in tree:
            visit(tree[str(index)], angle, config["radius"], config["size"], 2)
    return {"slots": sorted(slots, key=lambda slot: slot["level"]),
            "channels": sorted(channels, key=lambda channel: channel["level"]),
            "has_deeper": has_deeper}
