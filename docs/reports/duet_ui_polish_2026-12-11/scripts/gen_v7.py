# Round 7 (asrin 11 Dec 21:12): the chest light is a clean glow, no rays.
exec(open("gen_v6.py").read().split("# ---------------------------------------------------------- loot reveal")[0].split("GA = {")[0])
RAR = ["common", "uncommon", "rare", "epic", "legendary"]
def glow_layers(rar):
    col = K("rarity_" + rar); cx = cy = 220
    return [{"type": "circle", "cx": cx, "cy": cy, "r": 130, "fill": col, "opacity": 0.28, "blur": 36},
            {"type": "circle", "cx": cx, "cy": cy, "r": 84, "fill": col, "opacity": 0.45, "blur": 24},
            {"type": "circle", "cx": cx, "cy": cy, "r": 44, "fill": col, "opacity": 0.62, "blur": 14},
            {"type": "circle", "cx": cx, "cy": cy, "r": 16, "fill": K("bone_50"), "opacity": 0.5, "blur": 8}]
gv = {r: glow_layers(r) for r in RAR}
save({"id": "component.hudv3.loot_glow", "kind": "component", "version": "1.0.0", "size": {"w": 440, "h": 440},
      "layout": LAYOUT, "layers": gv["common"],
      "states": {"default": {}, **{k: v for k, v in states_from(gv["common"], gv).items() if k != "common"}}})
print("ok")
