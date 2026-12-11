# Round 9 (asrin 11 Dec 22:13): "1x 5x çok daha farklı ve polish": the speed control becomes a tempo rail.
# A carved groove with one octagon stop per speed; a cut cyan gem (the knob) sits on the chosen stop and the groove
# is lit up to it. Selection = the gem's own light, never a yellow frame. Numbers are labels drawn by the runtime.
exec(open("gen_v6.py").read().split("for name, r, n, rot in")[0])

def new(name, layers, states, params, w, h, margins, content):
    save({"id": f"component.hudv3.{name}", "kind": "component", "version": "1.0.0",
          "size": {"w": W, "h": H, "min": [16, 8], "max": [1024, 256]},
          "stretch": {"mode": "nine_slice", "margins": margins, "content_margins": content, "center": "tile", "edges": "tile"},
          "layout": LAYOUT, "params": params, "layers": layers, "states": states})

CYAN = ["rune_teal_dark", "rune_teal", "rune_teal", "rune_cyan", "rune_cyan_hot", "bone_50"]
def gem_facets(cx, cy, r_out, r_in, n, rot, pal):
    out = facets(cx, cy, r_out, r_in, n, rot)
    for l in out:
        l["fill"] = K(pal[SHADES.index(l["fill"].split(".")[-1])])
    return out

# ---- groove: nine-slice, vertical gradients only (tiles cleanly)
GP = {"w": {"type": "number", "default": 120}, "h": {"type": "number", "default": 16}}
def groove(lit=False):
    ls = [rect(0, 0, W, H, 4, fill=K("night_900"), stroke=S("ink_900", 1.6, align="inside")),
          line(5, 2.2, wm(5), 2.2, "ink_900", 1.2, 0.9),
          line(5, hm(1.4), wm(5), hm(1.4), "stone_500", 1.0, 0.35)]
    if lit:
        ls += [rect(3, 3.5, wm(6), hm(7), 2, fill=LIN("rune_cyan", "rune_teal")),
               line(5, 5.2, wm(5), 5.2, "rune_cyan_hot", 1.2, 0.85)]
    return ls
gb = groove()
new("speed_groove", gb, {"default": {}, **{k: v for k, v in states_from(gb, {"lit": groove(True)}).items()}},
    GP, 120, 16, [8, 6, 8, 6], [4, 3, 4, 3])

# ---- stop: a small faceted octagon socket (30x30) with a recessed face for the number
def stop(face_a="night_450", face_b="night_750", rim_shade=None, core=None, light_op=0.18):
    cx = cy = 19; r = 16; rot = -67.5
    rim = facets(cx, cy, r, r - 3.2, 8, rot)
    if rim_shade:
        for l in rim: l["fill"] = K(rim_shade[SHADES.index(l["fill"].split(".")[-1])])
    ls = ([poly(cx, cy, r, 8, rot, fill=K("stone_500"))] + rim
          + [poly(cx, cy, r, 8, rot, stroke=S("ink_900", 1.6)),
             poly(cx, cy, r - 3.2, 8, rot, fill=RAD(face_a, face_b), stroke=S("ink_900", 1.0)),
             poly(cx, cy, r - 4.6, 8, rot, stroke=S("stone_300", 0.7, light_op))])
    if core:
        ls.append(poly(cx, cy, r - 4.6, 8, rot, stroke=S(core, 1.0, 0.75)))
    return ls
sb = stop()
HOT = ["stone_500", "stone_300", "stone_200", "stone_100", "stone_50", "bone_50"]
new_stop = {"hover": stop("night_400", "night_600", rim_shade=HOT, light_op=0.35),
            "pressed": stop("night_750", "night_900", light_op=0.0),
            "passed": stop("night_450", "night_700", core="rune_cyan")}
save({"id": "component.hudv3.speed_stop", "kind": "component", "version": "1.0.0",
      "size": {"w": 38, "h": 38}, "stretch": {"mode": "layout"}, "layout": LAYOUT, "params": {}, "layers": sb,
      "states": {"default": {}, **states_from(sb, new_stop)}})

# ---- knob: a cut cyan gem (46x46 canvas, r 19) with a bright table for the number; soft cyan halo under it
def knob(pal=CYAN, halo="rune_cyan", face_a="rune_cyan_hot", face_b="rune_cyan"):
    cx = cy = 26; r = 22; rot = -67.5
    return ([{"type": "circle", "cx": cx, "cy": cy, "r": 20, "fill": K(halo), "opacity": 0.45, "blur": 4},
             poly(cx, cy, r, 8, rot, fill=K("rune_teal"))]
            + gem_facets(cx, cy, r, r - 5, 8, rot, pal)
            + [poly(cx, cy, r, 8, rot, stroke=S("ink_900", 2.0)),
               poly(cx, cy, r - 5, 8, rot, fill=RAD(face_a, face_b), stroke=S("rune_teal_dark", 1.0)),
               poly(cx, cy, r - 6.4, 8, rot, stroke=S("bone_50", 0.8, 0.55))])
kb = knob()
save({"id": "component.hudv3.speed_knob", "kind": "component", "version": "1.0.0",
      "size": {"w": 52, "h": 52}, "stretch": {"mode": "layout"}, "layout": LAYOUT, "params": {}, "layers": kb,
      "states": {"default": {}, **states_from(kb, {"hover": knob(halo="rune_cyan_hot")})}})
print("ok")

# ---- recipe row (round 9, asrin: "show what is selected, which runes, which mechanics"): one row per ability of the
# rune on the altar; the selected socket's row carries the cyan border light, a locked ability is a flat dim row.
RP = {"w": {"type": "number", "default": 200}, "h": {"type": "number", "default": 32}}
def row(face_a, face_b, rim, rim_w=1.0, rim_op=0.6, light_op=0.22, glow=None):
    ls = [rect(0, 0, W, H, 4, fill=LIN(face_a, face_b), stroke=S("ink_900", 1.2, align="inside")),
          line(6, 1.8, wm(6), 1.8, "stone_300", 1.0, light_op),
          rect(*inset(0, 0, W, H, 4, 1.2), stroke=S(rim, rim_w, rim_op))]
    if glow: ls.append(rect(*inset(0, 0, W, H, 4, 2.4), stroke=S(glow, 1.0, 0.4)))
    return ls
rv = {"default": row("night_700", "night_800", "night_500"),
      "hover": row("night_600", "night_750", "stone_700", light_op=0.35),
      "selected": row("night_550", "night_700", "rune_cyan", rim_w=1.5, rim_op=1.0, light_op=0.4, glow="rune_cyan_hot"),
      "locked": row("night_800", "night_900", "night_700", light_op=0.0)}
new("recipe_row", rv["default"], {"default": {}, **{k: v for k, v in states_from(rv["default"], rv).items() if k != "default"}},
    RP, 200, 32, [8, 8, 8, 8], [10, 4, 10, 4])
print("row ok")
