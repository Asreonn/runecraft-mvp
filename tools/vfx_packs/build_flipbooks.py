"""Build RuneCraft toon flipbooks from the third-party VFX packs the user supplied (2026-11-22, Downloads; raw copies in
production/vfx/packs/raw/, ignored by Godot). User: use them freely — change, combine, repurpose.

Every output is one RGBA PNG in assets/vfx/flipbooks/<id>.png with a common channel layout that
shaders/vfx/vfx_flipbook.gdshader colours from the carried element's palette (so one flipbook serves every element):
    A = coverage (silhouette)      R = core band (inner fill / hot)
    G = light ramp (soft shading)  B = edge / body band (outline, shadow side)
Frames keep the source grid (cols x rows); frames are downscaled to FRAME px. Empty trailing cells are dropped from the
frame count. The registry (grid, frames, source) is written to data/vfx_flipbooks_v1.json.
    python3 -I tools/vfx_packs/build_flipbooks.py
"""
import hashlib, json, os
from PIL import Image
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
V = os.path.join(ROOT, "production/vfx/packs/raw/Vefects/Assets/Vefects/Flipbook VFX Bundle Lite URP")
COMBAT = V + "/Combat Flipbook VFX URP/_ Lite/Textures/Lite_T_VFX_FB_%s_%s.tga"
FB = V + "/Flipbook VFX URP/_ Lite/Textures/Lite_FB_%s.tga"
RB = os.path.join(ROOT, "production/vfx/packs/rendered/binbun/%s.png")    # work/vfx_render/render.gd output (4x4 on black)
TL = os.path.join(ROOT, "production/vfx/packs/raw/TinyLanternGlowVFX_v1.0/TinyLanternGlowVFX/addons/stylized_vfx/textures/%s.png")
OUT = os.path.join(ROOT, "assets/vfx/flipbooks")
FRAME = 192
FRAME_SINGLE = 384     # one-frame sigils keep more detail

# id: (kind, source, cols, rows, note)
BOOKS = {
    "hit_star":     ("combat", "Hit_04", 4, 2, "anime star hit (single target)"),
    "hit_slash":    ("combat", "Hit_03", 3, 3, "crescent slashes (bursts, crits)"),
    "hit_spike":    ("combat", "Hit_09", 3, 3, "spiky impact crown (bursts)"),
    "hit_arrow":    ("combat", "Hit_05_H", 3, 3, "directional hit (projectiles)"),
    "explosion":    ("combat", "Explosion_02", 4, 4, "cartoon explosion (areas)"),
    "radial":       ("combat", "Radial_Burst_02", 4, 2, "radial ring flare (charge, area onset)"),
    "elec_impact":  ("combat", "Electric_Impact_01", 3, 3, "electric bloom"),
    "elec_bolt":    ("combat", "Lightning_Projectile_02_H", 4, 4, "lightning head / chain contact"),
    "dust_dir":     ("combat", "Directional_Dust_03_Fast", 4, 2, "directional dust puff (physical)"),
    "fire_burst":   ("rgbc", "4x5_RGBC_fireBurst_03", 4, 5, "fire burst"),
    "fire_swirl":   ("rgbc", "4x5_RGBC_fireSwirl_02", 4, 5, "fire swirl"),
    "flames":       ("rgbc", "4x4_RGBC_fireFlames_01", 4, 4, "flame tongues (burning ground)"),
    "splash":       ("rgbc", "3x4_RGBC_splash07", 3, 4, "liquid splash (water, poison, blood)"),
    "splash_up":    ("rgbc", "3x4_RGBC_splash03", 3, 4, "rising splash"),
    "splash_ring":  ("rc", "3x3_RC_splash09", 3, 3, "ground splash ring"),
    "smoke":        ("rbc", "3x4_RBC_loopingSmoke_01", 3, 4, "toon smoke puff"),
    "dust":         ("rbc", "4x3_RBC_dust_03", 4, 3, "dust cloud"),
    "bolt":         ("rbc", "3x4_RBC_lighting_03", 3, 4, "lightning strike"),
    "spark_impact": ("rbc", "3x3_RBC_lightingImpact_01", 3, 3, "spark impact"),
    "shrapnel":     ("rc", "2x3_RC_shrapnel_08", 2, 3, "shrapnel / stone chips"),
    "drops":        ("rgbc", "@Lite_2x2_RGBC_drops", 2, 2, "liquid droplets (poison, water, blood)"),
    # BinbunVFX effect scenes rendered by work/vfx_render/render.gd (48 frames, active stretch -> 16)
    "bb_hit_a": ("render", "vfx_hit_01", 4, 4, "BinbunVFX vfx_hit_01"),
    "bb_hit_b": ("render", "vfx_hit_02", 4, 4, "BinbunVFX vfx_hit_02"),
    "bb_impact_a": ("render", "vfx_impact_01", 4, 4, "BinbunVFX vfx_impact_01"),
    "bb_impact_b": ("render", "vfx_impact_02", 4, 4, "BinbunVFX vfx_impact_02"),
    "bb_big_impact_a": ("render", "vfx_big_impact_01", 4, 4, "BinbunVFX vfx_big_impact_01"),
    "bb_big_impact_b": ("render", "vfx_big_impact_02", 4, 4, "BinbunVFX vfx_big_impact_02"),
    "bb_fire_area": ("render", "vfx_fire_area_01", 4, 4, "BinbunVFX vfx_fire_area_01"),
    "bb_dark_area": ("render", "vfx_evil_area_01", 4, 4, "BinbunVFX vfx_evil_area_01"),
    "bb_cast": ("render", "vfx_fire_cast_01", 4, 4, "BinbunVFX vfx_fire_cast_01"),
    "bb_fire": ("render", "vfx_basic_fire_01", 4, 4, "BinbunVFX vfx_basic_fire_01"),
    "bb_ball_lightning": ("render", "vfx_ball_lightning_01", 4, 4, "BinbunVFX vfx_ball_lightning_01"),
    "bb_zap": ("render", "vfx_zap_lightning_01", 4, 4, "BinbunVFX vfx_zap_lightning_01"),
    "bb_ball_dark": ("render", "vfx_ball_evil_01", 4, 4, "BinbunVFX vfx_ball_evil_01"),
    "bb_dark_projectile": ("render", "vfx_evil_projectile_01", 4, 4, "BinbunVFX vfx_evil_projectile_01"),
    "bb_fireball": ("render", "vfx_fire_projectile_01", 4, 4, "BinbunVFX vfx_fire_projectile_01"),
    "bb_shatter": ("render", "vfx_status_shatter", 4, 4, "BinbunVFX vfx_status_shatter"),
    "bb_claw": ("render", "vfx_blank_claw", 4, 4, "BinbunVFX vfx_blank_claw"),
    "bb_slash": ("render", "vfx_blank_slash", 4, 4, "BinbunVFX vfx_blank_slash"),
    "bb_swing": ("render", "vfx_blank_swing", 4, 4, "BinbunVFX vfx_blank_swing"),
    "bb_charge": ("render", "vfx_blank_charge", 4, 4, "BinbunVFX vfx_blank_charge"),
    "bb_shield": ("render", "vfx_blank_shield_01", 4, 4, "BinbunVFX vfx_blank_shield_01"),
    "bb_portal": ("render", "simple_portal_vfx", 4, 4, "BinbunVFX simple_portal_vfx"),
    "bb_beam": ("render", "base_beam_vfx", 4, 4, "BinbunVFX base_beam_vfx"),
    "bb_loot": ("render", "loot_vfx_legendary", 4, 4, "BinbunVFX loot_vfx_legendary"),
    "bb_loot_ground": ("render", "ground_loot_vfx_legendary", 4, 4, "BinbunVFX ground_loot_vfx_legendary"),
    "bb_proj_basic_1": ("render", "mprojectile_basic_vfx_01", 4, 4, "BinbunVFX mprojectile_basic_vfx_01"),
    "bb_proj_javelin_1": ("render", "mprojectile_javelin_vfx_01", 4, 4, "BinbunVFX mprojectile_javelin_vfx_01"),
    "bb_proj_wave_1": ("render", "mprojectile_wave_vfx_01", 4, 4, "BinbunVFX mprojectile_wave_vfx_01"),
    "bb_proj_basic_2": ("render", "mprojectile_basic_vfx_02", 4, 4, "BinbunVFX mprojectile_basic_vfx_02"),
    "bb_proj_javelin_2": ("render", "mprojectile_javelin_vfx_02", 4, 4, "BinbunVFX mprojectile_javelin_vfx_02"),
    "bb_proj_wave_2": ("render", "mprojectile_wave_vfx_02", 4, 4, "BinbunVFX mprojectile_wave_vfx_02"),
    "bb_proj_basic_3": ("render", "mprojectile_basic_vfx_03", 4, 4, "BinbunVFX mprojectile_basic_vfx_03"),
    "bb_proj_javelin_3": ("render", "mprojectile_javelin_vfx_03", 4, 4, "BinbunVFX mprojectile_javelin_vfx_03"),
    "bb_proj_wave_3": ("render", "mprojectile_wave_vfx_03", 4, 4, "BinbunVFX mprojectile_wave_vfx_03"),
    "bb_proj_basic_4": ("render", "mprojectile_basic_vfx_04", 4, 4, "BinbunVFX mprojectile_basic_vfx_04"),
    "bb_proj_javelin_4": ("render", "mprojectile_javelin_vfx_04", 4, 4, "BinbunVFX mprojectile_javelin_vfx_04"),
    "bb_proj_wave_4": ("render", "mprojectile_wave_vfx_04", 4, 4, "BinbunVFX mprojectile_wave_vfx_04"),
    # TinyLantern Glow VFX single textures (ground sigils): luminance -> coverage, its top end -> core
    "rune_ring":    ("lum", "rune_ring", 1, 1, "rune ring sigil (ground, spins)"),
    "magic_circle": ("lum", "magic_circle", 1, 1, "magic circle sigil (ground)"),
    "cracks":       ("lum", "cracks", 1, 1, "ground cracks"),
}


def load(p):
    im = Image.open(p); im.load()
    return np.asarray(im.convert("RGBA")).astype(np.float32) / 255.0


def pack(kind, src):
    if kind == "render":
        # 48 frames in an 8x6 grid → keep the active stretch (lit frames), resample to 16 frames in a 4x4 grid
        t0 = load(RB % src)
        cw, ch = t0.shape[1] // 8, t0.shape[0] // 6
        frames = [t0[(i // 8) * ch:(i // 8 + 1) * ch, (i % 8) * cw:(i % 8 + 1) * cw, :3] for i in range(48)]
        energy = np.array([f.max(2).mean() for f in frames])
        lit = np.where(energy > energy.max() * 0.04)[0]
        a, b = (int(lit[0]), int(lit[-1])) if len(lit) else (0, 47)
        pick = [frames[int(round(a + (b - a) * i / 15.0))] for i in range(16)]
        t = np.zeros((ch * 4, cw * 4, 4), np.float32)
        for i, f in enumerate(pick):
            t[(i // 4) * ch:(i // 4 + 1) * ch, (i % 4) * cw:(i % 4 + 1) * cw, :3] = f
        rgb = t[..., :3]
        lum = rgb.max(2)
        sat = np.where(lum > 1e-3, (lum - rgb.min(2)) / np.maximum(lum, 1e-3), 0.0)
        cov = np.clip(lum * 1.8, 0, 1)
        core = np.clip((lum - 0.72) * 4.0, 0, 1)
        return np.stack([core, lum, np.clip(sat * cov * 1.2, 0, 1), cov], -1)
    if kind == "lum":
        from PIL import ImageFilter
        im = Image.open(TL % src).convert("RGBA")
        im = im.filter(ImageFilter.MaxFilter(5))        # thicker sigil lines (1-2 px lines alias at the 45° view; VFX critic r10)
        t = np.asarray(im).astype(np.float32) / 255.0
        lum = t[..., :3].max(2) * t[..., 3]
        return np.stack([np.clip((lum - 0.75) * 4.0, 0, 1), lum, np.clip(lum * 1.4, 0, 1), np.clip(lum * 1.6, 0, 1)], -1)
    if kind == "combat":
        a = load(COMBAT % (src, "Alpha")); m = load(COMBAT % (src, "Mask"))
        cov, core, light, edge = a[..., 0], m[..., 0], np.zeros_like(a[..., 0]), m[..., 2]
    else:
        t = load(FB % src if not src.startswith("@") else FB.replace("Lite_FB_%s", src[1:]))
        cov = t[..., 3]
        if kind == "rgbc":
            core, light, edge = t[..., 1], t[..., 0], t[..., 2]
        else:   # rc / rbc: R = shading, B = body
            core, light, edge = np.zeros_like(cov), t[..., 0], t[..., 2]
    return np.stack([core, light, edge, cov], -1)


def main():
    os.makedirs(OUT, exist_ok=True)
    reg = {"doc": "Toon flipbooks (tools/vfx_packs/build_flipbooks.py). Channels: A coverage, R core, G light, B edge/body; "
                  "coloured per element by shaders/vfx/vfx_flipbook.gdshader.", "frame_px": FRAME, "books": {}}
    for bid, (kind, src, c, r, note) in BOOKS.items():
        px = pack(kind, src)
        h, w = px.shape[:2]
        fw, fh = w / c, h / r
        F = FRAME_SINGLE if c * r == 1 else FRAME
        frames, sheet = 0, Image.new("RGBA", (c * F, r * F), (0, 0, 0, 0))
        for i in range(c * r):
            x, y = i % c, i // c
            cell = px[int(y * fh):int((y + 1) * fh), int(x * fw):int((x + 1) * fw)]
            if cell[..., 3].max() > 0.05:
                frames = i + 1
            im = Image.fromarray((np.clip(cell, 0, 1) * 255).astype(np.uint8), "RGBA").resize((F, F), Image.LANCZOS)
            sheet.paste(im, (x * F, y * F))
        path = os.path.join(OUT, bid + ".png")
        sheet.save(path, optimize=True)
        reg["books"][bid] = {"grid": [c, r], "frames": frames, "kind": kind, "source": src, "note": note,
                             "sha256": hashlib.sha256(open(path, "rb").read()).hexdigest()}
        print(bid, c, r, frames, sheet.size)
    json.dump(reg, open(os.path.join(ROOT, "data/vfx_flipbooks_v1.json"), "w"), indent=1, ensure_ascii=False)


main()
