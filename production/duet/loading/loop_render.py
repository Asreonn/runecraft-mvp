"""Loading-screen video loop from loading_diorama.blend (Duet, 14 Dec 2026; TODO_DUET "Yükleme ekranı videosu").

Camera move: the game's orthographic camera (pitch 45, yaw index 0, ortho_scale 34) drifts on a slow ellipse in its
own image plane, 1.1 m along screen-right and 0.45 m along screen-up, one turn in LOOP frames at 30 fps. Position at
frame f (1-based) is centre + right*1.1*sin(2*pi*t) + up*0.45*(1-cos(2*pi*t)) ... with t = (f-1)/LOOP, so frame LOOP+1
equals frame 1 and the speed never stops: the clip loops with no seam and no ping-pong.

Two ways to make the frames (same picture, the scene has no animation of its own):
  full   every frame rendered by Cycles with the keyed camera (slow on CPU, the reference):
         blender -b loading_diorama.blend -P loop_render.py -- full OUT_DIR [SAMPLES]
  plate  an orthographic camera moving in its own plane only shifts the image, so one oversized plate rendered at 2x
         is cropped per frame with sub-pixel Lanczos (what Duet shipped; minutes instead of hours):
         python3 loop_render.py plate OUT_DIR [SAMPLES]      (needs `pip install bpy`, Pillow)
Then: ffmpeg -framerate 30 -i OUT_DIR/frames/%04d.png -c:v libtheora -q:v 8 assets/ui/loading/loading_loop.ogv
"""
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
LOOP = 210                      # 7 s at 30 fps
FPS = 30
AX, AY = 1.1, 0.45              # metres along screen-right / screen-up
ORTHO = 34.0                    # the game's loading framing (diorama.py)
W, H = 1920, 1080


def offset(f):
    t = (f - 1) / LOOP
    return AX * math.sin(2 * math.pi * t), AY * (1 - math.cos(2 * math.pi * t)) - AY


def _scene(samples):
    import bpy
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    sc.cycles.device = 'CPU'
    sc.cycles.samples = samples
    sc.cycles.use_denoising = True
    sc.render.fps = FPS
    return bpy, sc


def keyed_camera(bpy, sc):
    """Replace diorama.py's ping-pong pan by the closed ellipse, keyed on every frame (linear between keys)."""
    from mathutils import Vector
    cam = sc.camera
    if cam.animation_data:
        cam.animation_data_clear()
    sc.frame_set(120)
    base = cam.matrix_world.translation.copy()
    right = cam.matrix_world.to_3x3() @ Vector((1, 0, 0))
    up = cam.matrix_world.to_3x3() @ Vector((0, 1, 0))
    sc.frame_start, sc.frame_end = 1, LOOP
    for f in range(1, LOOP + 1):
        dx, dy = offset(f)
        cam.location = base + right * dx + up * dy
        cam.keyframe_insert("location", frame=f)
    return base, right, up


def full(out, samples):
    bpy, sc = _scene(samples)
    keyed_camera(bpy, sc)
    sc.render.resolution_x, sc.render.resolution_y, sc.render.resolution_percentage = W, H, 100
    sc.render.filepath = os.path.join(out, "frames", "####")
    bpy.ops.render.render(animation=True)


def plate(out, samples):
    import bpy
    bpy.ops.wm.open_mainfile(filepath=os.path.join(HERE, "loading_diorama.blend"))
    bpy, sc = _scene(samples)
    sc.frame_set(120)
    cam = sc.camera
    if cam.animation_data:                          # hold the frame-120 position (the ellipse's centre line)
        loc = cam.location.copy()
        cam.animation_data_clear()
        cam.location = loc
    ppm = W / ORTHO                                 # pixels per metre at 1x
    mx, my = math.ceil(AX * ppm) + 8, math.ceil(2 * AY * ppm) + 8
    pw, ph = W + 2 * mx, H + 2 * my
    cam.data.ortho_scale = ORTHO * pw / W
    sc.render.resolution_x, sc.render.resolution_y, sc.render.resolution_percentage = pw * 2, ph * 2, 100
    os.makedirs(out, exist_ok=True)
    plate_png = os.path.join(out, "plate_2x.png")
    sc.render.filepath = plate_png
    bpy.ops.render.render(write_still=True)
    crop(out, plate_png, mx, my, ppm)


def crop(out, plate_png, mx, my, ppm):
    from PIL import Image
    im = Image.open(plate_png).convert("RGB")
    os.makedirs(os.path.join(out, "frames"), exist_ok=True)
    for f in range(1, LOOP + 1):
        dx, dy = offset(f)
        x0 = (mx + dx * ppm) * 2                   # camera right -> image moves left: window moves right
        y0 = (my - dy * ppm) * 2                   # camera up -> window moves up
        frame = im.resize((W, H), Image.LANCZOS, box=(x0, y0, x0 + W * 2, y0 + H * 2))
        frame.save(os.path.join(out, "frames", f"{f:04d}.png"), optimize=False, compress_level=1)


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    mode, out = argv[0], argv[1]
    samples = int(argv[2]) if len(argv) > 2 else 64
    {"full": full, "plate": plate}[mode](out, samples)
